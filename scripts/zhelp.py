#!/usr/bin/env python3


def print_zsh_shortcuts():
    cyan = "\033[96m"
    green = "\033[92m"
    yellow = "\033[93m"
    reset = "\033[0m"
    bold = "\033[1m"

    shortcuts = {
        "COMMAND LINE NAVIGATION": [
            ("Move to beginning of line", "Ctrl + A"),
            ("Move to end of line", "Ctrl + E"),
            ("Move backward / forward one character", "Ctrl + B / Ctrl + F"),
            ("Move backward / forward one word", "Alt + B / Alt + F"),
            ("Clear the terminal screen", "Ctrl + L"),
        ],
        "EDITING COMMANDS": [
            ("Delete character under cursor", "Ctrl + D"),
            ("Delete from cursor to end of line", "Ctrl + K"),
            ("Delete from cursor to beginning of line", "Ctrl + U"),
            ("Delete previous word", "Ctrl + W"),
            ("Delete next word", "Alt + D"),
            ("Restore the last deleted text", "Ctrl + Y"),
            ("Transpose characters", "Ctrl + T"),
            ("Open current command in editor", "Ctrl + X, Ctrl + E"),
        ],
        "HISTORY": [
            ("Previous / Next command", "Up / Down or Ctrl + P / N"),
            ("Search command history backward", "Ctrl + R"),
            ("Search command history forward", "Ctrl + S"),
            ("Insert the last argument of previous command", "Alt + ."),
            ("Cancel search or current input", "Ctrl + G"),
        ],
        "COMPLETION & JOB CONTROL": [
            ("Complete command, path, or option", "Tab"),
            ("Show completion candidates", "Tab twice"),
            ("Suspend the current process", "Ctrl + Z"),
            ("Continue suspended process in background", "bg"),
            ("Continue suspended process in foreground", "fg"),
            ("List active jobs", "jobs"),
            ("Cancel the current process", "Ctrl + C"),
        ],
    }

    print(f"\n{bold}{cyan}=== ZSH COMMAND LINE SHORTCUTS ==={reset}\n")
    print("Default Emacs keymap. Your ~/.zshrc may customize some shortcuts.\n")

    for category, items in shortcuts.items():
        print(f"{bold}{yellow}{category}{reset}")
        for action, keys in items:
            print(f"  {action:<48} {green}{keys}{reset}")
        print()


if __name__ == "__main__":
    print_zsh_shortcuts()
