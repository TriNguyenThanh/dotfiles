#!/bin/bash

# Dừng script nếu có lỗi xảy ra
set -e

# Định nghĩa thư mục đích lưu file backup (mặc định lưu ra ngoài Desktop hoặc thư mục hiện tại)
# Bạn có thể đổi đường dẫn này sang ổ đĩa cứng di động (ví dụ: /run/media/username/TênỔĐĩa/backup)
BACKUP_DIR="$HOME/Backup"
DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="fedora_kde_backup_$DATE.tar.gz"
DEST_PATH="$BACKUP_DIR/$BACKUP_NAME"

echo "=== Bắt đầu quá trình gom file backup ==="

# Chỉ backup dữ liệu cá nhân và thông tin định danh/bảo mật khó tái tạo.
# Các cấu hình ứng dụng có thể cài lại hoặc tạo lại sẽ không được đưa vào archive.
ITEMS_TO_BACKUP=(
    # Tài liệu cá nhân
    "Code"
    ".themes"
    ".icons"
    "Fonts"
    "Pictures"
    "Videos"
    "Music"
    # SSH và GPG: khóa, trust database, known_hosts và cấu hình liên quan
    ".ssh"
    ".gnupg"

    # Kho khóa và credential không thể khôi phục bằng cách cài lại ứng dụng
    ".local/share/keyrings"
    ".password-store"
    ".pki"
    ".config/gh/hosts.yml"
    ".git-credentials"
    ".netrc"
    ".aws/credentials"
    ".config/age"
    ".config/sops/age/keys.txt"
    ".config/keepassxc"
    ".config/rclone/rclone.conf"
)

# Mảng lưu các đường dẫn thực tế tồn tại trên máy
EXISTING_ITEMS=()

for item in "${ITEMS_TO_BACKUP[@]}"; do
    if [ -e "$HOME/$item" ]; then
        EXISTING_ITEMS+=("$item")
        echo "[Tìm thấy] $item"
    else
        echo "[Bỏ qua] Không tìm thấy $item"
    fi
done

echo "----------------------------------------"
echo "Đang tiến hành nén dữ liệu vào: $DEST_PATH"
echo "Quá trình này có thể mất vài phút tùy thuộc vào dung lượng..."

# Chuyển về thư mục $HOME để tar nhận đường dẫn tương đối chính xác
cd "$HOME"

# Thực hiện nén (dùng cờ -p để giữ nguyên quyền, loại bỏ thông báo lỗi nhỏ bằng 2>/dev/null)
tar -czf "$DEST_PATH" "${EXISTING_ITEMS[@]}" 2>/dev/null

echo "----------------------------------------"
echo "✅ Backup hoàn tất thành công!"
echo "📁 File lưu tại: $DEST_PATH"
echo "Dung lượng file backup: $(du -sh "$DEST_PATH" | awk '{print $1}')"
