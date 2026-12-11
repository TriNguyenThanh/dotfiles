import json
import os
import re
import subprocess
import sys
from pathlib import Path

MODMASKS = [
    (64, "SUPER"),
    (4, "CTRL"),
    (8, "ALT"),
    (1, "SHIFT"),
    (2, "CAPS"),
    (16, "MOD2"),
    (32, "MOD3"),
    (128, "MOD5"),
]


def decode_modmask(mask: int) -> list[str]:
    return [name for bit, name in MODMASKS if mask & bit]


def get_binds_from_hyprctl() -> list[tuple[str, str, str]]:
    res = subprocess.run(
        ["hyprctl", "binds", "-j"],
        capture_output=True,
        text=True,
        check=True,
    )
    binds = json.loads(res.stdout)
    rows = []
    for b in binds:
        mods = decode_modmask(b.get("modmask", 0))
        key = b.get("key") or (f"code:{b['keycode']}" if b.get("keycode") else "")
        combo = " + ".join(mods + ([key] if key else []))
        submap = b.get("submap", "")
        if submap:
            combo = f"[{submap}] {combo}"

        dispatcher = b.get("dispatcher", "")
        arg = b.get("arg", "")
        action = f"{dispatcher} {arg}".strip()
        desc = b.get("description", "").strip()
        rows.append((combo, action, desc))
    return rows


def parse_conf_file(path: Path, variables: dict[str, str], visited: set[Path]) -> list[tuple[str, str, str]]:
    path = path.expanduser().resolve()
    if not path.is_file() or path in visited:
        return []
    visited.add(path)

    rows = []
    for raw_line in path.read_text(encoding="utf-8", errors="ignore").splitlines():
        line = raw_line.split("#", 1)[0].strip()
        if not line:
            continue

        # Ghi nhận biến ($mainMod = SUPER, ...)
        var_match = re.match(r"^(\$\w+)\s*=\s*(.+)$", line)
        if var_match:
            variables[var_match.group(1)] = var_match.group(2).strip()
            continue

        # Theo dõi các file được include bằng source = ...
        src_match = re.match(r"^source\s*=\s*(.+)$", line)
        if src_match:
            src_pattern = src_match.group(1).strip()
            src_path = Path(src_pattern).expanduser()
            if not src_path.is_absolute():
                src_path = path.parent / src_path
            for matched in sorted(src_path.parent.glob(src_path.name)):
                rows.extend(parse_conf_file(matched, variables, visited))
            continue

        # Bắt các khai báo bind, bindd, binde, bindl, bindm, ...
        bind_match = re.match(r"^(bind[a-z]*)\s*=\s*(.+)$", line)
        if bind_match:
            bind_type, content = bind_match.groups()
            for var, val in sorted(variables.items(), key=lambda x: -len(x[0])):
                content = content.replace(var, val)

            parts = [p.strip() for p in content.split(",")]
            if len(parts) < 3:
                continue

            mods = " + ".join(parts[0].split())
            key = parts[1]
            combo = f"{mods} + {key}" if mods else key

            if "d" in bind_type[4:] and len(parts) >= 4:
                desc = parts[2]
                action = " ".join(p for p in parts[3:] if p)
            else:
                desc = ""
                action = " ".join(p for p in parts[2:] if p)

            rows.append((combo, action, desc))
    return rows


def main() -> None:
    try:
        rows = get_binds_from_hyprctl()
        source = "hyprctl (runtime)"
    except (FileNotFoundError, subprocess.CalledProcessError, json.JSONDecodeError):
        conf = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("~/.config/hypr/hyprland.conf")
        rows = parse_conf_file(conf, {}, set())
        source = f"file ({conf.expanduser()})"

    if not rows:
        print(f"Không tìm thấy phím tắt nào từ {source}.", file=sys.stderr)
        sys.exit(1)

    w_combo = max(len(r[0]) for r in rows)
    w_action = max(len(r[1]) for r in rows)

    print(f"Nguồn: {source} | Tổng: {len(rows)} phím tắt\n")
    print(f"{'PHÍM TẮT':<{w_combo}}  {'LỆNH THỰC THI':<{w_action}}  MÔ TẢ")
    print("-" * (w_combo + w_action + 16))
    for combo, action, desc in rows:
        print(f"{combo:<{w_combo}}  {action:<{w_action}}  {desc}")


if __name__ == "__main__":
    main()
