#!/usr/bin/env python3
"""Optimize KDE Plasma theme transparency, BackgroundContrast, panel mode, and KWin blur."""

from __future__ import annotations

import argparse
import configparser
import glob
import gzip
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Any
from xml.dom import minidom

APPLET_ID = "com.arvin.dynamicisland"
PANEL_OPACITY_TO_INT = {"adaptive": "0", "opaque": "1", "translucent": "2"}
INT_TO_PANEL_OPACITY = {"0": "adaptive", "1": "opaque", "2": "translucent"}
WHITE_HEXES = {"#fff", "#ffffff", "white"}


def xdg_dir(env_name: str, fallback: str) -> Path:
    val = os.environ.get(env_name, "").strip()
    return Path(val).expanduser() if val else Path.home() / fallback


def default_config_path() -> Path:
    return Path(__file__).resolve().parent.parent / "data" / "theme-optimize.conf"


def backup_root(theme_name: str) -> Path:
    return xdg_dir("XDG_DATA_HOME", ".local/share") / "plasma-dynamic-island" / "theme-backups" / theme_name


def parse_ini(path: Path) -> list[tuple[str, list[tuple[str, str]]]]:
    """Read an INI-like KDE rc file preserving section order and key/value pairs."""
    if not path.exists():
        return []
    sections: list[tuple[str, list[tuple[str, str]]]] = []
    cur_name = ""
    cur_items: list[tuple[str, str]] = []
    for raw in path.read_text(encoding="utf-8", errors="replace").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or line.startswith(";"):
            continue
        if line.startswith("[") and line.endswith("]"):
            if cur_name or cur_items:
                sections.append((cur_name, cur_items))
            cur_name = line[1:-1]
            cur_items = []
        elif "=" in raw:
            k, v = raw.split("=", 1)
            cur_items.append((k.strip(), v.strip()))
    if cur_name or cur_items:
        sections.append((cur_name, cur_items))
    return sections


def get_ini_value(path: Path, group: str, key: str, default: str = "") -> str:
    for sec, items in parse_ini(path):
        if sec == group:
            for k, v in items:
                if k == key:
                    return v
    return default


def set_ini_group(path: Path, group: str, updates: dict[str, str]) -> None:
    """Update or insert keys in a single INI group while preserving other groups."""
    sections = parse_ini(path)
    found = False
    new_sections: list[tuple[str, list[tuple[str, str]]]] = []
    for sec, items in sections:
        if sec != group:
            new_sections.append((sec, items))
            continue
        found = True
        item_map = dict(items)
        ordered_keys = [k for k, _ in items]
        for k, v in updates.items():
            if k not in item_map:
                ordered_keys.append(k)
            item_map[k] = v
        new_sections.append((sec, [(k, item_map[k]) for k in ordered_keys]))
    if not found:
        new_sections.append((group, list(updates.items())))

    lines: list[str] = []
    for idx, (sec, items) in enumerate(new_sections):
        if idx > 0:
            lines.append("")
        if sec:
            lines.append(f"[{sec}]")
        for k, v in items:
            lines.append(f"{k}={v}")
    atomic_write_text(path, "\n".join(lines) + "\n")


def atomic_write_bytes(path: Path, data: bytes) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp_name = tempfile.mkstemp(prefix=f".{path.name}.", dir=str(path.parent))
    try:
        with os.fdopen(fd, "wb") as handle:
            handle.write(data)
        os.replace(tmp_name, path)
    except Exception:
        Path(tmp_name).unlink(missing_ok=True)
        raise


def atomic_write_text(path: Path, text: str) -> None:
    atomic_write_bytes(path, text.encode("utf-8"))


