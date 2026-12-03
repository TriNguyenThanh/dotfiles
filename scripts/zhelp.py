#!/usr/bin/env python3

import os
import shutil
import sys
import textwrap


def print_zsh_shortcuts():
    use_color = sys.stdout.isatty() and "NO_COLOR" not in os.environ
    cyan = "\033[96m" if use_color else ""
    green = "\033[92m" if use_color else ""
    yellow = "\033[93m" if use_color else ""
    reset = "\033[0m" if use_color else ""
    bold = "\033[1m" if use_color else ""

    shortcuts = {
        "MOVING AROUND THE LINE": [
            ("Move to beginning of line", "Ctrl + A"),
            ("Move to end of line", "Ctrl + E"),
            ("Move backward / forward one character", "Ctrl + B / Ctrl + F"),
            ("Move backward / forward one word", "Alt + B / Alt + F"),
            ("Previous / Next history entry", "Up / Down or Ctrl + P / N"),
            ("Clear the terminal screen", "Ctrl + L"),
        ],
        "EDITING THE COMMAND": [
            ("Delete at cursor; list choices at line end / send EOF on empty input", "Ctrl + D"),
            ("Delete from cursor to end of line", "Ctrl + K"),
            ("Delete the entire current line", "Ctrl + U"),
            ("Delete the previous / next word", "Ctrl + W / Alt + D"),
            ("Paste the last deleted text", "Ctrl + Y"),
            ("Transpose characters", "Ctrl + T"),
            ("Edit the current command in $EDITOR", "Ctrl + X, Ctrl + E"),
        ],
        "HISTORY SEARCH": [
            ("Search command history backward", "Ctrl + R"),
            ("Search command history forward", "Ctrl + S"),
            ("Insert the last argument of previous command", "Alt + ."),
        ],
        "COMPLETION & PROCESS CONTROL": [
            ("Complete a command, path, or option", "Tab"),
            ("Cancel the current search or input", "Ctrl + G"),
            ("Interrupt the foreground process", "Ctrl + C"),
            ("Suspend the current process", "Ctrl + Z"),
            ("Continue suspended process in background", "bg"),
            ("Continue suspended process in foreground", "fg"),
            ("List active jobs", "jobs"),
        ],
    }

    print(f"\n{bold}{cyan}=== ZSH LINE-EDITING SHORTCUTS ==={reset}\n")
    print("Defaults for zsh's Emacs keymap. Your ~/.zshrc or `bindkey -v` may change them.")
    print("Alt may need to be typed as Esc followed by the key. Ctrl+S can be intercepted by terminal flow control.\n")

    width = shutil.get_terminal_size(fallback=(80, 24)).columns
    description_width = max(28, min(52, width - 20))

    for category, items in shortcuts.items():
        print(f"{bold}{yellow}{category}{reset}")
        for action, keys in items:
            wrapped = textwrap.wrap(action, width=description_width) or [""]
            print(f"  {wrapped[0]:<{description_width}} {green}{keys}{reset}")
            for continuation in wrapped[1:]:
                print(f"  {continuation}")
        print()


if __name__ == "__main__":
    print_zsh_shortcuts()
