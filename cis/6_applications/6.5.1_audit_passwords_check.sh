#!/usr/bin/env bash
# CIS macOS 15.0 - 6.5.1 Audit Passwords (Manual)
# Category: 6_user_applications
# Level: 1

set -e

echo "📌 Running 6.5.1_audit_passwords_check.sh (Category: 6_user_applications)..."

# Check if Passwords app exists
PASSWORDS_APP="/System/Applications/Passwords.app"

if [[ -d "$PASSWORDS_APP" ]]; then
    echo "✅ Passwords.app is present at $PASSWORDS_APP"
    echo "ℹ️ Manual audit required: Open Passwords.app and review security recommendations."
    echo "   1. Open Passwords"
    echo "   2. Enter your user password"
    echo "   3. Select Security"
    echo "   4. Verify any warnings about compromised or reused passwords"
    echo "   5. Remove or update passwords as per your organization's policy"
else
    echo "⚠️ Passwords.app not found on this system. Ensure it is installed to perform manual auditing."
fi

echo "✅ Finished 6.5.1_audit_passwords_check.sh"