def load_optimizer_config(path: Path) -> dict[str, Any]:
    cp = configparser.ConfigParser()
    if not path.exists():
        raise FileNotFoundError(f"Config file not found: {path}")
    cp.read(path, encoding="utf-8")

    opacity = cp.getfloat("theme", "dialog_opacity", fallback=0.50)
    if not (0.05 <= opacity <= 1.0):
        raise ValueError(f"theme.dialog_opacity must be in [0.05, 1.0], got {opacity}")

    opacity_mode = cp.get("panel", "opacity_mode", fallback="translucent").strip().lower()
    if opacity_mode not in {"translucent", "adaptive", "opaque", "keep"}:
        raise ValueError(f"Invalid panel.opacity_mode: {opacity_mode}")

    scope = cp.get("panel", "scope", fallback="dynamic_island").strip().lower()
    if scope not in {"dynamic_island", "all"}:
        raise ValueError(f"Invalid panel.scope: {scope}")

    return {
        "theme_name": cp.get("theme", "name", fallback="auto").strip(),
        "dialog_opacity": round(opacity, 3),
        "strip_dialog_border": cp.getboolean("theme", "strip_dialog_border", fallback=False),
        "contrast_enabled": cp.getboolean("contrast_effect", "enabled", fallback=True),
        "contrast": cp.getfloat("contrast_effect", "contrast", fallback=0.30),
        "intensity": cp.getfloat("contrast_effect", "intensity", fallback=0.45),
        "saturation": cp.getfloat("contrast_effect", "saturation", fallback=1.40),
        "panel_opacity_mode": opacity_mode,
        "panel_scope": scope,
        "kwin_blur_enabled": cp.getboolean("kwin_blur", "enabled", fallback=True),
        "kwin_blur_strength": cp.getint("kwin_blur", "blur_strength", fallback=10),
        "kwin_noise_strength": cp.getint("kwin_blur", "noise_strength", fallback=0),
    }


def resolve_theme_name(configured: str) -> str:
    if configured and configured.lower() != "auto":
        return configured
    cfg_home = xdg_dir("XDG_CONFIG_HOME", ".config")
    for candidate in (cfg_home / "plasmarc", cfg_home / "kdedefaults" / "plasmarc"):
        name = get_ini_value(candidate, "Theme", "name", "")
        if name:
            return name
    kread = shutil.which("kreadconfig6") or shutil.which("kreadconfig5")
    if kread:
        res = subprocess.run(
            [kread, "--file", "plasmarc", "--group", "Theme", "--key", "name"],
            capture_output=True,
            text=True,
            check=False,
        )
        if res.returncode == 0 and res.stdout.strip():
            return res.stdout.strip()
    return "default"


def resolve_theme_dir(theme_name: str) -> tuple[Path, Path | None]:
    """Return (writable_user_theme_dir, existing_source_dir_or_None)."""
    user_dir = xdg_dir("XDG_DATA_HOME", ".local/share") / "plasma" / "desktoptheme" / theme_name
    sys_dir = Path("/usr/share/plasma/desktoptheme") / theme_name
    if user_dir.exists():
        return user_dir, user_dir
    if sys_dir.exists():
        return user_dir, sys_dir
    return user_dir, None


def find_panel_ids(scope: str) -> list[str]:
    appletsrc = xdg_dir("XDG_CONFIG_HOME", ".config") / "plasma-org.kde.plasma.desktop-appletsrc"
    sections = parse_ini(appletsrc)
    panel_ids: list[str] = []
    di_panels: set[str] = set()

    for sec, items in sections:
        kv = dict(items)
        m_panel = re.fullmatch(r"Containments\]\[(\d+)", sec)
        if m_panel and kv.get("plugin") == "org.kde.panel":
            panel_ids.append(m_panel.group(1))
        m_app = re.fullmatch(r"Containments\]\[(\d+)\]\[Applets\]\[\d+", sec)
        if m_app and kv.get("plugin") == APPLET_ID:
            di_panels.add(m_app.group(1))

    if scope == "all":
        return panel_ids
    return [pid for pid in panel_ids if pid in di_panels] or panel_ids


def parse_style(style_str: str) -> dict[str, str]:
    result: dict[str, str] = {}
    for part in style_str.split(";"):
        if ":" in part:
            k, v = part.split(":", 1)
            result[k.strip()] = v.strip()
    return result


def format_style(style_map: dict[str, str]) -> str:
    return ";".join(f"{k}:{v}" for k, v in style_map.items())


def is_white_fill(style_map: dict[str, str], elem: Any) -> bool:
    fill = style_map.get("fill", elem.getAttribute("fill") or "").strip().lower()
    return fill in WHITE_HEXES


