#!/usr/bin/env bash
# Cài các skill trong my-agent-skills/ bằng symlink vào ~/.agents/skills và ~/.claude/skills.
set -euo pipefail

SRC="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../my-agent-skills" && pwd)"
TARGETS=("$HOME/.agents/skills" "$HOME/.claude/skills")
# Bản sao lưu phải nằm ngoài thư mục skills để không bị nạp như một skill.
BACKUP="${XDG_DATA_HOME:-$HOME/.local/share}/agent-skills-backup/$(date +%Y%m%d-%H%M%S)"
DRY_RUN=0
NAMES=()

usage() {
    cat <<EOF
Cách dùng: $(basename "$0") [-n|--dry-run] [tên-skill ...]

Không ghi tên thì cài tất cả skill trong $SRC.
  -n, --dry-run   chỉ in ra việc sẽ làm, không thay đổi gì
  -h, --help      hiện trợ giúp
EOF
}

run() {
    if (( DRY_RUN )); then
        printf '    [thử] %s\n' "$*"
    else
        "$@"
    fi
}

while (( $# )); do
    case "$1" in
        -n|--dry-run) DRY_RUN=1 ;;
        -h|--help) usage; exit 0 ;;
        -*) echo "Tùy chọn không hợp lệ: $1" >&2; usage >&2; exit 1 ;;
        *) NAMES+=("$1") ;;
    esac
    shift
done

if (( ${#NAMES[@]} == 0 )); then
    for skill_md in "$SRC"/*/SKILL.md; do
        [[ -f $skill_md ]] && NAMES+=("$(basename "$(dirname "$skill_md")")")
    done
fi

if (( ${#NAMES[@]} == 0 )); then
    echo "Không tìm thấy skill nào trong $SRC" >&2
    exit 1
fi

# Kiểm tra hết tên trước khi thay đổi bất cứ thứ gì.
for name in "${NAMES[@]}"; do
    if [[ $name == */* || ! -f $SRC/$name/SKILL.md ]]; then
        echo "Không có skill '$name' trong $SRC" >&2
        exit 1
    fi
done

for target in "${TARGETS[@]}"; do
    echo "==> $target"
    run mkdir -p "$target"
    for name in "${NAMES[@]}"; do
        src="$SRC/$name"
        dest="$target/$name"

        # Đã trỏ đúng, hoặc thư mục đích chính là nguồn.
        if [[ $dest -ef $src ]]; then
            echo "  = $name (đã cài)"
            continue
        fi

        if [[ -e $dest || -L $dest ]]; then
            backup_dir="$BACKUP/$(basename "$(dirname "$target")")"
            run mkdir -p "$backup_dir"
            run mv "$dest" "$backup_dir/$name"
            echo "  ~ $name (sao lưu bản cũ vào $backup_dir)"
        fi

        run ln -s "$src" "$dest"
        echo "  + $name"
    done
done
