#!/usr/bin/env python3
"""Apply KDE Plasma top bar and bottom dock layout from bars-config.json."""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import time
from datetime import datetime
from pathlib import Path
from typing import Any


COLORIZER_PLUGIN = "luisbocanegra.panel.colorizer"
FLOAT_RE = re.compile(r"^-?\d+\.\d+$")
INT_RE = re.compile(r"^-?\d+$")


def xdg_dir(env_name: str, fallback: str) -> Path:
    val = os.environ.get(env_name, "").strip()
    return Path(val).expanduser() if val else Path.home() / fallback


def resolve_qdbus() -> str:
    for candidate in ("qdbus6", "qdbus-qt6", "qdbus"):
        found = shutil.which(candidate)
        if found:
            return found
    raise RuntimeError("Không tìm thấy qdbus6 / qdbus-qt6 trong PATH.")


def resolve_widget_config(plugin: str, raw_cfg: dict[str, Any]) -> dict[str, dict[str, Any]]:
    """Normalize widget config groups (resolve ~/ paths and Plasma list formatting)."""
    resolved: dict[str, dict[str, Any]] = {}
    for group, entries in raw_cfg.items():
        group_out: dict[str, Any] = {}
        icon_fallback = entries.get("iconFallback")
        for key, value in entries.items():
            if key == "iconFallback":
                continue
            if key == "icon" and isinstance(value, str) and (
                value.startswith("~") or value.startswith("/")
            ):
                expanded = Path(value).expanduser()
                group_out[key] = str(expanded) if expanded.exists() else (icon_fallback or "start-here-kde-symbolic")
            elif key == "launchers" and isinstance(value, list):
                group_out[key] = ",".join(str(item) for item in value)
            else:
                group_out[key] = value
        resolved[group] = group_out
    return resolved


def install_presets(base_dir: Path, panels: list[dict[str, Any]], dry_run: bool) -> dict[str, tuple[Path, str]]:
    """Copy preset settings.json into ~/.config/panel-colorizer/presets/ and return (dir, globalSettings_json)."""
    presets_src = base_dir / "presets"
    presets_dst_root = xdg_dir("XDG_CONFIG_HOME", ".config") / "panel-colorizer" / "presets"
    loaded: dict[str, tuple[Path, str]] = {}

    for panel in panels:
        for widget in panel.get("widgets", []):
            if widget.get("plugin") != COLORIZER_PLUGIN:
                continue
            preset_name = widget.get("preset")
            if not preset_name or preset_name in loaded:
                continue
            src_file = presets_src / preset_name / "settings.json"
            if not src_file.is_file():
                raise FileNotFoundError(f"Không tìm thấy preset file: {src_file}")
            raw_data = json.loads(src_file.read_text(encoding="utf-8"))
            global_settings = raw_data.get("globalSettings", raw_data)
            dst_dir = presets_dst_root / f"Dotfiles-{preset_name}"
            if not dry_run:
                dst_dir.mkdir(parents=True, exist_ok=True)
                shutil.copy2(src_file, dst_dir / "settings.json")
            loaded[preset_name] = (dst_dir, json.dumps(global_settings, separators=(",", ":")))
    return loaded


