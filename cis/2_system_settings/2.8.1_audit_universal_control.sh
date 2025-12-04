#!/usr/bin/env bash
# CIS macOS 15.0 - Audit Universal Control Settings (Manual)

set -e

echo "📌 Running 2.8.1_audit_universal_control.sh (Category: 2_system_settings)..."
echo "🔍 Checking Universal Control status for current user..."

# Check the Disable key for Universal Control
UNIVERSAL_CONTROL_STATUS=$(/usr/bin/sudo -u "$USER" /usr/bin/osascript -l JavaScript << EOS
$.NSUserDefaults.alloc.initWithSuiteName('com.apple.universalcontrol')\
.objectForKey('Disable').js
EOS
)

if [ "$UNIVERSAL_CONTROL_STATUS" == "true" ]; then
    echo "✅ Universal Control is disabled for the current user."
elif [ "$UNIVERSAL_CONTROL_STATUS" == "false" ]; then
    echo "⚠️ Universal Control is enabled for the current user."
else
    echo "ℹ️ Universal Control setting is not found or not configured."
fi

echo "ℹ️ Manual verification may still be required in System Settings -> General -> Device Management."
echo "✅ Finished 2.8.1_audit_universal_control.sh"