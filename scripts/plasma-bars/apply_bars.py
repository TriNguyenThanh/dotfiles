#!/usr/bin/env python3
"""Apply KDE Plasma top bar and bottom dock layout from bars-config.json."""

from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import time
from datetime import datetime
from pathlib import Path
from typing import Any


COLORIZER_PLUGIN = "luisbocanegra.panel.colorizer"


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


def main() -> int:
    parser = argparse.ArgumentParser(description="Apply KDE Plasma topbar and dock configuration.")
    parser.add_argument(
        "--config",
        type=Path,
        default=Path(__file__).resolve().parent / "bars-config.json",
        help="Path to bars-config.json",
    )
    parser.add_argument("--dry-run", action="store_true", help="Print generated Plasma JS without modifying panels")
    args = parser.parse_args()

    config_path = args.config.resolve()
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
