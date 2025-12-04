#!/usr/bin/env bash
# CIS macOS 15.0 - Audit iPhone Mirroring (Manual)

set -e

echo "📌 Running 2.7.2_audit_iphone_mirroring.sh (Category: 2_system_settings)..."
echo "🔍 Checking iPhone Mirroring status..."

# Check the iPhone Mirroring setting for the current user
MIRROR_STATUS=$(/usr/bin/sudo -u "$USER" /usr/bin/osascript -l JavaScript << EOS
$.NSUserDefaults.alloc.initWithSuiteName('com.apple.applicationaccess')\
.objectForKey('allowiPhoneMirroring').js
EOS
)

if [ "$MIRROR_STATUS" == "true" ]; then
    echo "⚠️ iPhone Mirroring is enabled for the current user."
elif [ "$MIRROR_STATUS" == "false" ]; then
    echo "✅ iPhone Mirroring is disabled for the current user."
else
    echo "ℹ️ iPhone Mirroring setting is not found or not configured."
fi

echo "ℹ️ Manual verification may still be required in System Settings -> Desktop & Dock -> Widgets -> iPhone."
echo "✅ Finished 2.7.2_audit_iphone_mirroring.sh"