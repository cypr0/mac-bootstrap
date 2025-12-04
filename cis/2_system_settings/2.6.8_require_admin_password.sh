#!/usr/bin/env bash
# CIS macOS 15.0 - Ensure an Administrator Password Is Required to Access System-Wide Preferences

set -e

echo "📌 Running 2.6.8_require_admin_password.sh (Category: 2_system_settings)..."
echo "🔍 Auditing system-wide preferences authorization settings..."

authDBs=("system.preferences" "system.preferences.energysaver" "system.preferences.network" \
"system.preferences.printing" "system.preferences.sharing" "system.preferences.softwareupdate" \
"system.preferences.startupdisk" "system.preferences.timemachine")

audit_result=1

for section in "${authDBs[@]}"; do
    shared=$(/usr/bin/security -q authorizationdb read "$section" | /usr/bin/xmllint -xpath '//*[contains(name(),"shared")]/following-sibling::*[1]/text()' - 2>/dev/null)
    group=$(/usr/bin/security -q authorizationdb read "$section" | /usr/bin/xmllint -xpath '//*[contains(name(),"group")]/following-sibling::*[1]/text()' - 2>/dev/null)
    auth_user=$(/usr/bin/security -q authorizationdb read "$section" | /usr/bin/xmllint -xpath '//*[contains(name(),"authenticate-user")]/following-sibling::*[1]/text()' - 2>/dev/null)
    session_owner=$(/usr/bin/security -q authorizationdb read "$section" | /usr/bin/xmllint -xpath '//*[contains(name(),"session-owner")]/following-sibling::*[1]/text()' - 2>/dev/null)

    if [[ "$shared" != "false" ]] || [[ "$group" != "admin" ]] || [[ "$auth_user" != "true" ]] || [[ "$session_owner" != "false" ]]; then
        audit_result=0
        break
    fi
done

if [ "$audit_result" -eq 1 ]; then
    echo "✅ All system-wide preference sections require an administrator password."
else
    echo "⚠️ Some system-wide preference sections do NOT require an administrator password. Applying remediation..."

    for section in "${authDBs[@]}"; do
        tmp_plist="/tmp/$section.plist"

        /usr/bin/security -q authorizationdb read "$section" > "$tmp_plist"

        # Set class to user
        /usr/libexec/PlistBuddy -c "Set :class user" "$tmp_plist" 2>/dev/null || /usr/libexec/PlistBuddy -c "Add :class string user" "$tmp_plist"
        # Set shared to false
        /usr/libexec/PlistBuddy -c "Set :shared false" "$tmp_plist" 2>/dev/null || /usr/libexec/PlistBuddy -c "Add :shared bool false" "$tmp_plist"
        # Set authenticate-user to true
        /usr/libexec/PlistBuddy -c "Set :authenticate-user true" "$tmp_plist" 2>/dev/null || /usr/libexec/PlistBuddy -c "Add :authenticate-user bool true" "$tmp_plist"
        # Set session-owner to false
        /usr/libexec/PlistBuddy -c "Set :session-owner false" "$tmp_plist" 2>/dev/null || /usr/libexec/PlistBuddy -c "Add :session-owner bool false" "$tmp_plist"
        # Set group to admin
        /usr/libexec/PlistBuddy -c "Set :group admin" "$tmp_plist" 2>/dev/null || /usr/libexec/PlistBuddy -c "Add :group string admin" "$tmp_plist"

        # Write changes back
        /usr/bin/security -q authorizationdb write "$section" < "$tmp_plist"
    done

    echo "✅ Remediation applied. All system-wide preferences now require an administrator password."
fi

echo "✅ Finished 2.6.8_require_admin_password.sh"