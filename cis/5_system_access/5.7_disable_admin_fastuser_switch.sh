#!/bin/bash
# 5.7 Ensure an Administrator Account Cannot Login to Another User's Active and Locked Session (Automated)
# Category: 5_user_accounts
# Level: 1

echo "📌 Running 5.7_disable_admin_fastuser_switch.sh (Category: 5_user_accounts)..."

# Check current authorization policy for session-owner
current=$( /usr/bin/sudo /usr/bin/security authorizationdb read system.login.screensaver 2>/dev/null | /usr/bin/awk -F"[<>]" '$3=="authenticate-session-owner" {print $4}' )

if [[ "$current" == "allow" ]]; then
    /bin/echo "⚠️ Admins can log into another user's active or locked session. Attempting remediation..."

    # Apply correct policy to force session-owner authentication
    /usr/bin/sudo /usr/bin/security authorizationdb write system.login.screensaver authenticate-session-owner

    # Verify
    verify=$( /usr/bin/sudo /usr/bin/security authorizationdb read system.login.screensaver 2>/dev/null | /usr/bin/awk -F"[<>]" '$3=="authenticate-session-owner" {print $4}' )
    if [[ "$verify" == "authenticate-session-owner" ]]; then
        /bin/echo "✅ Admin login to other user's session disabled."
    else
        /bin/echo "❌ Failed to apply remediation. Manual intervention required."
    fi
else
    /bin/echo "✅ Admin login to other user's session already disabled."
fi

echo "✅ Finished 5.7_disable_admin_fastuser_switch.sh"