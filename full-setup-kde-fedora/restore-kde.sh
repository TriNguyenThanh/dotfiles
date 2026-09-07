#!/bin/bash
BACKUP_DIR="$HOME/Code/dotfiles/themes/kde"

echo "Restoring KDE configuration from backup..."

sudo dnf install kvantum kvantum-manager
echo "Installing packages from backup..."

cp -r $BACKUP_DIR/* ~/
echo "Restore configuration files completed."

echo "KDE Plasma restored successfully! Please log out and log back in to apply the changes."