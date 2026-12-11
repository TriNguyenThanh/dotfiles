#!/usr/bin/env bash
# Backup dữ liệu quan trọng trước khi cài lại hệ điều hành bằng rsync.
# Tự động loại bỏ cache, .venv, node_modules và rác Hyprland/KDE cũ.
set -euo pipefail

DEFAULT_DEST="/run/media/trislord/Data/Backup/fedora-kde-11012-2026/"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
DEST="$DEFAULT_DEST"
DRY_RUN=0
WITH_AGENTS=1
WITH_ZALO=0
WITH_CHROME=0
WITH_FONTS=0
FULL_DOWNLOADS=0
RSYNC_DELETE=0
WARN_ITEMS=()

usage() {
    cat <<'EOF'
Cách dùng: backup-data.sh [tùy chọn]

Mặc định backup ra /run/media/trislord/Data/Backup/fedora-kde-11012-2026/ gồm:
  - Keys & định danh (.ssh, .gnupg, .gitconfig, VPS keys, Backup codes)
  - Tài liệu cá nhân (Documents, Pictures, Videos, Downloads đã lọc file cài)
  - Toàn bộ ~/Code (tự động bỏ .venv, venv, node_modules, __pycache__, cache)
  - Cấu hình shell & dev sạch (.zshrc, .bashrc, Code/Antigravity User settings, DBeaver/DbGate/Bruno)
  - Lịch sử chat & config AI Agents (Antigravity, Antigravity CLI, Codex, Claude, ZCode)
  - Danh sách app đang cài (DNF & Flatpak) để đối chiếu sau khi cài lại OS

Tùy chọn:
  -d, --dest <dir>      Thư mục đích để lưu backup.
      --dry-run         Chạy thử (không ghi file), xem trước dung lượng và danh sách file.
      --no-agents       Không backup lịch sử chat & cấu hình AI Agents.
      --with-zalo       Backup thêm ~/.config/ZaloData (~3.5 GB).
      --with-chrome     Backup thêm profile Chrome (~/.config/google-chrome/Default, bỏ Cache).
      --with-fonts      Backup thêm ~/Fonts (~2.4 GB).
      --full-downloads  Copy toàn bộ ~/Downloads kể cả file .rpm/.zip cài đặt/.crdownload.
      --delete          Xóa file ở đích nếu không còn ở nguồn (mặc định: KHÔNG xóa).
  -h, --help            Hiển thị hướng dẫn này.
EOF
}

log() { printf '[+] %s\n' "$*"; }
warn() { printf '[!] %s\n' "$*" >&2; }
die() { printf '[✗] %s\n' "$*" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        -d|--dest)
            [[ $# -ge 2 ]] || die "Thiếu đường dẫn cho $1"
            DEST="$2"
            shift 2
            ;;
        --dry-run)
            DRY_RUN=1
            shift
            ;;
        --no-agents)
            WITH_AGENTS=0
            shift
            ;;
        --with-zalo)
            WITH_ZALO=1
            shift
            ;;
        --with-chrome)
            WITH_CHROME=1
            shift
            ;;
        --with-fonts)
            WITH_FONTS=1
            shift
            ;;
        --full-downloads)
            FULL_DOWNLOADS=1
            shift
            ;;
        --delete)
            RSYNC_DELETE=1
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

if [[ "$DRY_RUN" -eq 0 ]]; then
    mkdir -p "$DEST"
fi

# Xác định loại filesystem tại đích để cấu hình flag rsync phù hợp (đặc biệt cho NTFS/exFAT)
TARGET_PROBE="$DEST"
while [[ ! -e "$TARGET_PROBE" && "$TARGET_PROBE" != "/" ]]; do
    TARGET_PROBE="$(dirname "$TARGET_PROBE")"
done
FS_TYPE=""
if command -v findmnt >/dev/null 2>&1; then
    FS_TYPE="$(findmnt -n -o FSTYPE -T "$TARGET_PROBE" 2>/dev/null || true)"
fi
if [[ -z "$FS_TYPE" ]]; then
    FS_TYPE="$(stat -f -c '%T' "$TARGET_PROBE" 2>/dev/null || echo "unknown")"
fi

RSYNC_BASE_OPTS=(-rlth --human-readable --partial --stats --exclude='*.sock')
if [[ "$FS_TYPE" =~ ^(fuse|fuseblk|ntfs|ntfs3|vfat|msdos|exfat)$ ]]; then
    log "Đích đang dùng filesystem '$FS_TYPE' (Windows/NTFS/FUSE): bật --no-owner --no-group --no-perms --omit-dir-times --modify-window=1"
    RSYNC_BASE_OPTS+=(--no-owner --no-group --no-perms --omit-dir-times --modify-window=1)
else
    RSYNC_BASE_OPTS+=(-p -o -g)
fi

if [[ "$DRY_RUN" -eq 1 ]]; then
    RSYNC_BASE_OPTS+=(--dry-run --itemize-changes)
    log "CHẾ ĐỘ DRY-RUN: chỉ mô phỏng, không ghi dữ liệu."
