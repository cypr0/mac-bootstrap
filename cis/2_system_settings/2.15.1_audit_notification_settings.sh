#!/bin/bash
# CIS macOS 15.0 Sequoia Benchmark v1.1.0
# 2.15.1 Audit Notification Settings
# Category: 2_system_settings
# Level: 1

echo "🔐 Starting CIS Level 1 Hardening..."
echo "📌 Running 2.15.1_audit_notification_settings.sh (Category: 2_system_settings)..."

audit_result=0

# Iterate through all local users (excluding system users)
for user in $(dscl . -list /Users | grep -v '^_'); do
    user_home=$(dscl . -read /Users/$user NFSHomeDirectory | awk '{print $2}')
    
    if [ -d "$user_home/Library/Preferences" ]; then
        echo "🔍 Checking Notification settings for user: $user"

        notif_count=$(defaults read "$user_home/Library/Preferences/com.apple.ncprefs.plist" 2>/dev/null | grep -c "bundle-id")

        if [ "$notif_count" -gt 0 ]; then
            echo "⚠️  $notif_count applications with configured notifications found for $user"
            audit_result=1
        else
            echo "✅ No configured notifications found for $user"
        fi
        echo
    fi
done

# Overall audit result
if [ $audit_result -eq 0 ]; then
    echo "✅ All users are compliant for Notification Settings."
else
    echo "❌ Some users have notifications configured that may expose information."
    echo "ℹ️ Review user notification preferences in System Settings > Notifications and adjust as per policy."
fi

echo "✅ Finished 2.15.1_audit_notification_settings.sh"