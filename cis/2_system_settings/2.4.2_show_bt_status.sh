#!/usr/bin/env bash
# CIS macOS 15.0 - Ensure Show Bluetooth Status in Menu Bar Is Enabled

set -e

echo "📌 Running 2.4.12.4.2_show_bluetooth_menu_bar.sh (Category: 2_system_settings)..."
echo "🔍 Checking Bluetooth status in menu bar..."

# Check if Bluetooth status is shown in the Control Center
BT_STATUS=$(/usr/bin/sudo /usr/bin/osascript -l JavaScript << EOS
$.NSUserDefaults.alloc.initWithSuiteName('com.apple.controlcenter')\
.objectForKey('Bluetooth').js
EOS
)

if [ "$BT_STATUS" == "18" ]; then
    echo "✅ Bluetooth status is already shown in the menu bar."
else
    echo "⚠️ Bluetooth status is not set to show in the menu bar. Applying setting..."
    
    # Remediation via defaults write for the current user
    /usr/bin/sudo -u "$USER" /usr/bin/defaults write com.apple.controlcenter Bluetooth -int 18
    
    echo "✅ Bluetooth status set to show in the menu bar."
fi

echo "✅ Finished 2.4.12.4.2_show_bluetooth_menu_bar.sh"