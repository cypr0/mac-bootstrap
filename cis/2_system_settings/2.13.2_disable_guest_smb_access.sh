#!/usr/bin/env bash
# CIS macOS 15.0 - 2.13.2 Ensure Guest Access to Shared Folders Is Disabled

set -e

echo "📌 Running 2.13.2_disable_guest_smb_access.sh (Category: 2_system_settings)..."

# Audit: prüfen, ob SMB-Guest Zugriff aktiv ist
STATUS=$(/usr/sbin/sysadminctl -smbGuestAccess status 2>&1)

if echo "$STATUS" | grep -iq "enabled"; then
    echo "⚠️ SMB guest access is enabled. Remediating..."
    /usr/bin/sudo /usr/sbin/sysadminctl -smbGuestAccess off
    echo "✅ SMB guest access has been disabled."
else
    echo "✅ SMB guest access is already disabled. No action required."
fi

echo "✅ Finished 2.13.2_disable_guest_smb_access.sh"