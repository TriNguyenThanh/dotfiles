#!/usr/bin/env bash
# Khôi phục dữ liệu từ bản backup (do backup-data.sh tạo) về $HOME bằng rsync.
# Tự động xử lý NTFS/FUSE permissions và khôi phục quyền cho ~/.ssh và ~/.gnupg.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
if [[ -d "$SCRIPT_DIR/home" ]]; then
    DEFAULT_SRC="$SCRIPT_DIR"
else
    DEFAULT_SRC="/run/media/trislord/Data/Backup/fedora-kde-11012-2026"
fi

SRC="$DEFAULT_SRC"
TARGET_HOME="$HOME"
DRY_RUN=0
UPDATE_ONLY=0
RSYNC_DELETE=0
WITH_PERMS=1
ASSUME_YES=0
ONLY_ITEMS=()
WARN_ITEMS=()

usage() {
    cat <<EOF
Cách dùng: restore-data.sh [tùy chọn]

Khôi phục dữ liệu từ thư mục backup (<src>/home/) về thư mục home đích (mặc định: \$HOME)
và tự động đặt lại quyền chuẩn cho ~/.ssh và ~/.gnupg.

Mặc định nguồn backup: $DEFAULT_SRC

Tùy chọn:
  -s, --src <dir>       Thư mục backup nguồn (phải chứa thư mục con home/).
  -t, --target <dir>    Thư mục home đích để khôi phục (mặc định: \$HOME).
      --only <path>     Chỉ khôi phục một mục tương đối dưới home/ (vd: .ssh, Code, .gemini).
                        Có thể truyền nhiều lần.
      --dry-run         Chạy thử (không ghi file, không đổi quyền), xem trước thay đổi.
      --update          Chỉ ghi đè nếu file trong backup mới hơn file ở đích (rsync -u).
      --delete          Xóa file thừa ở đích không có trong backup (CHỈ dùng kèm --only).
      --no-perms        Không tự động chạy khôi phục quyền cho .ssh và .gnupg.
  -y, --yes             Không hỏi xác nhận trước khi khôi phục thật.
  -h, --help            Hiển thị hướng dẫn này.
EOF
}

log() { printf '[+] %s\n' "$*"; }
warn() { printf '[!] %s\n' "$*" >&2; }
die() { printf '[✗] %s\n' "$*" >&2; exit 1; }

detect_fs_type() {
    local probe="$1"
    while [[ ! -e "$probe" && "$probe" != "/" ]]; do
        probe="$(dirname "$probe")"
    done
    local fs=""
    if command -v findmnt >/dev/null 2>&1; then
        fs="$(findmnt -n -o FSTYPE -T "$probe" 2>/dev/null || true)"
    fi
    if [[ -z "$fs" ]]; then
        fs="$(stat -f -c '%T' "$probe" 2>/dev/null || echo "unknown")"
    fi
    printf '%s' "$fs"
}

is_windows_or_fuse_fs() {
    [[ "$1" =~ ^(fuse|fuseblk|ntfs|ntfs3|vfat|msdos|exfat)$ ]]
}

run_rsync() {
    local label="$1"
    shift
    local rc=0
    rsync "$@" || rc=$?
    if [[ "$rc" -ne 0 ]]; then
        if [[ "$rc" -eq 23 || "$rc" -eq 24 ]]; then
            warn "Khôi phục $label hoàn tất một phần (rsync exit $rc). Tiếp tục các bước còn lại."
            WARN_ITEMS+=("$label (exit $rc)")
        else
            die "Lỗi rsync nghiêm trọng khi khôi phục $label (exit $rc)"
        fi
    fi
}

restore_ssh_gpg_perms() {
    local target="$1"
    if [[ -d "$target/.ssh" ]]; then
        chmod 700 "$target/.ssh"
        find "$target/.ssh" -type d -exec chmod 700 {} +
        find "$target/.ssh" -type f -exec chmod 600 {} +
        find "$target/.ssh" -type f -name '*.pub' -exec chmod 644 {} +
        log "Đã khôi phục quyền cho $target/.ssh (700/600, *.pub=644)"
    fi
    if [[ -d "$target/.gnupg" ]]; then
        chmod 700 "$target/.gnupg"
        find "$target/.gnupg" -type d -exec chmod 700 {} +
        find "$target/.gnupg" -type f -exec chmod 600 {} +
        log "Đã khôi phục quyền cho $target/.gnupg (700/600)"
    fi
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -s|--src)
            [[ $# -ge 2 ]] || die "Thiếu đường dẫn cho $1"
            SRC="$2"
            shift 2
            ;;
        -t|--target)
            [[ $# -ge 2 ]] || die "Thiếu đường dẫn cho $1"
            TARGET_HOME="$2"
            shift 2
            ;;
        --only)
            [[ $# -ge 2 ]] || die "Thiếu đường dẫn tương đối cho $1"
            ONLY_ITEMS+=("$2")
            shift 2
            ;;
        --dry-run)
            DRY_RUN=1
            shift
            ;;
        --update)
            UPDATE_ONLY=1
            shift
            ;;
        --delete)
            RSYNC_DELETE=1
            shift
            ;;
        --no-perms)
            WITH_PERMS=0
            shift
            ;;
        -y|--yes)
            ASSUME_YES=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            die "Tùy chọn không hợp lệ: $1 (dùng --help để xem hướng dẫn)"
            ;;
    esac
done

command -v rsync >/dev/null 2>&1 || die "Chưa cài đặt rsync."

