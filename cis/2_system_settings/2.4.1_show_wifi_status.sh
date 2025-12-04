#!/usr/bin/env bash
# CIS macOS 15.0 - Ensure Show Wi-Fi Status in Menu Bar Is Enabled

set -e

echo "📌 Running 2.4.1_show_wifi_menu_bar.sh (Category: 2_system_settings)..."
echo "🔍 Checking Wi-Fi status in menu bar..."

# Check if Wi-Fi status is shown in the Control Center
WIFI_STATUS=$(/usr/bin/sudo /usr/bin/osascript -l JavaScript << EOS
$.NSUserDefaults.alloc.initWithSuiteName('com.apple.controlcenter')\
.objectForKey('WiFi').js
EOS
)

if [ "$WIFI_STATUS" == "18" ]; then
    echo "✅ Wi-Fi status is already shown in the menu bar."
else
    echo "⚠️ Wi-Fi status is not set to show in the menu bar. Applying setting..."
    
    # Remediation via defaults write (requires user context)
    /usr/bin/sudo -u "$USER" /usr/bin/defaults write com.apple.controlcenter WiFi -int 18
    
    echo "✅ Wi-Fi status has been set to show in the menu bar."
fi

echo "✅ Finished 2.4.1_show_wifi_menu_bar.sh"