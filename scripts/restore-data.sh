#!/usr/bin/env bash
# Khôi phục dữ liệu từ bản backup (do backup-data.sh tạo) về $HOME bằng rsync.
# Hiển thị tiến trình trực tiếp từng mục, xử lý NTFS/FUSE permissions và khôi phục quyền chuẩn Linux.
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
VERBOSE=0
ASSUME_YES=0
ONLY_ITEMS=()
WARN_ITEMS=()
SKIPPED_ITEMS=()
OK_COUNT=0
TOTAL_START_TS="$(date +%s)"

if [[ -t 1 ]]; then
    C_RESET=$'\033[0m'
    C_BOLD=$'\033[1m'
    C_DIM=$'\033[2m'
    C_CYAN=$'\033[36m'
    C_GREEN=$'\033[32m'
    C_YELLOW=$'\033[33m'
    C_RED=$'\033[31m'
else
    C_RESET=""
    C_BOLD=""
    C_DIM=""
    C_CYAN=""
    C_GREEN=""
    C_YELLOW=""
    C_RED=""
fi

usage() {
    cat <<EOF
Cách dùng: restore-data.sh [tùy chọn]

Khôi phục dữ liệu từ thư mục backup (<src>/home/) về thư mục home đích (mặc định: \$HOME),
hiển thị tiến trình trực tiếp theo từng mục và tự động đặt lại quyền chuẩn cho:
  - ~/.ssh và ~/.gnupg (700/600, *.pub=644)
  - Các repository Git (khôi phục đúng mode 100755/100644 theo Git index)
  - ~/Applications (*.AppImage, *.appimage), ~/.local/bin/* và các file *.sh

Mặc định nguồn backup: $DEFAULT_SRC

Tùy chọn:
  -s, --src <dir>       Thư mục backup nguồn (phải chứa thư mục con home/).
  -t, --target <dir>    Thư mục home đích để khôi phục (mặc định: \$HOME).
      --only <path>     Chỉ khôi phục một mục tương đối dưới home/ (vd: .ssh, Code, .gemini).
                        Có thể truyền nhiều lần.
      --dry-run         Chạy thử (không ghi file, không đổi quyền), xem trước danh sách thay đổi.
      --update          Chỉ ghi đè nếu file trong backup mới hơn file ở đích (rsync --update).
      --delete          Xóa file thừa ở đích không có trong backup (CHỈ dùng kèm --only cho thư mục).
      --no-perms        Không tự động chạy khôi phục quyền sau khi restore.
  -v, --verbose         Hiển thị thêm tên từng file đang được đồng bộ.
  -y, --yes             Không hỏi xác nhận trước khi khôi phục thật.
  -h, --help            Hiển thị hướng dẫn này.
EOF
}

log() { printf '%s[+]%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
info() { printf '%s[i]%s %s\n' "$C_CYAN" "$C_RESET" "$*"; }
warn() { printf '%s[!]%s %s\n' "$C_YELLOW" "$C_RESET" "$*" >&2; }
die() { printf '%s[✗]%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; exit 1; }

format_duration() {
    local secs="$1"
    if (( secs < 60 )); then
        printf '%ds' "$secs"
    elif (( secs < 3600 )); then
        printf '%dm%02ds' "$((secs / 60))" "$((secs % 60))"
    else
        printf '%dh%02dm%02ds' "$((secs / 3600))" "$(((secs % 3600) / 60))" "$((secs % 60))"
    fi
}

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
    [[ "$1" =~ ^(fuse(\..*)?|fuseblk|ntfs|ntfs3|vfat|msdos|exfat)$ ]]
}

normalize_rel_path() {
    local raw="$1"
    local rel="${raw#~/}"
    rel="${rel#/}"
    rel="${rel%/}"
    while [[ "$rel" == ./* ]]; do
        rel="${rel#./}"
    done
    if [[ -z "$rel" || "$rel" == "." || "$rel" == ".." || "$rel" == ../* || "$rel" == */.. || "$rel" == */../* ]]; then
        die "Đường dẫn --only không hợp lệ: $raw"
    fi
    printf '%s' "$rel"
}

run_rsync_item() {
    local idx="$1"
    local total="$2"
    local rel="$3"
    local src_item="$SRC_HOME/$rel"
    local is_dir=0
    if [[ -d "$src_item" && ! -L "$src_item" ]]; then
        is_dir=1
    fi

    local item_opts=("${RSYNC_BASE_OPTS[@]}")
    if [[ "$RSYNC_DELETE" -eq 1 && "$is_dir" -eq 1 ]]; then
        item_opts+=(--delete)
    fi

    local src_arg
    if [[ "$is_dir" -eq 1 ]]; then
        src_arg="${SRC_HOME}/./${rel}/"
    else
        src_arg="${SRC_HOME}/./${rel}"
    fi

    printf '\n%s[%d/%d]%s %sKhôi phục:%s %s\n' \
        "$C_CYAN$C_BOLD" "$idx" "$total" "$C_RESET" "$C_BOLD" "$C_RESET" "$rel"

    local step_start
    step_start="$(date +%s)"
    local rc=0
    rsync "${item_opts[@]}" -R "$src_arg" "${TARGET_HOME}/" || rc=$?
    local step_elapsed=$(( $(date +%s) - step_start ))

    if [[ "$rc" -eq 0 ]]; then
        OK_COUNT=$((OK_COUNT + 1))
        log "Hoàn tất $rel ($(format_duration "$step_elapsed"))"
    elif [[ "$rc" -eq 23 || "$rc" -eq 24 ]]; then
        warn "Khôi phục $rel hoàn tất một phần (rsync exit $rc, $(format_duration "$step_elapsed")). Tiếp tục các mục còn lại."
        WARN_ITEMS+=("$rel (rsync exit $rc)")
    else
        die "Lỗi rsync nghiêm trọng khi khôi phục $rel (exit $rc)"
    fi
}

fix_ssh_perms() {
    local ssh_dir="$1"
    [[ -d "$ssh_dir" ]] || return 0
    chmod 700 "$ssh_dir"
    find "$ssh_dir" -type d -exec chmod 700 {} +
    find "$ssh_dir" -type f -exec chmod 600 {} +
    find "$ssh_dir" -type f -name '*.pub' -exec chmod 644 {} +
    log "Đã đặt quyền chuẩn cho $ssh_dir (700/600, *.pub=644)"
}

fix_gnupg_perms() {
    local gpg_dir="$1"
    [[ -d "$gpg_dir" ]] || return 0
    chmod 700 "$gpg_dir"
    find "$gpg_dir" -type d -exec chmod 700 {} +
    find "$gpg_dir" -type f -exec chmod 600 {} +
    log "Đã đặt quyền chuẩn cho $gpg_dir (700/600)"
}

fix_git_repo_modes() {
    local repo_dir="$1"
    command -v git >/dev/null 2>&1 || return 0
    [[ -d "$repo_dir/.git" ]] || return 0

    local exec_count=0
    local file_count=0
    while IFS= read -r -d '' entry; do
        local mode="${entry%% *}"
        local path="${entry#*$'\t'}"
        local full="$repo_dir/$path"
        [[ -e "$full" && ! -L "$full" ]] || continue
        if [[ "$mode" == "100755" ]]; then
            chmod 755 "$full" 2>/dev/null || true
            exec_count=$((exec_count + 1))
        elif [[ "$mode" == "100644" ]]; then
            chmod 644 "$full" 2>/dev/null || true
            file_count=$((file_count + 1))
        fi
    done < <(git -C "$repo_dir" ls-files -z -s 2>/dev/null || true)

    log "Đã đồng bộ quyền Git repo $repo_dir ($exec_count file +x, $file_count file thường)"
}

fix_exec_perms_in_dir() {
    local base_dir="$1"
    [[ -d "$base_dir" ]] || return 0
    find "$base_dir" -type f \( -iname '*.sh' -o -iname '*.AppImage' \) -exec chmod 755 {} + 2>/dev/null || true
}

restore_perms() {
    local target="$1"
    shift
    local restored_items=("$@")

    log "=== Khôi phục quyền chuẩn Linux ==="
    if [[ "${#ONLY_ITEMS[@]}" -eq 0 ]]; then
        fix_ssh_perms "$target/.ssh"
        fix_gnupg_perms "$target/.gnupg"

        if [[ -d "$target/Code" ]]; then
            while IFS= read -r -d '' gitdir; do
                fix_git_repo_modes "$(dirname "$gitdir")"
            done < <(find "$target/Code" -maxdepth 4 -type d -name '.git' -print0 2>/dev/null || true)
        fi
        if [[ -d "$target/.agents/.git" ]]; then
            fix_git_repo_modes "$target/.agents"
        fi
        if [[ -d "$target/Applications" ]]; then
            find "$target/Applications" -maxdepth 2 -type f \( -iname '*.AppImage' -o -iname '*.sh' \) -exec chmod 755 {} + 2>/dev/null || true
            log "Đã đặt quyền thực thi cho $target/Applications"
        fi
        if [[ -d "$target/.local/bin" ]]; then
            find "$target/.local/bin" -type f -exec chmod 755 {} + 2>/dev/null || true
            log "Đã đặt quyền thực thi cho $target/.local/bin"
        fi
    else
        local rel
        for rel in "${restored_items[@]}"; do
            local p="$target/$rel"
            case "$rel" in
                .ssh|.ssh/*)
                    fix_ssh_perms "$target/.ssh"
                    ;;
                .gnupg|.gnupg/*)
                    fix_gnupg_perms "$target/.gnupg"
                    ;;
                Applications|Applications/*)
                    [[ -d "$p" ]] && find "$p" -maxdepth 2 -type f \( -iname '*.AppImage' -o -iname '*.sh' \) -exec chmod 755 {} + 2>/dev/null || true
                    [[ -f "$p" ]] && chmod 755 "$p" 2>/dev/null || true
                    ;;
                .local/bin|.local/bin/*)
                    [[ -d "$p" ]] && find "$p" -type f -exec chmod 755 {} + 2>/dev/null || true
                    [[ -f "$p" ]] && chmod 755 "$p" 2>/dev/null || true
                    ;;
                *)
                    if [[ -d "$p" ]]; then
                        while IFS= read -r -d '' gitdir; do
                            fix_git_repo_modes "$(dirname "$gitdir")"
                        done < <(find "$p" -maxdepth 4 -type d -name '.git' -print0 2>/dev/null || true)
                        fix_exec_perms_in_dir "$p"
                    fi
                    ;;
            esac
        done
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
        -v|--verbose)
            VERBOSE=1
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
[[ -n "$TARGET_HOME" ]] || TARGET_HOME="/"
SRC_HOME="$SRC/home"

if [[ ! -d "$SRC_HOME" ]]; then
    die "Không tìm thấy thư mục nguồn: $SRC_HOME (kiểm tra lại ổ backup đã mount chưa hoặc truyền -s <dir>)"
fi

if [[ "$RSYNC_DELETE" -eq 1 && "${#ONLY_ITEMS[@]}" -eq 0 ]]; then
    die "Không cho phép --delete khi khôi phục toàn bộ \$HOME để tránh xóa nhầm dữ liệu hệ thống mới. Hãy dùng kèm --only."
fi

SRC_FS="$(detect_fs_type "$SRC_HOME")"
TARGET_FS="$(detect_fs_type "$TARGET_HOME")"

RSYNC_BASE_OPTS=(-rlth --human-readable --partial --stats --exclude='*.sock')

if is_windows_or_fuse_fs "$SRC_FS" || is_windows_or_fuse_fs "$TARGET_FS"; then
    if is_windows_or_fuse_fs "$TARGET_FS"; then
        info "Filesystem '$SRC_FS' -> '$TARGET_FS': bỏ qua owner/group/perms (đích là Windows/FUSE)"
        RSYNC_BASE_OPTS+=(--no-owner --no-group --no-perms --omit-dir-times --modify-window=1)
    else
        info "Filesystem '$SRC_FS' -> '$TARGET_FS': chuẩn hóa quyền 755/644 thay cho quyền 777 từ NTFS/FUSE (modify-window=1)"
        RSYNC_BASE_OPTS+=(--no-owner --no-group --perms --chmod=Du=rwx,Dg=rx,Do=rx,Fu=rw,Fg=r,Fo=r --omit-dir-times --modify-window=1)
    fi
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
else
    if [[ "$VERBOSE" -eq 1 ]]; then
        RSYNC_BASE_OPTS+=(-v --info=progress2)
    else
        RSYNC_BASE_OPTS+=(--info=progress2)
    fi
fi

RESTORE_TARGETS=()
if [[ "${#ONLY_ITEMS[@]}" -eq 0 ]]; then
    shopt -s dotglob nullglob
    for entry in "$SRC_HOME"/*; do
        base="$(basename "$entry")"
        [[ "$base" == "." || "$base" == ".." ]] && continue
        RESTORE_TARGETS+=("$base")
    done
    shopt -u dotglob nullglob
    [[ "${#RESTORE_TARGETS[@]}" -gt 0 ]] || die "Thư mục backup $SRC_HOME đang trống."
else
    for raw_rel in "${ONLY_ITEMS[@]}"; do
        rel="$(normalize_rel_path "$raw_rel")"
        # Tránh thêm trùng lặp nếu người dùng truyền trùng --only
        dup=0
        for existing in "${RESTORE_TARGETS[@]}"; do
            if [[ "$existing" == "$rel" ]]; then
                dup=1
                break
            fi
        done
        if [[ "$dup" -eq 0 ]]; then
            RESTORE_TARGETS+=("$rel")
        fi
    done
fi

printf '%s========================================================================%s\n' "$C_CYAN" "$C_RESET"
printf '%s                   KHÔI PHỤC DỮ LIỆU (RESTORE-DATA)                    %s\n' "$C_BOLD" "$C_RESET"
printf '%s========================================================================%s\n' "$C_CYAN" "$C_RESET"
info "Nguồn backup : $SRC_HOME ($SRC_FS)"
info "Thư mục đích : $TARGET_HOME ($TARGET_FS)"
info "Tổng số mục  : ${#RESTORE_TARGETS[@]}"
if [[ "$DRY_RUN" -eq 1 ]]; then
    warn "CHẾ ĐỘ DRY-RUN: chỉ mô phỏng, không ghi file và không đổi quyền."
fi
if [[ "${#ONLY_ITEMS[@]}" -gt 0 ]]; then
    info "Phạm vi      : ${RESTORE_TARGETS[*]}"
else
    info "Phạm vi      : Toàn bộ các mục trong $SRC_HOME/"
fi
printf '%s------------------------------------------------------------------------%s\n' "$C_DIM" "$C_RESET"

if [[ "$DRY_RUN" -eq 0 && "$ASSUME_YES" -eq 0 && -t 0 ]]; then
    read -r -p "[?] Tiếp tục khôi phục ${#RESTORE_TARGETS[@]} mục vào '$TARGET_HOME'? [y/N] " reply
    if [[ ! "$reply" =~ ^[Yy]$ ]]; then
        log "Đã hủy theo yêu cầu người dùng."
        exit 0
    fi
fi

if [[ "$DRY_RUN" -eq 0 ]]; then
    mkdir -p "$TARGET_HOME"
fi

VALID_RESTORED=()
TOTAL_COUNT="${#RESTORE_TARGETS[@]}"
IDX=0
for rel in "${RESTORE_TARGETS[@]}"; do
    IDX=$((IDX + 1))
    src_item="$SRC_HOME/$rel"
    if [[ ! -e "$src_item" && ! -L "$src_item" ]]; then
        printf '\n%s[%d/%d]%s Bỏ qua (không có trong backup): %s\n' \
            "$C_YELLOW" "$IDX" "$TOTAL_COUNT" "$C_RESET" "$rel"
        SKIPPED_ITEMS+=("$rel")
        continue
    fi
    VALID_RESTORED+=("$rel")
    run_rsync_item "$IDX" "$TOTAL_COUNT" "$rel"
done

if [[ "$WITH_PERMS" -eq 1 ]]; then
    if [[ "$DRY_RUN" -eq 1 ]]; then
        info "DRY-RUN: bỏ qua bước khôi phục quyền (.ssh, .gnupg, Git repos, Applications)."
    elif is_windows_or_fuse_fs "$TARGET_FS"; then
        warn "Đích là filesystem '$TARGET_FS', bỏ qua bước đặt quyền Linux."
    elif [[ "${#VALID_RESTORED[@]}" -gt 0 ]]; then
        printf '\n'
        restore_perms "$TARGET_HOME" "${VALID_RESTORED[@]}"
    fi
fi

TOTAL_ELAPSED=$(( $(date +%s) - TOTAL_START_TS ))
printf '\n%s========================================================================%s\n' "$C_CYAN" "$C_RESET"
printf '%s                         TỔNG KẾT KHÔI PHỤC                             %s\n' "$C_BOLD" "$C_RESET"
printf '%s========================================================================%s\n' "$C_CYAN" "$C_RESET"
log "Thời gian    : $(format_duration "$TOTAL_ELAPSED")"
log "Thành công   : $OK_COUNT/$TOTAL_COUNT mục"
if [[ "${#SKIPPED_ITEMS[@]}" -gt 0 ]]; then
    warn "Bỏ qua (${#SKIPPED_ITEMS[@]}): ${SKIPPED_ITEMS[*]}"
fi
if [[ "${#WARN_ITEMS[@]}" -gt 0 ]]; then
    warn "Cảnh báo một phần (${#WARN_ITEMS[@]}):"
    for item in "${WARN_ITEMS[@]}"; do
        warn "  - $item"
    done
fi

if [[ "$DRY_RUN" -eq 0 ]]; then
    if [[ -d "$SRC/system-info" ]]; then
        info "Danh sách app cũ lưu tại: $SRC/system-info/ (dnf-userinstalled.txt, dnf-copr.txt, flatpak-apps.txt)"
    fi
    log "HOÀN TẤT KHÔI PHỤC!"
else
    log "DRY-RUN hoàn tất. Bỏ --dry-run để chạy restore thật."
fi
