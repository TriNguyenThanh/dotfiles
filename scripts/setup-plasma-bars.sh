#!/usr/bin/env bash
# Setup 1-shot cho KDE Plasma 6: cài Dynamic Island + Panel Colorizer
# và tự động dựng lại Top Bar + Bottom Dock theo cấu hình ngoại vi.
set -euo pipefail

readonly DYNAMIC_ISLAND_ID="com.arvin.dynamicisland"
readonly COLORIZER_ID="luisbocanegra.panel.colorizer"
readonly COLORIZER_REPO="https://github.com/luisbocanegra/plasma-panel-colorizer.git"

SKIP_INSTALL=0
UPDATE_PLUGINS=0
UPDATE_ASSETS=0
OPTIMIZE_THEME=0
DRY_RUN=0
ISLAND_DIR_OVERRIDE=""

usage() {
    cat <<'EOF'
Cách dùng: setup-plasma-bars.sh [tùy chọn]

  --dry-run             Chỉ kiểm tra và in kết quả dự kiến, không thay đổi hệ thống/asset.
  --skip-install        Bỏ qua bước cài đặt Dynamic Island & Panel Colorizer.
  --update-plugins      Cập nhật lại Dynamic Island (source local) và Panel Colorizer (GitHub).
  --update-assets       Xuất cấu hình Top Bar & Dock hiện tại vào bars-config.json và presets.
  --export              Alias của --update-assets.
  --island-dir <path>   Đường dẫn thư mục source Dynamic Island (mặc định: ./plasma-dynamic-island).
  --optimize-theme      Chạy thêm di-theme-optimize.py --apply cho Plasma/KWin blur.
  -h, --help            Xem hướng dẫn này.

File cấu hình bên ngoài:
  - scripts/plasma-bars/bars-config.json
  - scripts/plasma-bars/presets/Topbar/settings.json
  - scripts/plasma-bars/presets/Dock/settings.json
EOF
}

die() {
    printf '[✗] %s\n' "$*" >&2
    exit 1
}

log() {
    printf '%s\n' "$*"
}

