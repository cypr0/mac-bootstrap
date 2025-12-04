#!/bin/bash
# 5.3.1 Ensure all user storage APFS volumes are encrypted (Manual)
# Category: 5_user_accounts
# Level: 1
# Description: Checks that all user APFS volumes are encrypted (FileVault enabled).

echo "📌 Running 5.3.1_apfs_encryption_check.sh (Category: 5_user_accounts)..."

# Status-Flag
all_encrypted=true

# Liste der APFS Volumes abrufen (keine Systemvolumes: Preboot, Recovery, VM)
mapfile -t volumes < <(/usr/sbin/diskutil ap list | awk -F': ' '
    /APFS Volume Disk \(Role\)/ {
        role=$NF
        getline
        vol_name=$2
        if (role !~ /Preboot|Recovery|VM/) print vol_name
    }
')

# Prüfen jedes Volumes
for vol in "${volumes[@]}"; do
    # FileVault-Status abrufen
    fv_status=$(/usr/sbin/diskutil ap list | awk -v v="$vol" '
        BEGIN {found=0}
        $0 ~ v {found=1}
        found && /FileVault:/ {
            print $2
            exit
        }'
    )
    
    if [[ "$fv_status" != *Yes* ]]; then
        echo "⚠️ Volume '$vol' is NOT encrypted."
        all_encrypted=false
    else
        echo "✅ Volume '$vol' is encrypted."
    fi
done

# Ergebnis
if $all_encrypted; then
    echo "✅ All user APFS volumes are encrypted."
else
    echo "❌ Some user APFS volumes are not encrypted. Manual remediation required."
fi

echo "✅ Finished 5.3.1_apfs_encryption_check.sh"