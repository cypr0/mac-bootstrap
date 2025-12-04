#!/usr/bin/env bash
# CIS macOS 15.0 - 5.1.5 Ensure Appropriate Permissions Are Enabled for System Wide Applications
# Category: 5_user_accounts
# Level: 1
set -e

echo "📌 Running 5.1.5_system_app_permissions.sh (Category: 5_system_access)..."
echo "🔍 Checking permissions for System Applications..."

# Find world-writable applications (exclude Xcode.app)
WORLD_WRITABLE_APPS=$(/usr/bin/find /System/Volumes/Data/Applications -iname "*.app" -type d -perm -2 | /usr/bin/grep -v "Xcode.app")

if [ -z "$WORLD_WRITABLE_APPS" ]; then
    echo "✅ All system-wide applications have appropriate permissions."
else
    COUNT=$(/usr/bin/echo "$WORLD_WRITABLE_APPS" | /usr/bin/wc -l | /usr/bin/xargs)
    echo "⚠️ Found $COUNT application(s) with insecure permissions:"
    echo "$WORLD_WRITABLE_APPS"
    echo "ℹ️ Attempting remediation by removing world-write permissions..."

    IFS=$'\n'
    for app in $WORLD_WRITABLE_APPS; do
        /bin/chmod -R o-w "$app"
        echo "🔧 Permissions fixed for $app"
    done
fi

echo "✅ Finished 5.1.5_system_app_permissions.sh"