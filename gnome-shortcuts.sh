#!/usr/bin/env bash

set -euo pipefail

# ============================================================
# XFCE GNOME-like Keyboard Shortcuts
# Fedora / XFCE
# ============================================================

CONFIG_DIR="${HOME}/.config/xfce4"
BACKUP_DIR="${HOME}/xfce-shortcuts-backup-$(date +%Y%m%d-%H%M%S)"

# ------------------------------------------------------------
# Colors
# ------------------------------------------------------------

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RESET='\033[0m'

info() {
    echo -e "${BLUE}[INFO]${RESET} $*"
}

success() {
    echo -e "${GREEN}[ OK ]${RESET} $*"
}

warn() {
    echo -e "${YELLOW}[WARN]${RESET} $*"
}

error() {
    echo -e "${RED}[ERROR]${RESET} $*" >&2
}

# ------------------------------------------------------------
# Check XFCE
# ------------------------------------------------------------

if [[ "${XDG_CURRENT_DESKTOP:-}" != *"XFCE"* ]] &&
   [[ "${DESKTOP_SESSION:-}" != *"xfce"* ]]; then

    warn "Không phát hiện XFCE từ environment variables."
    warn "Script vẫn sẽ tiếp tục nếu xfconf-query tồn tại."
fi

# ------------------------------------------------------------
# Check dependencies
# ------------------------------------------------------------

REQUIRED_COMMANDS=(
    xfconf-query
    xfce4-popup-applicationsmenu
    xflock4
    thunar
    exo-open
)

for cmd in "${REQUIRED_COMMANDS[@]}"; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        error "Không tìm thấy command: $cmd"
        echo
        echo "Hãy cài XFCE đầy đủ trước khi chạy script."
        exit 1
    fi
done

# ------------------------------------------------------------
# Create backup
# ------------------------------------------------------------

mkdir -p "$BACKUP_DIR"

info "Đang backup XFCE configuration..."

xfconf-query -c xfce4-keyboard-shortcuts -lv \
    > "${BACKUP_DIR}/xfce4-keyboard-shortcuts.txt" 2>/dev/null || true

xfconf-query -c xfce4-keyboard-shortcuts -lv \
    > "${BACKUP_DIR}/xfce4-keyboard-shortcuts-full.txt" 2>/dev/null || true

xfconf-query -c xfce4-keyboard-shortcuts \
    -p /commands/custom -lv \
    > "${BACKUP_DIR}/application-shortcuts.txt" 2>/dev/null || true

xfconf-query -c xfce4-keyboard-shortcuts \
    -p /xfwm4/custom -lv \
    > "${BACKUP_DIR}/window-manager-shortcuts.txt" 2>/dev/null || true

success "Backup: ${BACKUP_DIR}"

# ------------------------------------------------------------
# Helpers
# ------------------------------------------------------------

set_command_shortcut() {
    local shortcut="$1"
    local command="$2"

    xfconf-query \
        -c xfce4-keyboard-shortcuts \
        -p "/commands/custom/${shortcut}" \
        -n \
        -t string \
        -s "$command"

    success "${shortcut} -> ${command}"
}

set_wm_shortcut() {
    local shortcut="$1"
    local action="$2"

    xfconf-query \
        -c xfce4-keyboard-shortcuts \
        -p "/xfwm4/custom/${shortcut}" \
        -n \
        -t string \
        -s "$action"

    success "${shortcut} -> ${action}"
}

# ------------------------------------------------------------
# Enable custom XFWM shortcuts
# ------------------------------------------------------------

xfconf-query \
    -c xfce4-keyboard-shortcuts \
    -p /xfwm4/custom/override \
    -n \
    -t bool \
    -s true

# ------------------------------------------------------------
# Application shortcuts
# ------------------------------------------------------------

echo
echo "============================================"
echo " Application Shortcuts"
echo "============================================"

# Super -> Application Menu
#
# NOTE:
# Super_L / Super_R are used intentionally here.
# This makes pressing the Super key alone open the menu.
#
# If Super+Arrow stops working on your XFCE version,
# remove these two bindings because some XFCE versions
# treat the standalone Super key as a global grab.
# ------------------------------------------------------------

set_command_shortcut "Super_L" "xfce4-appfinder"
set_command_shortcut "Super_R" "xfce4-appfinder"

# Terminal
set_command_shortcut "<Super>t" \
    "exo-open --launch TerminalEmulator"

# File manager
set_command_shortcut "<Super>e" \
    "thunar"

# Lock screen
set_command_shortcut "<Super>l" \
    "xflock4"

# Show desktop
set_command_shortcut "<Super>d" \
    "xfdesktop --show-desktop"

# Application finder
set_command_shortcut "<Super>r" \
    "xfce4-appfinder --collapsed"