fi

if [[ "$RSYNC_DELETE" -eq 1 ]]; then
    RSYNC_BASE_OPTS+=(--delete)
fi

# Hàm sync thư mục/file giữ nguyên cấu trúc tương đối dưới $HOME vào $DEST/home/
sync_rel() {
    local rel_path="$1"
    shift
    local src="$HOME/$rel_path"
    if [[ ! -e "$src" ]]; then
        return 0
    fi

    local dst_parent="$DEST/home/$(dirname "$rel_path")"
    if [[ "$DRY_RUN" -eq 0 ]]; then
        mkdir -p "$dst_parent"
    fi

    log "Sync: ~/$rel_path"
    local rc=0
    if [[ -d "$src" ]]; then
        local dst_dir="$DEST/home/$rel_path"
        if [[ "$DRY_RUN" -eq 0 ]]; then
            mkdir -p "$dst_dir"
        fi
        rsync "${RSYNC_BASE_OPTS[@]}" "$@" "${src%/}/" "${dst_dir%/}/" || rc=$?
    else
        rsync "${RSYNC_BASE_OPTS[@]}" "$@" "$src" "$dst_parent/" || rc=$?
    fi

    if [[ "$rc" -ne 0 ]]; then
        if [[ "$rc" -eq 23 || "$rc" -eq 24 ]]; then
            warn "Sync ~/$rel_path hoàn tất một phần (rsync exit $rc: file không đọc được hoặc thay đổi giữa chừng). Tiếp tục các mục khác."
            WARN_ITEMS+=("~/$rel_path (exit $rc)")
        else
            die "Lỗi rsync nghiêm trọng khi sync ~/$rel_path (exit $rc)"
        fi
    fi
}

log "Thư mục nguồn: $HOME"
log "Thư mục đích : $DEST"

# 1. Keys, chứng chỉ & định danh
log "=== 1/6: Keys, chứng chỉ & định danh ==="
sync_rel ".ssh"
sync_rel ".gnupg" --exclude='S.*'
sync_rel ".gitconfig"

# 2. Tài liệu, ảnh, video cá nhân & Downloads
log "=== 2/6: Tài liệu, ảnh, video cá nhân ==="
sync_rel "Documents" --exclude='.tmp/'
sync_rel "Pictures"
sync_rel "Videos"

if [[ "$FULL_DOWNLOADS" -eq 1 ]]; then
    sync_rel "Downloads"
else
    sync_rel "Downloads" \
        --exclude='*.rpm' \
        --exclude='*.deb' \
        --exclude='*.AppImage' \
        --exclude='*.appimage' \
        --exclude='*.iso' \
        --exclude='*.crdownload' \
        --exclude='Unconfirmed *.crdownload' \
        --exclude='TLauncher*.zip' \
        --exclude='apache-jmeter-*.zip' \
        --exclude='CLIProxyAPI_*.tar.gz' \
        --exclude='ZCode-*.rpm'
fi

# 3. Source code (loại trừ môi trường ảo & cache build nặng)
log "=== 3/6: Source code (~/Code) ==="
sync_rel "Code" \
    --exclude='.venv/' \
    --exclude='venv/' \
    --exclude='node_modules/' \
    --exclude='__pycache__/' \
    --exclude='.pytest_cache/' \
    --exclude='.mypy_cache/' \
    --exclude='.ruff_cache/' \
    --exclude='.tox/' \
    --exclude='.cache/'

# 4. Cấu hình Shell, IDE, DB/API clients & Applications
log "=== 4/6: Cấu hình Shell, IDE & DB/API tools ==="
for f in .zshrc .bashrc .bash_profile .profile .zprofile; do
    sync_rel "$f"
done

# IDE user settings (tránh copy toàn bộ cache & extensions)
sync_rel ".config/Code/User" --exclude='globalStorage/' --exclude='workspaceStorage/' --exclude='History/'
sync_rel ".config/Antigravity/User" --exclude='globalStorage/' --exclude='workspaceStorage/' --exclude='History/'
sync_rel ".config/Antigravity IDE/User" --exclude='globalStorage/' --exclude='workspaceStorage/' --exclude='History/'

# DB & API clients
sync_rel ".local/share/DBeaverData/workspace6"
sync_rel ".var/app/org.dbgate.DbGate/.dbgate"
sync_rel ".config/bruno" --exclude='Cache/' --exclude='Code Cache/' --exclude='GPUCache/' --exclude='Dawn*Cache/' --exclude='Crashpad/'
sync_rel ".config/apidog" --exclude='Cache/' --exclude='Code Cache/' --exclude='GPUCache/' --exclude='Dawn*Cache/' --exclude='Crashpad/'
sync_rel ".local/share/reqable" --exclude='cache/' --exclude='logs/'
sync_rel ".var/app/com.getpostman.Postman" --exclude='cache/'
sync_rel "Postman"
sync_rel "Applications"