def is_paint_shape(elem: Any, style_map: dict[str, str]) -> bool:
    fill = style_map.get("fill", elem.getAttribute("fill") or "").strip().lower()
    return bool(fill) and fill != "none" and not fill.startswith("url(")


def inspect_dialog_svg(svg_path: Path) -> dict[str, Any]:
    raw = gzip.open(svg_path, "rt", encoding="utf-8", errors="replace").read()
    doc = minidom.parseString(raw)
    by_id = {el.getAttribute("id"): el for el in _iter_elements(doc.documentElement) if el.getAttribute("id")}
    fills: dict[str, str] = {}
    borders: dict[str, str] = {}

    center = by_id.get("center")
    if center is not None:
        sm = parse_style(center.getAttribute("style"))
        fills["center"] = sm.get("opacity", center.getAttribute("opacity") or "1")

    for group_id in ("top", "topleft"):
        grp = by_id.get(group_id)
        if grp is None:
            continue
        for child in _iter_elements(grp):
            if child is grp:
                continue
            sm = parse_style(child.getAttribute("style"))
            if not is_paint_shape(child, sm):
                continue
            cid = child.getAttribute("id") or f"{group_id}:{child.tagName}"
            op = sm.get("opacity", child.getAttribute("opacity") or "1")
            if is_white_fill(sm, child):
                borders[cid] = op
            else:
                fills[cid] = op
    return {"fills": fills, "borders": borders}


def _iter_elements(node: Any):
    yield node
    for ch in node.childNodes:
        if ch.nodeType == ch.ELEMENT_NODE:
            yield from _iter_elements(ch)


def patch_dialog_svg(src_svg: Path, dst_svg: Path, opacity: float, strip_border: bool, dry_run: bool) -> dict[str, Any]:
    raw = gzip.open(src_svg, "rt", encoding="utf-8", errors="replace").read()
    doc = minidom.parseString(raw)
    by_id = {el.getAttribute("id"): el for el in _iter_elements(doc.documentElement) if el.getAttribute("id")}

    opacity_str = f"{opacity:g}"
    changed: list[str] = []

    def set_elem_opacity(el: Any, val: str, label: str) -> None:
        sm = parse_style(el.getAttribute("style"))
        if sm or not el.hasAttribute("opacity"):
            old = sm.get("opacity", "")
            if old != val:
                sm["opacity"] = val
                el.setAttribute("style", format_style(sm))
                changed.append(f"{label}: {old or '1'} -> {val}")
        else:
            old = el.getAttribute("opacity")
            if old != val:
                el.setAttribute("opacity", val)
                changed.append(f"{label}: {old or '1'} -> {val}")

    center = by_id.get("center")
    if center is not None:
        set_elem_opacity(center, opacity_str, "center")

    for group_id in ("top", "topleft"):
        grp = by_id.get(group_id)
        if grp is None:
            continue
        for child in _iter_elements(grp):
            if child is grp:
                continue
            sm = parse_style(child.getAttribute("style"))
            if not is_paint_shape(child, sm):
                continue
            cid = child.getAttribute("id") or f"{group_id}:{child.tagName}"
            if is_white_fill(sm, child):
                if strip_border:
                    set_elem_opacity(child, "0", f"{group_id}/{cid}(border)")
            else:
                set_elem_opacity(child, opacity_str, f"{group_id}/{cid}")

    if changed and not dry_run:
        out_xml = doc.toxml(encoding="utf-8")
        compressed = gzip.compress(out_xml, mtime=0)
        atomic_write_bytes(dst_svg, compressed)
    return {"changed": changed}


def find_qdbus() -> str | None:
    for candidate in ("qdbus6", "qdbus-qt6", "/usr/lib64/qt6/bin/qdbus", "/usr/lib/qt6/bin/qdbus"):
        found = shutil.which(candidate)
        if found:
            return found
    return None


