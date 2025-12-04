#!/usr/bin/env bash
# CIS macOS 15.0 - Ensure Login Window Displays as Name and Password

set -e

echo "📌 Running 2.11.4_loginwindow_name_password.sh (Category: 2_system_settings)..."
echo "🔍 Checking if login window displays Name and Password..."

CURRENT_SETTING=$(/usr/bin/sudo /usr/bin/osascript -l JavaScript << EOS
$.NSUserDefaults.alloc.initWithSuiteName('com.apple.loginwindow').objectForKey('SHOWFULLNAME').js
EOS
)

if [ "$CURRENT_SETTING" == "true" ]; then
    echo "✅ Login window is already set to Name and Password."
else
    echo "⚠️ Login window is not set to Name and Password. Enabling now..."
    /usr/bin/sudo /usr/bin/defaults write /Library/Preferences/com.apple.loginwindow SHOWFULLNAME -bool true
    echo "✅ Login window updated. Setting will take effect after user logs out."
fi

echo "✅ Finished 2.11.4_loginwindow_name_password.sh"