# 5. Lịch sử chat & cấu hình AI Agents
if [[ "$WITH_AGENTS" -eq 1 ]]; then
    log "=== 5/6: Lịch sử chat & cấu hình AI Agents ==="
    # Antigravity & Antigravity CLI
    for item in conversations brain conversation_summaries.db antigravity_state.pbtxt agyhub_summaries_proto.pb annotations knowledge skills mcp_config.json; do
        sync_rel ".gemini/antigravity/$item"
    done
    sync_rel ".gemini/antigravity-cli" --exclude='cache/' --exclude='log/' --exclude='crashes/'
    for item in GEMINI.md settings.json config; do
        sync_rel ".gemini/$item"
    done
    sync_rel ".agents"

    # Codex CLI
    sync_rel ".codex" \
        --exclude='packages/' \
        --exclude='cache/' \
        --exclude='logs_2.sqlite*' \
        --exclude='tmp/' \
        --exclude='.tmp/' \
        --exclude='vendor_imports/'

    # Claude Code
    sync_rel ".claude.json"
    sync_rel ".claude" --exclude='backups/' --exclude='shell-snapshots/'

else
    log "=== 5/6: Bỏ qua AI Agents (--no-agents) ==="
fi

# 6. Tùy chọn thêm (Zalo, Chrome, Fonts) & Snapshot danh sách gói
log "=== 6/6: Tùy chọn bổ sung & danh sách app ==="
if [[ "$WITH_ZALO" -eq 1 ]]; then
    sync_rel ".config/ZaloData" --exclude='*Cache*/' --exclude='GPUCache/'
fi

if [[ "$WITH_CHROME" -eq 1 ]]; then
    sync_rel ".config/google-chrome/Default" \
        --exclude='Cache/' \
        --exclude='Code Cache/' \
        --exclude='GPUCache/' \
        --exclude='Dawn*Cache/' \
        --exclude='Service Worker/CacheStorage/'
    sync_rel ".config/google-chrome/Local State"
fi

if [[ "$WITH_FONTS" -eq 1 ]]; then
    sync_rel "Fonts"
fi

if [[ "$DRY_RUN" -eq 0 ]]; then
    mkdir -p "$DEST/system-info"
    dnf repoquery --userinstalled --qf "%{name}\n" 2>/dev/null | sort -u > "$DEST/system-info/dnf-userinstalled.txt" || true
    dnf copr list 2>/dev/null > "$DEST/system-info/dnf-copr.txt" || true
    flatpak list --app --columns=name,application,version 2>/dev/null > "$DEST/system-info/flatpak-apps.txt" || true

    # Tạo script khôi phục quyền cho .ssh và .gnupg sau khi chép từ NTFS về Linux
    cat > "$DEST/restore-perms.sh" <<'RESTORE_EOF'
#!/usr/bin/env bash
set -euo pipefail
if [[ -d "$HOME/.ssh" ]]; then
    chmod 700 "$HOME/.ssh"
    find "$HOME/.ssh" -maxdepth 1 -type f -exec chmod 600 {} +
    find "$HOME/.ssh" -maxdepth 1 -name '*.pub' -exec chmod 644 {} +
fi
if [[ -d "$HOME/.gnupg" ]]; then
    chmod 700 "$HOME/.gnupg"
    find "$HOME/.gnupg" -type d -exec chmod 700 {} +
    find "$HOME/.gnupg" -type f -exec chmod 600 {} +
fi
printf '[+] Đã khôi phục quyền cho ~/.ssh và ~/.gnupg\n'
RESTORE_EOF
    chmod +x "$DEST/restore-perms.sh"

    if [[ -f "$SCRIPT_DIR/restore-data.sh" ]]; then
        install -m 755 "$SCRIPT_DIR/restore-data.sh" "$DEST/restore-data.sh"
    fi

    if [[ "${#WARN_ITEMS[@]}" -gt 0 ]]; then
        warn "Các mục có cảnh báo sync một phần (kiểm tra quyền file nguồn nếu cần):"
        for item in "${WARN_ITEMS[@]}"; do
            warn "  - $item"
        done
    fi

    log "HOÀN TẤT! Dung lượng bản backup tại $DEST:"
    du -sh "$DEST"
    if [[ -f "$DEST/restore-data.sh" ]]; then
        log "Lưu ý: sau khi cài OS mới, chạy $DEST/restore-data.sh --dry-run (rồi bỏ --dry-run) để khôi phục dữ liệu & quyền."
    else
        log "Lưu ý: sau khi cài OS mới và copy lại thư mục home/, hãy chạy: $DEST/restore-perms.sh"
    fi
else
    if [[ "${#WARN_ITEMS[@]}" -gt 0 ]]; then
        warn "Các mục có cảnh báo trong lúc dry-run:"
        for item in "${WARN_ITEMS[@]}"; do
            warn "  - $item"
        done
    fi
    log "DRY-RUN hoàn tất. Bỏ --dry-run để chạy backup thật."
fi
