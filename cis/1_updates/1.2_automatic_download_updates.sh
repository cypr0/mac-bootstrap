#!/usr/bin/env bash
# CIS L1 macOS 15.0 - Ensure Download New Updates When Available is Enabled (Automated)

set -e

echo "🔍 Checking if 'Download new updates when available' is enabled..."

# Read current value
AUTODOWNLOAD=$(/usr/bin/sudo /usr/bin/defaults read /Library/Preferences/com.apple.SoftwareUpdate AutomaticDownload 2>/dev/null || echo "false")

if [ "$AUTODOWNLOAD" = "1" ] || [ "$AUTODOWNLOAD" = "true" ]; then
    echo "✅ Automatic download of new updates is already enabled."
else
    echo "⚠️ Automatic download is disabled. Enabling now..."
    sudo /usr/bin/defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticDownload -bool true
    echo "✅ Automatic download of new updates has been enabled."
fi