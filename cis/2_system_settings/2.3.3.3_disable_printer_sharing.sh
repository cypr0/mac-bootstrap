#!/usr/bin/env bash
# CIS L1 macOS 15.0 - Ensure Printer Sharing Is Disabled (Automated)

set -e

echo "🔍 Checking if Printer Sharing is enabled..."

# Check current printer sharing setting
SHARE_STATUS=$(/usr/sbin/cupsctl | grep -c "_share_printers=0")

if [ "$SHARE_STATUS" -eq 1 ]; then
    echo "✅ Printer Sharing is already disabled."
else
    echo "⚠️ Printer Sharing is currently enabled. Disabling..."
    
    # Disable printer sharing
    sudo /usr/sbin/cupsctl --no-share-printers
    
    echo "✅ Printer Sharing has been disabled."
fi