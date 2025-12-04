#!/usr/bin/env bash
# CIS L1 macOS 15.0 - Ensure Screen Sharing Is Disabled (Automated)

set -e

SERVICE="com.apple.screensharing"

echo "🔍 Checking if Screen Sharing is enabled..."

# Check if the service is listed
if launchctl print system/$SERVICE &>/dev/null; then
    echo "⚠️ Screen Sharing is currently enabled. Disabling..."
    
    # Disable Screen Sharing service
    sudo /bin/launchctl disable system/$SERVICE
    sudo /bin/launchctl bootout system/$SERVICE
    
    echo "✅ Screen Sharing has been disabled."
else
    echo "✅ Screen Sharing is already disabled."
fi