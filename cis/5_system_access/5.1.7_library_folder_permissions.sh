#!/usr/bin/env bash
set -e

echo "📌 Running 5.1.7_library_folder_permissions.sh (Category: 5_system_access)..."
echo "🔍 Checking for world-writable folders in /System/Volumes/Data/Library..."

# Suche nach world-writable Ordnern
WORLD_WRITABLE_DIRS=$(find /System/Volumes/Data/Library -type d -perm -002 ! -perm -1000 ! -xattrname com.apple.rootless 2>/dev/null)

if [ -z "$WORLD_WRITABLE_DIRS" ]; then
    echo "✅ No world-writable directories found in the Library folder."
else
    COUNT=$(echo "$WORLD_WRITABLE_DIRS" | wc -l | xargs)
    echo "⚠️ Found $COUNT world-writable directory(ies) in the Library folder:"
    echo "$WORLD_WRITABLE_DIRS"
    echo "ℹ️ Attempting remediation by removing world-write permissions..."

    IFS=$'\n'
    for dir in $WORLD_WRITABLE_DIRS; do
        if chmod -R o-w "$dir" 2>/dev/null; then
            echo "🔧 Permissions fixed for $dir"
        else
            echo "⚠️ Could not change permissions for $dir (SIP-protected or insufficient rights)"
        fi
    done
fi

echo "✅ Finished 5.1.7_library_folder_permissions.sh"