while (($# > 0)); do
    case "$1" in
        --dry-run) DRY_RUN=1 ;;
        --skip-install) SKIP_INSTALL=1 ;;
        --update-plugins) UPDATE_PLUGINS=1 ;;
        --update-assets|--export) UPDATE_ASSETS=1 ;;
        --island-dir)
            (($# >= 2)) || die "--island-dir cần đường dẫn thư mục."
            ISLAND_DIR_OVERRIDE="$2"
            shift
            ;;
        --optimize-theme) OPTIMIZE_THEME=1 ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
    shift
done

(( EUID != 0 )) || die "Hãy chạy bằng tài khoản desktop bình thường, không dùng sudo."

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
ISLAND_DIR="${ISLAND_DIR_OVERRIDE:-$DOTFILES_DIR/plasma-dynamic-island}"
BARS_DIR="$SCRIPT_DIR/plasma-bars"

for qt_bin in /usr/lib/qt6/bin /usr/lib64/qt6/bin; do
    if [[ -d "$qt_bin" ]]; then
        export PATH="$qt_bin:$PATH"
    fi
done

if ! command -v qdbus6 >/dev/null 2>&1; then
    if command -v qdbus-qt6 >/dev/null 2>&1; then
        export PATH="$SCRIPT_DIR/compat:$PATH"
    else
        die "Thiếu qdbus6 / qdbus-qt6 (Fedora: sudo dnf install qt6-qttools)."
    fi
fi

for cmd in python3 kpackagetool6 plasmashell; do
    command -v "$cmd" >/dev/null 2>&1 || die "Thiếu lệnh bắt buộc: $cmd"
done

[[ -f "$BARS_DIR/bars-config.json" ]] || die "Không tìm thấy $BARS_DIR/bars-config.json"

has_applet() {
    kpackagetool6 -t Plasma/Applet -l 2>/dev/null | grep -qx "$1"
}

wait_for_plasmashell() {
    local old_pid="${1:-}"
    local tries=40
    if [[ -n "$old_pid" ]]; then
        local pid_tries=20
        while ((pid_tries > 0)); do
            local cur_pid
            cur_pid="$(pgrep -x plasmashell | head -n1 || true)"
            if [[ -n "$cur_pid" && "$cur_pid" != "$old_pid" ]]; then
                break
            fi
            sleep 0.25
            ((pid_tries--))
        done
    fi
    while ((tries > 0)); do
        if qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "print('ok')" >/dev/null 2>&1; then
            return 0
        fi
        sleep 0.5
        ((tries--))
    done
    die "plasmashell không phản hồi qua D-Bus sau khi khởi động lại."
}

install_dynamic_island() {
    [[ -d "$ISLAND_DIR" ]] || die "Không tìm thấy source Dynamic Island tại: $ISLAND_DIR"
    [[ -f "$ISLAND_DIR/Makefile" ]] || die "Không tìm thấy Makefile trong $ISLAND_DIR"
    command -v make >/dev/null 2>&1 || die "Thiếu lệnh make để chạy $ISLAND_DIR/Makefile"
    log "[2/3] Cài đặt/cập nhật Dynamic Island ($DYNAMIC_ISLAND_ID) từ source: $ISLAND_DIR"
    make -C "$ISLAND_DIR" install
    log "[✓] Đã cài Dynamic Island từ source local."
}

install_panel_colorizer() {
    command -v git >/dev/null 2>&1 || die "Cần git để tải Panel Colorizer từ GitHub."
    log "[1/3] Cài đặt/cập nhật Panel Colorizer ($COLORIZER_ID)..."
    local tmp_dir
    tmp_dir="$(mktemp -d)"

    if ! git clone --depth 1 "$COLORIZER_REPO" "$tmp_dir/plasma-panel-colorizer"; then
        rm -rf "$tmp_dir"
        die "Không thể clone $COLORIZER_REPO."
    fi

    local pkg_dir="$tmp_dir/plasma-panel-colorizer/package"
    if [[ ! -f "$pkg_dir/metadata.json" ]]; then
        pkg_dir="$tmp_dir/plasma-panel-colorizer"
    fi
    if [[ ! -f "$pkg_dir/metadata.json" ]]; then
        rm -rf "$tmp_dir"
        die "Không tìm thấy metadata.json trong repo Panel Colorizer."
    fi

    if has_applet "$COLORIZER_ID"; then
        kpackagetool6 -t Plasma/Applet -u "$pkg_dir"
    else
        kpackagetool6 -t Plasma/Applet -i "$pkg_dir"
    fi
    rm -rf "$tmp_dir"

    if ! python3 -c "import dbus; from gi.repository import GLib" >/dev/null 2>&1; then
        log "[!] Cảnh báo: thiếu python3-dbus hoặc python3-gobject (D-Bus service của Panel Colorizer). Fedora: sudo dnf install -y python3-dbus python3-gobject"
    fi
    log "[✓] Đã cài Panel Colorizer."
}

if ((UPDATE_ASSETS == 1)); then
    wait_for_plasmashell
    if ((DRY_RUN == 1)); then
        log "[dry-run] Kiểm tra xuất cấu hình Top Bar và Dock hiện tại:"
        exec python3 "$BARS_DIR/apply_bars.py" --config "$BARS_DIR/bars-config.json" --export --dry-run
    fi
    log "[*] Đang cập nhật cấu hình Top Bar và Dock hiện tại vào asset..."
    exec python3 "$BARS_DIR/apply_bars.py" --config "$BARS_DIR/bars-config.json" --export
fi

if ((DRY_RUN == 1)); then
    log "[dry-run] Bỏ qua cài đặt plasmoid, kiểm tra Plasma JS từ bars-config.json:"
    exec python3 "$BARS_DIR/apply_bars.py" --config "$BARS_DIR/bars-config.json" --dry-run
fi

OLD_PLASMA_PID="$(pgrep -x plasmashell | head -n1 || true)"
ISLAND_REPLACED_PLASMA=0

if ((SKIP_INSTALL == 0)); then
    if ((UPDATE_PLUGINS == 1)) || ! has_applet "$COLORIZER_ID"; then
        install_panel_colorizer
    else
        log "[1/3] Panel Colorizer ($COLORIZER_ID) đã được cài sẵn (dùng --update-plugins để cập nhật)."
    fi

    # Run Dynamic Island last so Makefile's `plasmashell --replace` picks up both plasmoids.
    install_dynamic_island
    ISLAND_REPLACED_PLASMA=1
fi

if ((ISLAND_REPLACED_PLASMA == 1)); then
    wait_for_plasmashell "$OLD_PLASMA_PID"
else
    wait_for_plasmashell
fi

log "[3/3] Áp dụng cấu hình Top Bar và Bottom Dock..."
python3 "$BARS_DIR/apply_bars.py" --config "$BARS_DIR/bars-config.json"

if ((OPTIMIZE_THEME == 1)); then
    log "[*] Tối ưu Plasma/KWin blur..."
    python3 "$ISLAND_DIR/scripts/di-theme-optimize.py" --apply
fi

log "[✓] Hoàn tất setup Top Bar, Bottom Dock, Dynamic Island và Panel Colorizer."
