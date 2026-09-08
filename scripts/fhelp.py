#!/usr/bin/env python3


def print_fish_shortcuts():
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
            ("Accept the current command", "Enter or Ctrl + J"),
        ],
        "HISTORY": [
            ("Previous / Next command", "Up / Down or Ctrl + P / N"),
            ("Search command history backward", "Ctrl + R"),
            ("Search command history forward", "Ctrl + S"),
            ("Insert the last argument of previous command", "Alt + ."),
            ("Cancel search or current input", "Ctrl + G"),
        ],
        "COMPLETION & SELECTION": [
            ("Complete command, path, or option", "Tab"),
            ("Choose a completion", "Tab, Up / Down, Enter"),
            ("Cancel completion pager", "Esc"),
            ("Accept autosuggestion", "Right arrow or Ctrl + F"),
            ("Show command history pager", "Up / Down"),
        ],
        "PROCESS CONTROL & MODES": [
            ("Cancel the current process", "Ctrl + C"),
            ("Exit Fish when the line is empty", "Ctrl + D"),
            ("Suspend the current process", "Ctrl + Z"),
            ("Continue suspended process in background", "bg"),
            ("Continue suspended process in foreground", "fg"),
            ("List active jobs", "jobs"),
            ("In Vi mode, switch to command mode", "Escape"),
        ],
    }

    print(f"\n{bold}{cyan}=== FISH COMMAND LINE SHORTCUTS ==={reset}\n")
    print("Default Emacs keymap. Your Fish config may customize some shortcuts.\n")

    for category, items in shortcuts.items():
        print(f"{bold}{yellow}{category}{reset}")
        for action, keys in items:
            print(f"  {action:<48} {green}{keys}{reset}")
        print()


if __name__ == "__main__":
    print_fish_shortcuts()
