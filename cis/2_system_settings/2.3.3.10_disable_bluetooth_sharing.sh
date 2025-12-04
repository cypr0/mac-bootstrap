#!/usr/bin/env bash
# CIS L1 macOS 15.0 - Ensure Bluetooth Sharing Is Disabled (Automated)

set -e

# Get the current logged-in user
CURRENT_USER=$(stat -f "%Su" /dev/console)

echo "🔍 Checking if Bluetooth Sharing is enabled for user '$CURRENT_USER'..."

# Read current status
BT_STATUS=$(sudo -u "$CURRENT_USER" defaults -currentHost read com.apple.Bluetooth PrefKeyServicesEnabled 2>/dev/null || echo 0)

if [ "$BT_STATUS" -ne 0 ]; then
    echo "⚠️ Bluetooth Sharing is enabled. Disabling..."
    
    # Disable Bluetooth Sharing
    sudo -u "$CURRENT_USER" defaults -currentHost write com.apple.Bluetooth PrefKeyServicesEnabled -bool false
    
    echo "✅ Bluetooth Sharing has been disabled for user '$CURRENT_USER'."
else
    echo "✅ Bluetooth Sharing is already disabled for user '$CURRENT_USER'."
fi