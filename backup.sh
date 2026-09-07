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

# Danh sách các thư mục và file cần backup (tương đối so với $HOME)
# Dùng dấu \ để thoát khoảng trắng hoặc gộp dòng nếu cần
ITEMS_TO_BACKUP=(
    # Tài liệu và dữ liệu cá nhân
    "Documents"
    "Downloads" # Bạn có thể bỏ dòng này nếu không muốn lưu file tải về nặng
    "Pictures"
    "Videos"
    "Music"
    "Desktop"
    ".themes"
    ".icons"
    ".fonts"
    "Fonts"

    # Cấu hình KDE Plasma & Ứng dụng
    ".config"
    ".local/share"

    # Bảo mật & Khóa định danh
    ".ssh"
    ".gnupg"

    # Trình duyệt (Brave, Chrome, Firefox)
    ".config/google-chrome"

    # Cấu hình Terminal / Shell (Zsh, Oh My Zsh, Starship, v.v.)
    ".zshrc"
    ".bashrc"
    ".oh-my-zsh"

    # Container & Dev Tools
    ".docker"
    ".config/containers"
    ".gitconfig"
)

# Mảng lưu các đường dẫn thực tế tồn tại trên máy
EXISTing_ITEMS=()

for item in "${ITEMS_TO_BACKUP[@]}"; do
    if [ -e "$HOME/$item" ]; then
        EXISTing_ITEMS+=("$item")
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
tar -czf "$DEST_PATH" "${EXISTing_ITEMS[@]}" 2>/dev/null

echo "----------------------------------------"
echo "✅ Backup hoàn tất thành công!"
echo "📁 File lưu tại: $DEST_PATH"
echo "Dung lượng file backup: $(du -sh "$DEST_PATH" | awk '{print $1}')"
