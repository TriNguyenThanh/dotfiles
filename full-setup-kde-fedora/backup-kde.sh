#!/bin/bash

BACKUP_DIR="$HOME/Code/dotfiles/themes/kde"

mkdir -p "$BACKUP_DIR"

cp -r ~/.config/Kvantum "$BACKUP_DIR/" 2>/dev/null

cp ~/.config/kdeglobals "$BACKUP_DIR/" 2>/dev/null
cp ~/.config/kwinrc "$BACKUP_DIR/" 2>/dev/null
cp ~/.config/plasmarc "$BACKUP_DIR/" 2>/dev/null
cp ~/.config/plasma-org.kde.plasma.desktop-appletsrc "$BACKUP_DIR/" 2>/dev/null
cp ~/.config/kglobalshortcutsrc "$BACKUP_DIR/" 2>/dev/null
cp ~/.config/dolphinrc "$BACKUP_DIR/" 2>/dev/null
cp ~/.config/konsolerc "$BACKUP_DIR/" 2>/dev/null

cp -r ~/.local/share/icons "$BACKUP_DIR/" 2>/dev/null
cp -r ~/.local/share/plasma "$BACKUP_DIR/" 2>/dev/null
cp -r ~/.local/share/color-schemes "$BACKUP_DIR/" 2>/dev/null
cp -r ~/.local/share/aurorae "$BACKUP_DIR/" 2>/dev/null
cp -r ~/.local/share/konsole "$BACKUP_DIR/" 2>/dev/null

# lưu danh sách package
dnf repoquery --userinstalled > "$BACKUP_DIR/packages.txt"

echo "Backup complete!"