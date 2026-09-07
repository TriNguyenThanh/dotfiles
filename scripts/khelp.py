#!/usr/bin/env python3

def print_kitty_shortcuts():
    # ANSI color codes for formatting
    CYAN = '\033[96m'
    GREEN = '\033[92m'
    YELLOW = '\033[93m'
    RESET = '\033[0m'
    BOLD = '\033[1m'

    shortcuts = {
        "WINDOW MANAGEMENT": [
            ("New window", "Ctrl + Shift + Enter"),
            ("Close current window", "Ctrl + Shift + W"),
            ("Next / Previous window", "Ctrl + Shift + ] or ["),
            ("Change layout", "Ctrl + Shift + L"),
        ],
        "TAB MANAGEMENT": [
            ("New tab", "Ctrl + Shift + T"),
            ("Close current tab", "Ctrl + Shift + Q"),
            ("Next / Previous tab", "Ctrl + Shift + ⬅ / ➔"),
            ("Rename tab", "Ctrl + Shift + Alt + T"),
        ],
        "UTILITIES & CLIPBOARD": [
            ("Copy", "Ctrl + Shift + C"),
            ("Paste", "Ctrl + Shift + V"),
            ("Increase / Decrease / Reset font size", "Ctrl + Shift + = / - / Backspace"),
            ("Open scrollback in pager", "Ctrl + Shift + H"),
            ("Reload config", "Ctrl + Shift + F5"),
            ("Open config file", "Ctrl + Shift + F2"),
        ]
    }

    print(f"\n{BOLD}{CYAN}=== KITTY TERMINAL SHORTCUTS ==={RESET}\n")

    for category, items in shortcuts.items():
        print(f"{BOLD}{YELLOW}{category}{RESET}")
        for action, keys in items:
            print(f"  {action:<40} {GREEN}{keys}{RESET}")
        print()

if __name__ == "__main__":
    print_kitty_shortcuts()