def build_plasma_script(config: dict[str, Any], presets: dict[str, tuple[Path, str]]) -> str:
    """Generate PlasmaShell.evaluateScript JS from bars-config.json."""
    replace_locations = config.get("replace_locations", [])
    panels_payload: list[dict[str, Any]] = []

    for panel in config.get("panels", []):
        widgets_payload: list[dict[str, Any]] = []
        for widget in panel.get("widgets", []):
            plugin = widget["plugin"]
            cfg = resolve_widget_config(plugin, widget.get("config", {}))
            if plugin == COLORIZER_PLUGIN and widget.get("preset"):
                preset_dir, gs_json = presets[widget["preset"]]
                general = cfg.setdefault("General", {})
                general["lastPreset"] = str(preset_dir)
                general["globalSettings"] = gs_json
            widgets_payload.append({
                "plugin": plugin,
                "globalShortcut": widget.get("globalShortcut", ""),
                "presetName": widget.get("preset", ""),
                "config": cfg,
            })

        panels_payload.append({
            "name": panel["name"],
            "location": panel.get("location", "bottom"),
            "screen": panel.get("screen", 0),
            "alignment": panel.get("alignment", "center"),
            "lengthMode": panel.get("lengthMode", "fill"),
            "floating": bool(panel.get("floating", False)),
            "hiding": panel.get("hiding", "none"),
            "opacity": panel.get("opacity", "adaptive"),
            "height": int(panel.get("height", 36)),
            "widgets": widgets_payload,
        })

    spec_json = json.dumps(
        {"replaceLocations": replace_locations, "panels": panels_payload},
        ensure_ascii=False,
    )

    return f"""(function() {{
    const spec = {spec_json};
    const replaceSet = {{}};
    for (let i = 0; i < spec.replaceLocations.length; i++) {{
        replaceSet[spec.replaceLocations[i]] = true;
    }}

    const existingIds = panelIds.slice();
    for (let i = 0; i < existingIds.length; i++) {{
        const p = panelById(existingIds[i]);
        if (p && replaceSet[p.location]) {{
            p.remove();
        }}
    }}

    const created = [];
    for (let i = 0; i < spec.panels.length; i++) {{
        const pSpec = spec.panels[i];
        const panel = new Panel("org.kde.panel");
        panel.location = pSpec.location;
        panel.screen = pSpec.screen;
        panel.alignment = pSpec.alignment;
        panel.lengthMode = pSpec.lengthMode;
        panel.floating = pSpec.floating;
        panel.hiding = pSpec.hiding;
        panel.opacity = pSpec.opacity;
        panel.height = pSpec.height;

        let colorizerId = null;
        let presetName = "";

        for (let j = 0; j < pSpec.widgets.length; j++) {{
            const wSpec = pSpec.widgets[j];
            const w = panel.addWidget(wSpec.plugin);
            if (!w) {{
                throw new Error("Không thể thêm widget: " + wSpec.plugin);
            }}
            if (wSpec.globalShortcut) {{
                w.globalShortcut = wSpec.globalShortcut;
            }}
            const groups = Object.keys(wSpec.config || {{}});
            for (let g = 0; g < groups.length; g++) {{
                const groupName = groups[g];
                const entries = wSpec.config[groupName];
                w.currentConfigGroup = [groupName];
                const keys = Object.keys(entries);
                for (let k = 0; k < keys.length; k++) {{
                    const key = keys[k];
                    w.writeConfig(key, entries[key]);
                }}
            }}
            if (groups.length > 0 || wSpec.globalShortcut) {{
                w.reloadConfig();
            }}
            if (wSpec.plugin === "{COLORIZER_PLUGIN}") {{
                colorizerId = w.id;
                presetName = wSpec.presetName || "";
            }}
        }}

        created.push({{
            name: pSpec.name,
            panelId: panel.id,
            colorizerId: colorizerId,
            presetName: presetName
        }});
    }}

    print(JSON.stringify(created));
}})();
"""


def backup_plasma_configs() -> Path:
    cfg_dir = xdg_dir("XDG_CONFIG_HOME", ".config")
    backup_dir = (
        xdg_dir("XDG_DATA_HOME", ".local/share")
        / "plasma-bars-backups"
        / datetime.now().strftime("%Y%m%d-%H%M%S")
    )
    backup_dir.mkdir(parents=True, exist_ok=True)
    for fname in ("plasma-org.kde.plasma.desktop-appletsrc", "plasmashellrc"):
        src = cfg_dir / fname
        if src.is_file():
            shutil.copy2(src, backup_dir / fname)
    return backup_dir