def set_panel_opacity(panel_ids: list[str], mode: str, dry_run: bool) -> list[str]:
    if mode == "keep" or not panel_ids:
        return []
    changes: list[str] = []
    plasmashellrc = xdg_dir("XDG_CONFIG_HOME", ".config") / "plasmashellrc"
    target_int = PANEL_OPACITY_TO_INT[mode]

    for pid in panel_ids:
        cur = INT_TO_PANEL_OPACITY.get(
            get_ini_value(plasmashellrc, f"PlasmaViews][Panel {pid}", "panelOpacity", ""),
            "unknown",
        )
        changes.append(f"Panel {pid} opacity: {cur} -> {mode}")

    if dry_run:
        return changes

    qdbus = find_qdbus()
    dbus_ok = False
    if qdbus:
        js_lines = [
            f'var p = panelById({pid}); if (p) p.opacity = "{mode}";'
            for pid in panel_ids
        ]
        res = subprocess.run(
            [qdbus, "org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell.evaluateScript", " ".join(js_lines)],
            capture_output=True,
            text=True,
            check=False,
        )
        dbus_ok = res.returncode == 0

    if not dbus_ok:
        for pid in panel_ids:
            set_ini_group(plasmashellrc, f"PlasmaViews][Panel {pid}", {"panelOpacity": target_int})
    return changes


def clear_plasma_cache(dry_run: bool) -> list[str]:
    cache_dir = xdg_dir("XDG_CACHE_HOME", ".cache")
    if not cache_dir.exists():
        return []
    targets: list[Path] = []
    for pattern in ("plasma_theme_*.kcache", "plasma-svgelements-*"):
        targets.extend(Path(p) for p in glob.glob(str(cache_dir / pattern)))
    if not dry_run:
        for item in targets:
            item.unlink(missing_ok=True)
    return [str(p) for p in targets]


def reload_desktop(dry_run: bool) -> list[str]:
    actions: list[str] = []
    qdbus = find_qdbus()
    if qdbus:
        actions.append("KWin reconfigure")
        if not dry_run:
            subprocess.run([qdbus, "org.kde.KWin", "/KWin", "reconfigure"], capture_output=True, check=False)

    systemctl = shutil.which("systemctl")
    if systemctl:
        probe = subprocess.run(
            [systemctl, "--user", "is-active", "plasma-plasmashell.service"],
            capture_output=True,
            text=True,
            check=False,
        )
        if probe.returncode == 0 and probe.stdout.strip() == "active":
            actions.append("systemctl --user restart plasma-plasmashell.service")
            if not dry_run:
                subprocess.run([systemctl, "--user", "restart", "plasma-plasmashell.service"], check=False)
            return actions

    plasmashell = shutil.which("plasmashell")
    if plasmashell:
        actions.append("plasmashell --replace")
        if not dry_run:
            subprocess.Popen(
                [plasmashell, "--replace"],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                stdin=subprocess.DEVNULL,
                start_new_session=True,
            )
    return actions


def ensure_backup(theme_name: str, svg_src: Path, rc_src: Path | None, panel_ids: list[str], dry_run: bool) -> Path:
    bdir = backup_root(theme_name)
    state_file = bdir / "state.json"
    if state_file.exists():
        return bdir

    plasmashellrc = xdg_dir("XDG_CONFIG_HOME", ".config") / "plasmashellrc"
    kwinrc = xdg_dir("XDG_CONFIG_HOME", ".config") / "kwinrc"
    state = {
        "theme": theme_name,
        "had_user_plasmarc": bool(rc_src and rc_src.exists()),
        "panel_opacity": {
            pid: get_ini_value(plasmashellrc, f"PlasmaViews][Panel {pid}", "panelOpacity", "")
            for pid in panel_ids
        },
        "kwin_blur": {
            "blurEnabled": get_ini_value(kwinrc, "Plugins", "blurEnabled", ""),
            "BlurStrength": get_ini_value(kwinrc, "Effect-blur", "BlurStrength", ""),
            "NoiseStrength": get_ini_value(kwinrc, "Effect-blur", "NoiseStrength", ""),
        },
    }
    if not dry_run:
        bdir.mkdir(parents=True, exist_ok=True)
        shutil.copy2(svg_src, bdir / "background.svgz")
        if rc_src and rc_src.exists():
            shutil.copy2(rc_src, bdir / "plasmarc")
        atomic_write_text(state_file, json.dumps(state, indent=2) + "\n")
    return bdir


