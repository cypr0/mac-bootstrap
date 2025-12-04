#!/bin/bash
# 5.3.2 Ensure all user storage CoreStorage volumes are encrypted (Manual)
# Category: 5_user_accounts
# Level: 1
# Description: Checks that all user CoreStorage (HFS) volumes are encrypted.

echo "📌 Running 5.3.2_corestorage_encryption_check.sh (Category: 5_user_accounts)..."

# Alle Logical Volume Families abrufen
lvs=$(/usr/sbin/diskutil cs list | /usr/bin/awk '/Logical Volume Family/ {getline; print $0}')

# Status-Flag
all_encrypted=true

# Prüfen jedes Logical Volume Family
while IFS= read -r line; do
    # Extrahiere Encryption Status
    enc_status=$(echo "$line" | /usr/bin/awk -F': ' '/Encryption Status/ {print $2}')
    vol_name=$(echo "$line" | /usr/bin/awk -F': ' '/LV Name|Volume Name/ {print $2}')
    
    if [[ "$enc_status" != "Unlocked" && "$enc_status" != "Fully Secure" ]]; then
        echo "⚠️ Volume $vol_name is NOT encrypted."
        all_encrypted=false
    else
        echo "✅ Volume $vol_name is encrypted."
    fi
done <<< "$(/usr/sbin/diskutil cs list | /usr/bin/awk '
    /Logical Volume Family/ {family=1; next} 
    family && /Encryption Status/ {print; next} 
    family && /LV Name|Volume Name/ {print} 
    /Logical Volume/ {family=0}
')"

# Ergebnis
if $all_encrypted; then
    echo "✅ All user CoreStorage volumes are encrypted."
else
    echo "❌ Some user CoreStorage volumes are not encrypted. Manual remediation required."
fi

echo "✅ Finished 5.3.2_corestorage_encryption_check.sh"