def sync_colorizer_dbus(qdbus: str, created: list[dict[str, Any]], presets: dict[str, tuple[Path, str]]) -> None:
    """Wait briefly for Panel Colorizer D-Bus services and trigger preset sync if online."""
    targets = [
        item for item in created
        if item.get("colorizerId") is not None and item.get("presetName") in presets
    ]
    if not targets:
        return

    deadline = time.monotonic() + 4.0
    pending = list(targets)
    while pending and time.monotonic() < deadline:
        remaining = []
        for item in pending:
            svc = f"luisbocanegra.panel.colorizer.c{item['panelId']}.w{item['colorizerId']}"
            preset_dir = str(presets[item["presetName"]][0])
            res = subprocess.run(
                [qdbus, svc, "/preset", "preset", preset_dir],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                check=False,
            )
            if res.returncode != 0:
                remaining.append(item)
        pending = remaining
        if pending:
            time.sleep(0.35)


def normalize_exported_value(key: str, raw: Any, icon_fallback: str | None = None) -> tuple[Any, str | None]:
    """Convert KConfig string values into clean JSON types and portable ~/ paths."""
    if not isinstance(raw, str):
        return raw, None

    if key == "icon":
        home_prefix = str(Path.home()) + "/"
        if raw.startswith(home_prefix):
            return "~/" + raw[len(home_prefix):], (icon_fallback or "start-here-kde-symbolic")
        if raw.startswith("~/") or raw.startswith("/"):
            return raw, (icon_fallback or "start-here-kde-symbolic")
        return raw, None

    if key == "launchers":
        items = [part for part in raw.split(",") if part]
        return items, None

    lower = raw.lower()
    if lower == "true":
        return True, None
    if lower == "false":
        return False, None
    if INT_RE.match(raw):
        return int(raw), None
    if FLOAT_RE.match(raw):
        return round(float(raw), 6), None
    return raw, None


def extract_live_panels(qdbus: str) -> tuple[list[dict[str, Any]], list[dict[str, Any]]]:
    """Query live panel metadata (evaluateScript) and full widget configs (dumpCurrentLayoutJS)."""
    meta_js = """
const out = [];
for (let i = 0; i < panelIds.length; i++) {
    const p = panelById(panelIds[i]);
    if (!p) continue;
    const ws = [];
    const wIds = p.widgetIds;
    for (let j = 0; j < wIds.length; j++) {
        const w = p.widgetById(wIds[j]);
        if (!w) continue;
        ws.push({
            id: w.id,
            type: w.type,
            globalShortcut: w.globalShortcut || ""
        });
    }
    out.push({
        id: p.id,
        location: p.location,
        screen: p.screen,
        alignment: p.alignment,
        lengthMode: p.lengthMode,
        floating: Boolean(p.floating),
        hiding: p.hiding,
        opacity: p.opacity,
        height: p.height,
        widgets: ws
    });
}
print(JSON.stringify(out));
"""
    meta_proc = subprocess.run(
        [qdbus, "org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell.evaluateScript", meta_js],
        capture_output=True,
        text=True,
        check=False,
    )
    if meta_proc.returncode != 0:
        raise RuntimeError(f"Lỗi evaluateScript khi đọc panel hiện tại:\n{meta_proc.stderr.strip()}")
    meta_lines = [line for line in meta_proc.stdout.splitlines() if line.strip()]
    if not meta_lines:
        raise RuntimeError("Không nhận được dữ liệu panel từ PlasmaShell.evaluateScript.")
    live_meta = json.loads(meta_lines[-1])

    dump_proc = subprocess.run(
        [qdbus, "org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell.dumpCurrentLayoutJS"],
        capture_output=True,
        text=True,
        check=False,
    )
    if dump_proc.returncode != 0:
        raise RuntimeError(f"Lỗi dumpCurrentLayoutJS:\n{dump_proc.stderr.strip()}")
    marker = "var layout = "
    idx = dump_proc.stdout.find(marker)
    if idx == -1:
        raise RuntimeError("Đầu ra dumpCurrentLayoutJS không chứa 'var layout = '.")
    layout_obj, _ = json.JSONDecoder().raw_decode(dump_proc.stdout[idx + len(marker):])
    return live_meta, layout_obj.get("panels", [])


