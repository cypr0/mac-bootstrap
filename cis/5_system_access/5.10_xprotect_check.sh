#!/bin/bash
# 5.10 Ensure XProtect Is Running and Updated (Automated)
# Category: 5_system_access
# Level: 1

echo "📌 Running 5.10_xprotect_check.sh (Category: 5_system_access)..."

# Define plist paths
XPROTECT_DAEMON="/Library/Apple/System/Library/LaunchDaemons/com.apple.XProtect.daemon.scan.plist"
XPROTECT_PLUGIN="/Library/Apple/System/Library/LaunchDaemons/com.apple.XprotectFramework.PluginService.plist"

# Check if XProtect daemon is running
if /bin/launchctl print system/"$XPROTECT_DAEMON" >/dev/null 2>&1; then
    echo "✅ XProtect daemon is running or managed by SIP."
else
    echo "⚠️ $XPROTECT_DAEMON is not running. SIP-managed daemons cannot be started manually. Skipping start."
fi

# Check if XProtect PluginService is running
if /bin/launchctl print system/"$XPROTECT_PLUGIN" >/dev/null 2>&1; then
    echo "✅ XProtect PluginService is running."
else
    echo "⚠️ $XPROTECT_PLUGIN is not running. Attempting to load..."
    /usr/bin/sudo /bin/launchctl bootstrap system "$XPROTECT_PLUGIN" 2>/dev/null && echo "✅ Loaded successfully." || echo "❌ Failed to load. Manual intervention required."
fi

# Check current XProtect signature version
echo "🔍 Checking XProtect signature version..."
if sig_info=$(/usr/bin/sudo /usr/bin/xprotect check 2>/dev/null); then
    echo "$sig_info"
    echo "✅ XProtect signature information retrieved successfully."
else
    echo "❌ Failed to retrieve XProtect signature information."
fi

# Attempt to update signatures
echo "🔄 Updating XProtect signatures..."
if /usr/bin/sudo /usr/bin/xprotect update 2>/dev/null; then
    echo "✅ XProtect update attempted. Verify output above."
else
    echo "⚠️ XProtect update failed or already up to date."
fi

echo "✅ Finished 5.10_xprotect_check.sh"