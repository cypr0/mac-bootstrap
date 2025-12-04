#!/bin/bash
# 5.6 Ensure the "root" Account Is Disabled (Automated)
# Category: 5_user_accounts
# Level: 1

echo "📌 Running 5.6_disable_root_check.sh (Category: 5_user_accounts)..."

# Check if root account is enabled
auth_check=$(/usr/bin/sudo /usr/bin/dscl . -read /Users/root AuthenticationAuthority 2>/dev/null || echo "NotFound")

if [[ "$auth_check" == "NotFound" ]]; then
    /bin/echo "✅ Root account is not enabled."
else
    /bin/echo "⚠️ Root account is enabled. Manual or automated remediation required."
fi

# Check root shell
root_shell=$(/usr/bin/dscl . -read /Users/root UserShell 2>/dev/null | /usr/bin/awk '{print $2}')

if [[ "$root_shell" == "/usr/bin/false" ]]; then
    /bin/echo "✅ Root shell is correctly disabled."
else
    /bin/echo "⚠️ Root shell is not disabled. Will attempt remediation..."
    /usr/bin/sudo /usr/bin/dscl . -create /Users/root UserShell /usr/bin/false
    if [[ $? -eq 0 ]]; then
        /bin/echo "✅ Root shell disabled successfully."
    else
        /bin/echo "❌ Failed to disable root shell. Manual intervention required."
    fi
fi

# Optional: disable root account completely using dsenableroot -d
# Uncomment the following lines if you want automated full disablement.
# /bin/echo "⚠️ Attempting to disable root account entirely..."
# /usr/bin/sudo /usr/sbin/dsenableroot -d
# if [[ $? -eq 0 ]]; then
#     /bin/echo "✅ Root account disabled successfully."
# else
#     /bin/echo "❌ Failed to disable root account. Manual intervention required."
# fi

echo "✅ Finished 5.6_disable_root_check.sh"