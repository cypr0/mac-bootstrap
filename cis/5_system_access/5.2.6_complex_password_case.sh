#!/bin/bash
# 5.2.6 Ensure Complex Password Must Contain Uppercase and Lowercase Characters Is Configured (Manual)
# Category: 5_user_accounts
# Level: 2
# Description: Ensure that both uppercase and lowercase letters are part of the password policy on macOS.

echo "📌 Running 5.2.6_complex_password_case.sh (Category: 5_system_access)..."

# Prüfen der aktuellen Einstellung
pref=$(/usr/bin/sudo /usr/bin/pwpolicy -getaccountpolicies | \
       /usr/bin/grep -A1 minimumMixedCaseCharacters | \
       /usr/bin/tail -1 | \
       /usr/bin/cut -d'>' -f2 | \
       /usr/bin/cut -d '<' -f1)

if [[ "$pref" != "" && pref -ge 1 ]]; then
    echo "✅ Password policy requires mixed case characters (Upper + Lower) already configured."
else
    echo "⚠️ Password policy does NOT require mixed case characters."
    echo "ℹ️ Attempting remediation by setting requiresMixedCase=1..."
    /usr/bin/sudo /usr/bin/pwpolicy -n /Local/Default -setglobalpolicy "requiresMixedCase=1"

    # Überprüfung nach der Änderung
    new_pref=$(/usr/bin/sudo /usr/bin/pwpolicy -getaccountpolicies | \
               /usr/bin/grep -A1 minimumMixedCaseCharacters | \
               /usr/bin/tail -1 | \
               /usr/bin/cut -d'>' -f2 | \
               /usr/bin/cut -d '<' -f1)

    if [[ "$new_pref" != "" && new_pref -ge 1 ]]; then
        echo "✅ Remediation successful: Password policy now requires mixed case characters."
    else
        echo "❌ Remediation failed: Password policy still does not require mixed case characters."
    fi
fi

echo "✅ Finished 5.2.6_complex_password_case.sh"