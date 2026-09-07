#!/bin/bash

# Dừng script nếu có lỗi xảy ra
set -e

# Tìm file backup có đuôi .tar.gz gần nhất trong thư mục hiện tại
BACKUP_FILE=$(ls -t fedora_kde_backup_*.tar.gz 2>/dev/null | head -n 1)

if [ -z "$BACKUP_FILE" ]; then
    echo "❌ Không tìm thấy file backup (fedora_kde_backup_*.tar.gz) trong thư mục hiện tại!"
    echo "Vui lòng copy file backup vào đây rồi chạy lại script."
    exit 1
fi

echo "📦 Đã tìm thấy file backup: $BACKUP_FILE"
read -p "Bạn có muốn tiến hành khôi phục dữ liệu từ file này không? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Hủy quá trình khôi phục."
    exit 1
fi

echo "----------------------------------------"
echo "Đang tiến hành giải nén và khôi phục vào $HOME..."

# Giải nén trực tiếp vào thư mục $HOME
tar -xzf "$BACKUP_FILE" -C "$HOME"

echo "----------------------------------------"
echo "🔐 Đang thiết lập lại quyền bảo mật cho thư mục .ssh (nếu có)..."
if [ -d "$HOME/.ssh" ]; then
    chmod 700 "$HOME/.ssh"
    chmod 600 "$HOME/.ssh/id_*" 2>/dev/null || true
    chmod 644 "$HOME/.ssh/*.pub" 2>/dev/null || true
    chmod 644 "$HOME/.ssh/config" 2>/dev/null || true
    echo "✔ Đã sửa quyền .ssh thành công."
fi

echo "----------------------------------------"
echo "✅ Khôi phục dữ liệu hoàn tất!"
echo "⚠️  Khuyến nghị: Bạn nên khởi động lại (reboot) hoặc đăng xuất/đăng nhập lại phiên KDE Plasma để các cấu hình giao diện có hiệu lực."
