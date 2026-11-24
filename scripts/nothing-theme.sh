#!/usr/bin/env bash
# Wrapper cho https://github.com/Contraill/Nothing-Kde-Theme
set -euo pipefail

readonly REPO_URL='https://github.com/Contraill/Nothing-Kde-Theme.git'
readonly REPO_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/nothing-kde-source"

usage() {
    cat <<'EOF'
Cách dùng: nothing-theme.sh [setup|install|update|uninstall] [tùy chọn]

  setup [dark|light]      Cài theme, panel/dock, sound, login wallpaper và boot splash.
                          Mặc định dùng dark. Hai bước hệ thống dùng pkexec.
  install                 Tải repo nếu chưa có và chạy bộ cài (mặc định).
  install --apply-layout  Cài theme và áp dụng panel/dock; upstream sao lưu layout.
  install --widgets-only  Chỉ cài widget.
  update                  Cập nhật repo bằng fast-forward rồi chạy bộ cài.
  uninstall               Gọi bộ gỡ chính thức từ bản repo đã tải.
  --help                  Xem hướng dẫn này.

Các tùy chọn sau install/update được chuyển nguyên vẹn cho install.sh.
Ví dụ: nothing-theme.sh install --appearance install
       nothing-theme.sh install --help  # hướng dẫn đầy đủ của upstream

Chạy bằng tài khoản desktop, không dùng sudo. Cần git, Python 3 và KDE Plasma 6.
Upstream hỗ trợ Plasma 6.7/6.8, Qt >= 6.10; Wayland được kiểm thử.
Trên Fedora, script tự cài dependency còn thiếu qua sudo dnf trước khi cài theme.
Không cài dependency khi uninstall hoặc xem hướng dẫn upstream.
Sau khi cài, chọn Nothing KDE / Nothing KDE Light trong System Settings.
setup cần thêm pkexec, Plymouth (plymouth-set-default-theme) và Python Pillow.
Login wallpaper dành cho Plasma Login Manager; upstream không hỗ trợ SDDM.
EOF
}

die() { printf 'Lỗi: %s\n' "$*" >&2; exit 1; }

action="${1:-install}"
case "$action" in
    -h|--help) usage; exit 0 ;;
    setup|install|update|uninstall) (($# == 0)) || shift ;;
    *) usage >&2; exit 2 ;;
esac
login_variant=dark
if [[ "$action" == setup ]]; then
    login_variant="${1:-dark}"
    [[ "$login_variant" == dark || "$login_variant" == light ]] ||
        die 'Cách dùng: nothing-theme.sh setup [dark|light]'
    (($# <= 1)) || die 'setup chỉ nhận dark hoặc light.'
fi
if [[ "$action" == uninstall && $# -ne 0 ]]; then
    die 'uninstall không nhận tùy chọn.'
fi
(( EUID != 0 )) || die 'Hãy chạy bằng tài khoản desktop, không dùng sudo.'
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
if [[ "$action" != uninstall && "${1:-}" != --help && "${1:-}" != -h ]]; then
    bash "$script_dir/nothing-theme-deps.sh"
fi
command -v git >/dev/null 2>&1 || die 'Chưa có git. Hãy cài git trước.'

# Fedora keeps unversioned Qt 6 tools (including qmlformat) outside PATH.
for qt_bin in /usr/lib/qt6/bin /usr/lib64/qt6/bin; do
    if [[ -d "$qt_bin" ]]; then
        export PATH="$qt_bin:$PATH"
    fi
done

# Upstream requires qdbus6; Fedora ships the same tool as qdbus-qt6.
if ! command -v qdbus6 >/dev/null 2>&1; then
    if command -v qdbus-qt6 >/dev/null 2>&1; then
        export PATH="$script_dir/compat:$PATH"
        printf 'Dùng qdbus-qt6 của Fedora qua wrapper qdbus6.\n'
    else
        die 'Thiếu qdbus6 / qdbus-qt6. Fedora: sudo dnf install qt6-qttools'
    fi
fi

if [[ ! -e "$REPO_DIR" ]]; then
    [[ "$action" != uninstall ]] || die "Không tìm thấy bản repo tại $REPO_DIR"
    mkdir -p -- "$(dirname -- "$REPO_DIR")"
    git clone --depth 1 -- "$REPO_URL" "$REPO_DIR"
fi
[[ -d "$REPO_DIR/.git" ]] || die "$REPO_DIR không phải bản clone hợp lệ."
[[ "$(git -C "$REPO_DIR" remote get-url origin)" == "$REPO_URL" ]] ||
    die 'Remote origin khác repo Nothing-Kde-Theme mong đợi.'

if [[ "$action" == update ]]; then
    [[ -z "$(git -C "$REPO_DIR" status --porcelain)" ]] ||
        die 'Bản repo có thay đổi cục bộ. Hãy xử lý trước khi update.'
    git -C "$REPO_DIR" pull --ff-only
fi

command -v python3 >/dev/null 2>&1 || die 'Chưa có Python 3.'
if [[ "$action" == setup ]]; then
    [[ -x /usr/bin/plasmalogin ]] || die \
        'setup cần Plasma Login Manager; upstream không hỗ trợ SDDM. Dùng install và các tùy chọn --sounds / --boot-splash để cài riêng.'
    for dependency in pkexec plymouth-set-default-theme kreadconfig6 kwriteconfig6; do
        command -v "$dependency" >/dev/null 2>&1 || die "Chưa có $dependency (cần cho setup)."
    done
    /usr/bin/python3 -c 'from PIL import Image, ImageDraw' >/dev/null 2>&1 ||
        die 'Python hệ thống thiếu Pillow (Fedora: sudo dnf install python3-pillow).'
fi
printf 'Repo theme: %s\n' "$REPO_DIR"
cd -- "$REPO_DIR"
if [[ "$action" == uninstall ]]; then
    exec bash ./uninstall.sh
fi
if [[ "$action" == setup ]]; then
    printf 'Cài theme và áp dụng panel/dock...\n'
    bash ./install.sh --apply-layout
    printf 'Cài và chọn âm thanh Nothing KDE...\n'
    bash ./install.sh --sounds install
    bash ./install.sh --sounds use nothing
    printf 'Cài hình nền đăng nhập (%s); pkexec có thể yêu cầu mật khẩu...\n' "$login_variant"
    bash ./install.sh --login-wallpaper "$login_variant"
    printf 'Cài boot splash và rebuild initramfs; vui lòng chờ hoàn tất...\n'
    bash ./install.sh --boot-splash install
    printf 'Setup hoàn tất. Chọn Nothing KDE / Nothing KDE Light trong System Settings.\n'
    exit 0
fi
exec bash ./install.sh "$@"
