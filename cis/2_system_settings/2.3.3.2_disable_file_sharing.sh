#!/usr/bin/env bash
# CIS L1 macOS 15.0 - Ensure File Sharing Is Disabled (Automated)

set -e

SERVICE="com.apple.smbd"

echo "🔍 Checking if File Sharing is enabled..."

# Check if the File Sharing service (SMB) is listed
if launchctl print system/$SERVICE &>/dev/null; then
    echo "⚠️ File Sharing is currently enabled. Disabling..."
    
    # Disable File Sharing service
    sudo /bin/launchctl disable system/$SERVICE
    sudo /bin/launchctl bootout system/$SERVICE
    
    echo "✅ File Sharing has been disabled."
else
    echo "✅ File Sharing is already disabled."
fi