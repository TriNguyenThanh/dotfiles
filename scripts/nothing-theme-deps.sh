#!/usr/bin/env bash
# Cài dependency Nothing KDE trên Fedora; không đổi display manager.
set -euo pipefail

case "${1:-}" in
    -h|--help)
        printf 'Cách dùng: nothing-theme-deps.sh\nCài các gói Fedora cần cho theme, Glassy Settings, sound và Plymouth.\n'
        exit 0 ;;
    '') ;;
    *) printf 'Không nhận tùy chọn: %s\n' "$1" >&2; exit 2 ;;
esac

source /etc/os-release
if [[ "${ID:-}" != fedora ]]; then
    printf 'Bộ cài dependency hiện chỉ hỗ trợ Fedora.\n' >&2
    exit 1
fi
command -v dnf >/dev/null 2>&1 || { printf 'Không tìm thấy dnf.\n' >&2; exit 1; }

packages=(
    git python3 qt6-qttools kf6-kpackage kf6-kconfig
    kvantum aurorae
    plasma-workspace plasma-nm plasma-pa kf6-bluez-qt powerdevil libksysguard
    polkit python3-pillow plymouth plymouth-scripts plymouth-plugin-two-step
    cmake gcc-c++ qt6-qtbase-devel qt6-qttools-devel qt6-qtdeclarative-devel
    kf6-kconfig-devel kf6-kconfigwidgets-devel kf6-ki18n-devel
)
missing=()
for package in "${packages[@]}"; do
    if ! rpm -q "$package" >/dev/null 2>&1; then
        missing+=("$package")
    fi
done
if ((${#missing[@]} == 0)); then
    printf 'Các dependency Nothing KDE đã được cài.\n'
    exit 0
fi
printf 'Cài dependency Fedora: %s\n' "${missing[*]}"
if ((EUID == 0)); then
    dnf install --assumeyes "${missing[@]}"
else
    command -v sudo >/dev/null 2>&1 || { printf 'Cần sudo để cài gói.\n' >&2; exit 1; }
    sudo dnf install --assumeyes "${missing[@]}"
fi
