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
        "INSERT MODE": [
            ("Switch to command mode", "Esc"),
            ("Complete command, path, or option", "Tab"),
            ("Show completion choices", "Ctrl + D"),
            ("Delete character before cursor", "Backspace / Ctrl + H"),
            ("Delete the previous word", "Ctrl + W"),
            ("Delete back to where insert mode began", "Ctrl + U"),
            ("Accept and run the command", "Enter"),
        ],
        "COMMAND MODE — MOVE": [
            ("Move left / down / up / right", "h / j / k / l"),
            ("Move forward / backward one word", "w / b"),
            ("Move to the end of the word", "e"),
            ("Move to first character / first non-blank", "0 / ^"),
            ("Move to end of line", "$"),
            ("Move to buffer start; there, move to oldest history entry", "gg"),
            ("Fetch a history event by count (default: current line)", "G"),
            ("At buffer edge, previous / next history entry", "k / j or Ctrl + P / N"),
        ],
        "COMMAND MODE — EDIT": [
            ("Insert before / after cursor", "i / a"),
            ("Insert at line start / end", "I / A"),
            ("Open a line below / above", "o / O"),
            ("Delete character at / before cursor", "x / X"),
            ("Delete to end of line", "D"),
            ("Change to end of line", "C"),
            ("Replace character / enter replace mode", "r / R"),
            ("Undo / redo / repeat last change", "u / Ctrl + R / ."),
            ("Paste last yanked or deleted text after / before cursor", "p / P"),
        ],
        "COMMAND MODE — OPERATORS & SEARCH": [
            ("Delete / change / yank using a motion", "d / c / y + motion"),
            ("Examples: delete word; change to line end; yank line", "dw / C / yy"),
            ("Search command history backward / forward", "/ / ?"),
            ("Repeat / reverse the last history search", "n / N"),
            ("Clear the terminal screen", "Ctrl + L"),
            ("Show completion choices", "Ctrl + D or ="),
        ],
        "PROCESS CONTROL": [
            ("Interrupt the foreground process", "Ctrl + C"),
            ("Suspend the current process", "Ctrl + Z"),
            ("Continue suspended process in background / foreground", "bg / fg"),
            ("List active jobs", "jobs"),
        ],
    }

    print(f"\n{bold}{cyan}=== ZSH VI KEYMAP ==={reset}\n")
    print("ZLE vi mode defaults (`bindkey -v`). New command lines start in insert mode.")
    print("Press Esc for command mode; press i, a, or another insert command to edit again.")
    print("Your ~/.zshrc may customize these bindings.\n")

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