def cmd_apply(cfg: dict[str, Any], dry_run: bool, no_reload: bool) -> int:
    theme_name = resolve_theme_name(cfg["theme_name"])
    user_theme_dir, src_theme_dir = resolve_theme_dir(theme_name)
    if src_theme_dir is None:
        print(f"Error: Plasma desktop theme '{theme_name}' not found.", file=sys.stderr)
        return 1

    svg_src = src_theme_dir / "dialogs" / "background.svgz"
    if not svg_src.exists():
        print(f"Error: {svg_src} not found.", file=sys.stderr)
        return 1

    rc_src = (src_theme_dir / "plasmarc") if (src_theme_dir / "plasmarc").exists() else None
    panel_ids = find_panel_ids(cfg["panel_scope"])
    bdir = ensure_backup(theme_name, svg_src, rc_src, panel_ids, dry_run)

    dst_svg = user_theme_dir / "dialogs" / "background.svgz"
    dst_rc = user_theme_dir / "plasmarc"
    if not dry_run and src_theme_dir != user_theme_dir:
        dst_svg.parent.mkdir(parents=True, exist_ok=True)
        if not dst_svg.exists():
            shutil.copy2(svg_src, dst_svg)
        if rc_src and not dst_rc.exists():
            shutil.copy2(rc_src, dst_rc)

    svg_res = patch_dialog_svg(
        svg_src if (dry_run and not dst_svg.exists()) else (dst_svg if dst_svg.exists() else svg_src),
        dst_svg,
        cfg["dialog_opacity"],
        cfg["strip_dialog_border"],
        dry_run,
    )

    contrast_updates = {
        "enabled": "true" if cfg["contrast_enabled"] else "false",
        "contrast": f"{cfg['contrast']:g}",
        "intensity": f"{cfg['intensity']:g}",
        "saturation": f"{cfg['saturation']:g}",
    }
    if not dry_run:
        if rc_src and rc_src != dst_rc and not dst_rc.exists():
            shutil.copy2(rc_src, dst_rc)
        set_ini_group(dst_rc, "ContrastEffect", contrast_updates)

    kwinrc = xdg_dir("XDG_CONFIG_HOME", ".config") / "kwinrc"
    if not dry_run:
        set_ini_group(kwinrc, "Plugins", {"blurEnabled": "true" if cfg["kwin_blur_enabled"] else "false"})
        set_ini_group(
            kwinrc,
            "Effect-blur",
            {
                "BlurStrength": str(cfg["kwin_blur_strength"]),
                "NoiseStrength": str(cfg["kwin_noise_strength"]),
            },
        )

    panel_changes = set_panel_opacity(panel_ids, cfg["panel_opacity_mode"], dry_run)
    cleared_caches = clear_plasma_cache(dry_run)
    reloaded = [] if no_reload else reload_desktop(dry_run)

    prefix = "[dry-run] " if dry_run else ""
    print(f"{prefix}Theme: {theme_name} (backup: {bdir})")
    print(f"{prefix}SVG changes ({dst_svg}): {', '.join(svg_res['changed']) or 'already up to date'}")
    print(f"{prefix}ContrastEffect ({dst_rc}): {contrast_updates}")
    print(f"{prefix}KWin blur ({kwinrc}): enabled={cfg['kwin_blur_enabled']}, strength={cfg['kwin_blur_strength']}, noise={cfg['kwin_noise_strength']}")
    print(f"{prefix}Panels: {', '.join(panel_changes) or 'none'}")
    print(f"{prefix}Cleared Plasma caches: {len(cleared_caches)}")
    if reloaded:
        print(f"{prefix}Reload: {', '.join(reloaded)}")
    return 0