SRC="${SRC%/}"
TARGET_HOME="${TARGET_HOME%/}"
SRC_HOME="$SRC/home"

[[ -d "$SRC_HOME" ]] || die "Không tìm thấy thư mục nguồn $SRC_HOME"

if [[ "$RSYNC_DELETE" -eq 1 && "${#ONLY_ITEMS[@]}" -eq 0 ]]; then
    die "Không cho phép --delete khi khôi phục toàn bộ \$HOME để tránh xóa nhầm dữ liệu hệ thống mới. Hãy dùng kèm --only."
fi

SRC_FS="$(detect_fs_type "$SRC_HOME")"
TARGET_FS="$(detect_fs_type "$TARGET_HOME")"

RSYNC_BASE_OPTS=(-rlth --human-readable --partial --stats --exclude='*.sock')
if is_windows_or_fuse_fs "$SRC_FS" || is_windows_or_fuse_fs "$TARGET_FS"; then
    log "Phát hiện filesystem '$SRC_FS' -> '$TARGET_FS': bỏ qua owner/group/perms gốc (dùng umask + modify-window=1)"
    RSYNC_BASE_OPTS+=(--no-owner --no-group --no-perms --omit-dir-times --modify-window=1)
else
    RSYNC_BASE_OPTS+=(-p)
    if [[ "$EUID" -eq 0 ]]; then
        RSYNC_BASE_OPTS+=(-o -g)
    fi
fi

if [[ "$UPDATE_ONLY" -eq 1 ]]; then
    RSYNC_BASE_OPTS+=(--update)
fi

if [[ "$DRY_RUN" -eq 1 ]]; then
    RSYNC_BASE_OPTS+=(--dry-run --itemize-changes)
    log "CHẾ ĐỘ DRY-RUN: chỉ mô phỏng, không ghi file và không đổi quyền."
fi

if [[ "$RSYNC_DELETE" -eq 1 ]]; then
    RSYNC_BASE_OPTS+=(--delete)
fi

log "Nguồn backup : $SRC_HOME"
log "Thư mục đích : $TARGET_HOME"
if [[ "${#ONLY_ITEMS[@]}" -gt 0 ]]; then
    log "Phạm vi      : ${ONLY_ITEMS[*]}"
else
    log "Phạm vi      : Toàn bộ $SRC_HOME/"
fi

if [[ "$DRY_RUN" -eq 0 && "$ASSUME_YES" -eq 0 && -t 0 ]]; then
    read -r -p "[?] Tiếp tục khôi phục dữ liệu vào '$TARGET_HOME'? [y/N] " reply
    if [[ ! "$reply" =~ ^[Yy]$ ]]; then
        log "Đã hủy theo yêu cầu người dùng."
        exit 0
    fi
fi

if [[ "$DRY_RUN" -eq 0 ]]; then
    mkdir -p "$TARGET_HOME"
fi

if [[ "${#ONLY_ITEMS[@]}" -eq 0 ]]; then
    run_rsync "toàn bộ home/" "${RSYNC_BASE_OPTS[@]}" "${SRC_HOME}/" "${TARGET_HOME}/"
else
    for raw_rel in "${ONLY_ITEMS[@]}"; do
        rel="${raw_rel#~/}"
        rel="${rel#/}"
        rel="${rel%/}"
        [[ -n "$rel" && "$rel" != "." && "$rel" != *".."* ]] || die "Đường dẫn --only không hợp lệ: $raw_rel"

        src_item="$SRC_HOME/$rel"
        if [[ ! -e "$src_item" && ! -L "$src_item" ]]; then
            warn "Không có trong backup, bỏ qua: $rel"
            WARN_ITEMS+=("$rel (không tồn tại trong backup)")
            continue
        fi

        log "Restore: $rel"
        if [[ -d "$src_item" ]]; then
            dst_dir="$TARGET_HOME/$rel"
            if [[ "$DRY_RUN" -eq 0 ]]; then
                mkdir -p "$dst_dir"
            fi
            run_rsync "$rel" "${RSYNC_BASE_OPTS[@]}" "${src_item}/" "${dst_dir}/"
        else
            dst_parent="$TARGET_HOME/$(dirname "$rel")"
            if [[ "$DRY_RUN" -eq 0 ]]; then
                mkdir -p "$dst_parent"
            fi
            run_rsync "$rel" "${RSYNC_BASE_OPTS[@]}" "$src_item" "$dst_parent/"
        fi
    done
fi

if [[ "$WITH_PERMS" -eq 1 ]]; then
    if [[ "$DRY_RUN" -eq 0 ]]; then
        restore_ssh_gpg_perms "$TARGET_HOME"
    else
        log "DRY-RUN: bỏ qua chmod .ssh và .gnupg (sẽ tự chạy khi bỏ --dry-run)."
    fi
fi

if [[ "${#WARN_ITEMS[@]}" -gt 0 ]]; then
    warn "Các mục có cảnh báo trong quá trình restore:"
    for item in "${WARN_ITEMS[@]}"; do
        warn "  - $item"
    done
fi

if [[ "$DRY_RUN" -eq 0 ]]; then
    log "HOÀN TẤT KHÔI PHỤC!"
    if [[ -d "$SRC/system-info" ]]; then
        log "Danh sách app trước đây được lưu tại: $SRC/system-info/"
        log "  - dnf-userinstalled.txt / dnf-copr.txt / flatpak-apps.txt"
    fi
else
    log "DRY-RUN hoàn tất. Bỏ --dry-run để chạy restore thật."
fi
