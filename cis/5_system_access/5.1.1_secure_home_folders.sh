#!/usr/bin/env bash
# CIS macOS 15.0 - 5.1.1 Ensure Home Folders Are Secure

set -e

echo "📌 Running 5.1.1_secure_home_folders.sh (Category: 5_user_accounts)..."
echo "🔍 Checking home folder permissions..."

# Basisverzeichnis der User-Folders
USER_BASE="/System/Volumes/Data/Users"

# Finde alle Home-Folders außer Shared und Guest, die nicht 700/710/711 sind
INSECURE_USERS=$(find "$USER_BASE" -mindepth 1 -maxdepth 1 -type d \
    -not -perm 700 -not -perm 710 -not -perm 711 \
    | grep -v "Shared" | grep -v "Guest")

if [ -z "$INSECURE_USERS" ]; then
    echo "✅ All home folders have secure permissions."
else
    echo "⚠️ Found insecure home folders:"
    echo "$INSECURE_USERS"
    echo "ℹ️ Attempting to remediate by setting permissions to 700..."

    for USER_DIR in $INSECURE_USERS; do
        sudo chmod 700 "$USER_DIR"
        echo "✅ Secured $USER_DIR"
    done
fi

echo "✅ Finished 5.1.1_secure_home_folders.sh"