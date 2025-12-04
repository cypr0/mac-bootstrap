#!/usr/bin/env bash
# CIS macOS 15.0 - 4.3 Ensure NFS Server Is Disabled

set -e

echo "📌 Running 4.3_disable_nfs_server.sh (Category: 4_services)..."
echo "🔍 Checking NFS server status..."

NFS_STATUS=$(/sbin/nfsd status | /usr/bin/awk '/nfsd service/ {print $NF}')
EXPORTS_FILE="/etc/exports"

if [ "$NFS_STATUS" = "disabled" ] && [ ! -f "$EXPORTS_FILE" ]; then
    echo "✅ NFS server is disabled and no exports exist."
else
    echo "⚠️ NFS server is enabled or exports exist. Attempting remediation..."
    
    # Disable NFS daemon
    sudo /bin/launchctl disable system/com.apple.nfsd
    
    # Remove exports file if it exists
    if [ -f "$EXPORTS_FILE" ]; then
        sudo /bin/rm -rf "$EXPORTS_FILE"
        echo "ℹ️ /etc/exports removed."
    fi

    echo "✅ NFS server has been disabled."
fi

echo "✅ Finished 4.3_disable_nfs_server.sh"