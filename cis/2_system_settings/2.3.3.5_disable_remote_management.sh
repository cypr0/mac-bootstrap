#!/usr/bin/env bash
# CIS L1 macOS 15.0 - Ensure Remote Management (ARD) Is Disabled (Automated)

set -e

echo "🔍 Checking if Remote Management (ARD) is enabled..."

# Check if ARDAgent process exists
if pgrep -x "ARDAgent" >/dev/null; then
    echo "⚠️ Remote Management is currently enabled. Disabling..."
    
    # Disable Remote Management (ARD)
    sudo /System/Library/CoreServices/RemoteManagement/ARDAgent.app/Contents/Resources/kickstart -deactivate -stop
    
    echo "✅ Remote Management has been disabled."
else
    echo "✅ Remote Management is already disabled."
fi