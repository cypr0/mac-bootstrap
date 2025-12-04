#!/usr/bin/env bash
# CIS L1 macOS 15.0 - Ensure Internet Sharing Is Disabled (Automated)

set -e

echo "🔍 Checking if Internet Sharing is enabled..."

# Check if NAT is enabled (Internet Sharing)
NAT_STATUS=$(defaults read /Library/Preferences/SystemConfiguration/com.apple.nat NAT 2>/dev/null | grep -c "Enabled = 1;")

if [ "$NAT_STATUS" -eq 1 ]; then
    echo "⚠️ Internet Sharing is currently enabled. Disabling..."
    
    # Disable Internet Sharing
    sudo defaults write /Library/Preferences/SystemConfiguration/com.apple.nat NAT -dict Enabled -int 0
    
    echo "✅ Internet Sharing has been disabled."
else
    echo "✅ Internet Sharing is already disabled."
fi