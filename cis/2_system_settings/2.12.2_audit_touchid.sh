#!/usr/bin/env bash
# CIS macOS 15.0 - Audit Touch ID Settings (Manual check via Terminal)

set -e

echo "📌 Running 2.12.2_audit_touchid.sh (Category: 2_system_settings)..."

# Liste aller Benutzer außer System-/Daemon-Accounts
USERS=$(/usr/bin/dscl . -list /Users | grep -v '^_')

for user in $USERS; do
    echo "🔍 Checking Touch ID settings for user '$user'..."
    /usr/bin/sudo -u "$user" /usr/bin/bioutil -r
done

echo "🔍 Checking system-wide Touch ID timeout..."
/usr/bin/sudo /usr/bin/bioutil -r -s | /usr/bin/awk '/timeout/'

echo "✅ Finished 2.12.2_audit_touchid.sh"