def cmd_restore(cfg: dict[str, Any], dry_run: bool, no_reload: bool) -> int:
    theme_name = resolve_theme_name(cfg["theme_name"])
    bdir = backup_root(theme_name)
    state_file = bdir / "state.json"
    if not state_file.exists():
        print(f"Error: No backup found at {bdir}", file=sys.stderr)
        return 1

    state = json.loads(state_file.read_text(encoding="utf-8"))
    user_theme_dir = xdg_dir("XDG_DATA_HOME", ".local/share") / "plasma" / "desktoptheme" / theme_name
    dst_svg = user_theme_dir / "dialogs" / "background.svgz"
    dst_rc = user_theme_dir / "plasmarc"

    if not dry_run:
        shutil.copy2(bdir / "background.svgz", dst_svg)
        if state.get("had_user_plasmarc") and (bdir / "plasmarc").exists():
            shutil.copy2(bdir / "plasmarc", dst_rc)
        elif dst_rc.exists():
            dst_rc.unlink(missing_ok=True)

        kwinrc = xdg_dir("XDG_CONFIG_HOME", ".config") / "kwinrc"
        kb = state.get("kwin_blur", {})
        if kb.get("blurEnabled"):
            set_ini_group(kwinrc, "Plugins", {"blurEnabled": kb["blurEnabled"]})
        eff = {k: kb[k] for k in ("BlurStrength", "NoiseStrength") if kb.get(k)}
        if eff:
            set_ini_group(kwinrc, "Effect-blur", eff)

        for pid, raw_mode in state.get("panel_opacity", {}).items():
            mode = INT_TO_PANEL_OPACITY.get(raw_mode)
            if mode:
                set_panel_opacity([pid], mode, dry_run=False)

    clear_plasma_cache(dry_run)
    reloaded = [] if no_reload else reload_desktop(dry_run)
    prefix = "[dry-run] " if dry_run else ""
    print(f"{prefix}Restored theme '{theme_name}' from {bdir}")
    if reloaded:
        print(f"{prefix}Reload: {', '.join(reloaded)}")
    return 0


def cmd_status(cfg: dict[str, Any]) -> int:
    theme_name = resolve_theme_name(cfg["theme_name"])
    user_theme_dir, src_theme_dir = resolve_theme_dir(theme_name)
    svg_path = (user_theme_dir / "dialogs" / "background.svgz") if (user_theme_dir / "dialogs" / "background.svgz").exists() else (
        (src_theme_dir / "dialogs" / "background.svgz") if src_theme_dir else None
    )
    rc_path = (user_theme_dir / "plasmarc") if (user_theme_dir / "plasmarc").exists() else (
        (src_theme_dir / "plasmarc") if src_theme_dir and (src_theme_dir / "plasmarc").exists() else None
    )
    kwinrc = xdg_dir("XDG_CONFIG_HOME", ".config") / "kwinrc"
    plasmashellrc = xdg_dir("XDG_CONFIG_HOME", ".config") / "plasmashellrc"

    print(f"Theme: {theme_name}")
    if svg_path and svg_path.exists():
        print(f"Dialog SVG ({svg_path}): {inspect_dialog_svg(svg_path)}")
    if rc_path and rc_path.exists():
        print(
            "ContrastEffect:",
            {
                k: get_ini_value(rc_path, "ContrastEffect", k, "")
                for k in ("enabled", "contrast", "intensity", "saturation")
            },
        )
    print(
        "KWin Blur:",
        {
            "blurEnabled": get_ini_value(kwinrc, "Plugins", "blurEnabled", ""),
            "BlurStrength": get_ini_value(kwinrc, "Effect-blur", "BlurStrength", ""),
            "NoiseStrength": get_ini_value(kwinrc, "Effect-blur", "NoiseStrength", ""),
        },
    )
    for pid in find_panel_ids(cfg["panel_scope"]):
        raw = get_ini_value(plasmashellrc, f"PlasmaViews][Panel {pid}", "panelOpacity", "")
        print(f"Panel {pid}: opacity={INT_TO_PANEL_OPACITY.get(raw, raw or 'unset')}")
    return 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--config", type=Path, default=default_config_path(), help="Path to theme-optimize.conf")
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--apply", action="store_true", help="Apply optimization settings (default)")
    group.add_argument("--dry-run", action="store_true", help="Preview changes without writing files")
    group.add_argument("--restore", action="store_true", help="Restore theme & settings from backup")
    group.add_argument("--status", action="store_true", help="Show current theme, panel, and KWin blur state")
    parser.add_argument("--no-reload", action="store_true", help="Skip KWin reconfigure and plasmashell restart")
    args = parser.parse_args(argv)

    cfg = load_optimizer_config(args.config)
    if args.status:
        return cmd_status(cfg)
    if args.restore:
        return cmd_restore(cfg, dry_run=False, no_reload=args.no_reload)
    return cmd_apply(cfg, dry_run=args.dry_run, no_reload=args.no_reload)


if __name__ == "__main__":
    raise SystemExit(main())