# Display settings
set_command_shortcut "<Super>p" \
    "xfce4-display-settings --minimal"

# ------------------------------------------------------------
# Window management
# ------------------------------------------------------------

echo
echo "============================================"
echo " Window Management"
echo "============================================"

# Super + Left
set_wm_shortcut "<Super>Left" \
    "tile_left_key"

# Super + Right
set_wm_shortcut "<Super>Right" \
    "tile_right_key"

# Super + Up
set_wm_shortcut "<Super>Up" \
    "maximize_window_key"

# Super + Down
set_wm_shortcut "<Super>Down" \
    "hide_window_key"

# Super + Q
set_wm_shortcut "<Super>q" \
    "close_window_key"

# Super + M
set_wm_shortcut "<Super>m" \
    "hide_window_key"

# Super + F
set_wm_shortcut "<Super>f" \
    "maximize_window_key"

# ------------------------------------------------------------
# Window switching
# ------------------------------------------------------------

echo
echo "============================================"
echo " Window Switching"
echo "============================================"

# Keep standard GNOME-like Alt+Tab
set_wm_shortcut "<Alt>Tab" \
    "cycle_windows_key"

set_wm_shortcut "<Alt><Shift>Tab" \
    "cycle_reverse_windows_key"

# Super + Tab
set_wm_shortcut "<Super>Tab" \
    "switch_window_key"

# ------------------------------------------------------------
# Workspace navigation
# ------------------------------------------------------------

echo
echo "============================================"
echo " Workspaces"
echo "============================================"

# Super + 1..9
for i in {1..9}; do
    set_wm_shortcut "<Super>${i}" \
        "workspace_${i}_key"
done

# Super + PageUp/PageDown
set_wm_shortcut "<Super>Page_Up" \
    "prev_workspace_key"

set_wm_shortcut "<Super>Page_Down" \
    "next_workspace_key"

# ------------------------------------------------------------
# Move window between workspaces
# ------------------------------------------------------------

echo
echo "============================================"
echo " Move Windows Between Workspaces"
echo "============================================"

for i in {1..9}; do
    set_wm_shortcut "<Super><Shift>${i}" \
        "move_window_workspace_${i}_key"
done

# ------------------------------------------------------------
# Move current window to previous/next workspace
# ------------------------------------------------------------

set_wm_shortcut "<Super><Shift>Page_Up" \
    "move_window_prev_workspace_key"

set_wm_shortcut "<Super><Shift>Page_Down" \
    "move_window_next_workspace_key"

# ------------------------------------------------------------
# Move window to another workspace using arrows
# ------------------------------------------------------------

set_wm_shortcut "<Super><Shift>Left" \
    "move_window_left_key"

set_wm_shortcut "<Super><Shift>Right" \
    "move_window_right_key"

# ------------------------------------------------------------
# Refresh XFCE components
# ------------------------------------------------------------

echo
echo "============================================"
echo " Reloading XFCE"
echo "============================================"

# Reload settings daemon if available.
if command -v xfsettingsd >/dev/null 2>&1; then
    xfsettingsd --replace >/dev/null 2>&1 &
fi

# Restart xfwm4 so window-manager shortcuts are immediately active.
if command -v xfwm4 >/dev/null 2>&1; then
    xfwm4 --replace >/dev/null 2>&1 &
fi

sleep 1

# ------------------------------------------------------------
# Summary
# ------------------------------------------------------------

echo
echo "============================================"
echo " Setup Complete"
echo "============================================"

success "GNOME-like XFCE shortcuts đã được thiết lập."

echo
echo "Các shortcut chính:"
echo
echo "  Super                 Application Menu"
echo "  Super + T             Terminal"
echo "  Super + E             File Manager"
echo "  Super + L             Lock screen"
echo "  Super + D             Show desktop"
echo "  Super + R             Application Finder"
echo
echo "  Super + Left          Snap left"
echo "  Super + Right         Snap right"
echo "  Super + Up            Maximize"
echo "  Super + Down          Minimize"
echo "  Super + Q             Close"
echo "  Super + M             Minimize"
echo "  Super + F             Maximize"
echo
echo "  Alt + Tab             Switch windows"
echo "  Super + Tab           Switch windows"
echo
echo "  Super + 1..9          Switch workspace"
echo "  Super + PageUp        Previous workspace"
echo "  Super + PageDown      Next workspace"
echo
echo "  Super + Shift + 1..9  Move window to workspace"
echo "  Super + Shift + ←/→   Move window"
echo
echo "Backup:"
echo "  ${BACKUP_DIR}"
echo
warn "Nếu Super + Arrow không hoạt động, hãy xem phần lưu ý bên dưới."
echo