def match_dump_panel(meta_panel: dict[str, Any], dump_panels: list[dict[str, Any]], used: set[int]) -> dict[str, Any] | None:
    """Match an evaluateScript panel to its corresponding dumpCurrentLayoutJS panel."""
    meta_types = [w["type"] for w in meta_panel.get("widgets", [])]
    for idx, dp in enumerate(dump_panels):
        if idx in used:
            continue
        dp_types = [a.get("plugin") for a in dp.get("applets", [])]
        if dp.get("location") == meta_panel.get("location") and dp_types == meta_types:
            used.add(idx)
            return dp
    for idx, dp in enumerate(dump_panels):
        if idx in used:
            continue
        if dp.get("location") == meta_panel.get("location"):
            used.add(idx)
            return dp
    return None


def export_assets(config_path: Path, dry_run: bool) -> int:
    """Export current live Top Bar & Dock configs back into bars-config.json and presets/*/settings.json."""
    qdbus = resolve_qdbus()
    base_dir = config_path.parent
    existing_cfg: dict[str, Any] = {}
    if config_path.is_file():
        existing_cfg = json.loads(config_path.read_text(encoding="utf-8"))

    existing_by_loc = {
        p.get("location"): p for p in existing_cfg.get("panels", []) if p.get("location")
    }

    live_meta, dump_panels = extract_live_panels(qdbus)
    if not live_meta:
        raise RuntimeError("Không tìm thấy panel Plasma nào đang chạy.")

    used_dump: set[int] = set()
    exported_panels: list[dict[str, Any]] = []
    exported_presets: dict[str, dict[str, Any]] = {}
    locations: list[str] = []

    for meta_p in live_meta:
        loc = meta_p["location"]
        if loc not in locations:
            locations.append(loc)
        existing_p = existing_by_loc.get(loc, {})
        if loc == "top":
            panel_name = existing_p.get("name", "topbar")
            default_preset = "Topbar"
        elif loc == "bottom":
            panel_name = existing_p.get("name", "dock")
            default_preset = "Dock"
        else:
            panel_name = existing_p.get("name", loc)
            default_preset = loc.capitalize()

        existing_widgets = existing_p.get("widgets", [])
        existing_preset_for_colorizer = next(
            (w.get("preset") for w in existing_widgets if w.get("plugin") == COLORIZER_PLUGIN and w.get("preset")),
            default_preset,
        )
        existing_icon_fallbacks = {
            w.get("plugin"): w.get("config", {}).get("General", {}).get("iconFallback")
            for w in existing_widgets
            if w.get("config", {}).get("General", {}).get("iconFallback")
        }

        dump_p = match_dump_panel(meta_p, dump_panels, used_dump)
        dump_applets = dump_p.get("applets", []) if dump_p else []

        widgets_out: list[dict[str, Any]] = []
        for w_idx, meta_w in enumerate(meta_p.get("widgets", [])):
            plugin = meta_w["type"]
            dump_a = dump_applets[w_idx] if w_idx < len(dump_applets) and dump_applets[w_idx].get("plugin") == plugin else {}
            raw_cfg = dump_a.get("config", {})

            widget_entry: dict[str, Any] = {"plugin": plugin}
            if meta_w.get("globalShortcut"):
                widget_entry["globalShortcut"] = meta_w["globalShortcut"]

            clean_cfg: dict[str, dict[str, Any]] = {}
            for raw_group, entries in raw_cfg.items():
                group = raw_group.lstrip("/")
                if not group or group == "ConfigDialog":
                    continue
                if not isinstance(entries, dict) or not entries:
                    continue

                group_out: dict[str, Any] = {}
                for k, v in entries.items():
                    if plugin == COLORIZER_PLUGIN and group == "General":
                        if k == "globalSettings" and isinstance(v, str) and v.strip():
                            try:
                                exported_presets[existing_preset_for_colorizer] = {"globalSettings": json.loads(v)}
                                widget_entry["preset"] = existing_preset_for_colorizer
                            except json.JSONDecodeError:
                                pass
                            continue
                        if k in ("lastPreset", "panelWidgets"):
                            continue
                        if k == "configurationOverrides":
                            try:
                                parsed_ov = json.loads(v) if isinstance(v, str) else v
                                if parsed_ov == {"overrides": {}, "associations": []}:
                                    continue
                            except json.JSONDecodeError:
                                pass

                    norm_val, fallback = normalize_exported_value(
                        k, v, existing_icon_fallbacks.get(plugin)
                    )
                    group_out[k] = norm_val
                    if fallback is not None:
                        group_out["iconFallback"] = fallback

                if group_out:
                    clean_cfg[group] = group_out

            if plugin == COLORIZER_PLUGIN and "preset" not in widget_entry:
                widget_entry["preset"] = existing_preset_for_colorizer

            if clean_cfg:
                widget_entry["config"] = clean_cfg
            widgets_out.append(widget_entry)

        exported_panels.append({
            "name": panel_name,
            "location": loc,
            "screen": int(meta_p.get("screen", 0)),
            "alignment": meta_p.get("alignment", "center"),
            "lengthMode": meta_p.get("lengthMode", "fill"),
            "floating": bool(meta_p.get("floating", False)),
            "hiding": meta_p.get("hiding", "none"),
            "opacity": meta_p.get("opacity", "adaptive"),
            "height": int(meta_p.get("height", 36)),
            "widgets": widgets_out,
        })

    new_config = {
        "replace_locations": locations,
        "panels": exported_panels,
    }

    if dry_run:
        print("[dry-run] Cấu hình bars-config.json sẽ xuất:")
        print(json.dumps(new_config, indent=2, ensure_ascii=False))
        for preset_name in exported_presets:
            preset_path = base_dir / "presets" / preset_name / "settings.json"
            print(f"[dry-run] Sẽ cập nhật preset: {preset_path}")
        return 0

    config_path.parent.mkdir(parents=True, exist_ok=True)
    config_path.write_text(json.dumps(new_config, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"[✓] Đã cập nhật {config_path} ({len(exported_panels)} panels)")

    for preset_name, preset_data in exported_presets.items():
        preset_path = base_dir / "presets" / preset_name / "settings.json"
        preset_path.parent.mkdir(parents=True, exist_ok=True)
        preset_path.write_text(json.dumps(preset_data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"[✓] Đã cập nhật preset {preset_name}: {preset_path}")

    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Apply or export KDE Plasma topbar and dock configuration.")
    parser.add_argument(
        "--config",
        type=Path,
        default=Path(__file__).resolve().parent / "bars-config.json",
        help="Path to bars-config.json",
    )
    parser.add_argument("--dry-run", action="store_true", help="Print generated Plasma JS (or exported JSON) without modifying files or panels")
    parser.add_argument("--export", action="store_true", help="Export current live Top Bar & Dock configs into bars-config.json and presets")
    args = parser.parse_args()

    config_path = args.config.resolve()
    if args.export:
        return export_assets(config_path, dry_run=args.dry_run)

    base_dir = config_path.parent
    config = json.loads(config_path.read_text(encoding="utf-8"))

    presets = install_presets(base_dir, config.get("panels", []), dry_run=args.dry_run)
    js_script = build_plasma_script(config, presets)

    if args.dry_run:
        print(js_script)
        return 0

    qdbus = resolve_qdbus()
    backup_dir = backup_plasma_configs()
    print(f"[✓] Đã sao lưu cấu hình Plasma cũ tại: {backup_dir}")

    proc = subprocess.run(
        [qdbus, "org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell.evaluateScript", js_script],
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        print(f"[✗] Lỗi evaluateScript:\n{proc.stderr.strip()}", file=sys.stderr)
        return proc.returncode

    raw_out = proc.stdout.strip()
    try:
        created = json.loads(raw_out.splitlines()[-1]) if raw_out else []
    except json.JSONDecodeError:
        created = []

    if created:
        sync_colorizer_dbus(qdbus, created, presets)
        for item in created:
            print(
                f"[✓] Đã tạo {item['name']} (panelId={item['panelId']}, colorizerId={item.get('colorizerId')})"
            )
    else:
        print("[✓] Đã áp dụng cấu hình top bar và bottom dock.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
