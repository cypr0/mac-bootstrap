#!/usr/bin/env bash
# CIS macOS 15.0 - Ensure Users' Accounts Do Not Have a Password Hint

set -e

echo "📌 Running 2.12.1_remove_password_hints.sh (Category: 2_system_settings)..."
echo "🔍 Checking for users with a password hint..."

# Liste aller Benutzer außer System-/Daemon-Accounts
USERS=$(/usr/bin/dscl . -list /Users | grep -v '^_')

for user in $USERS; do
    HINT=$(/usr/bin/dscl . -read /Users/"$user" hint 2>/dev/null || echo "")
    if [ -n "$HINT" ]; then
        echo "⚠️ User '$user' has a password hint. Removing..."
        /usr/bin/sudo /usr/bin/dscl . -delete /Users/"$user" hint
        echo "✅ Removed password hint for '$user'."
    else
        echo "✅ User '$user' has no password hint."
    fi
done

echo "✅ Finished 2.12.1_remove_password_hints.sh"