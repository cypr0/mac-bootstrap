#!/usr/bin/env bash
# CIS macOS 15.0 - Ensure 'Show Location Icon in Control Center when System Services Request Your Location' Is Enabled

set -e

echo "📌 Running 2.6.1.2_show_location_icon_system_services.sh (Category: 2_system_settings)..."
echo "🔍 Checking if 'Show Location Icon for System Services' is enabled..."

# Check current setting via osascript
SHOW_ICON=$(/usr/bin/sudo /usr/bin/osascript -l JavaScript << EOS
$.NSUserDefaults.alloc.initWithSuiteName('com.apple.locationmenu')\
.objectForKey('ShowSystemServices').js
EOS
 2>/dev/null || echo "false")

# Normalize value (in case of undefined/null)
if [ -z "$SHOW_ICON" ] || [ "$SHOW_ICON" == "undefined" ] || [ "$SHOW_ICON" == "null" ]; then
    SHOW_ICON="false"
fi

# Evaluate result
if [ "$SHOW_ICON" == "true" ]; then
    echo "✅ 'Show Location Icon when System Services request your location' is already enabled."
else
    echo "⚠️ 'Show Location Icon when System Services request your location' is disabled. Enabling now..."

    # Apply setting system-wide
    /usr/bin/sudo /usr/bin/defaults write /Library/Preferences/com.apple.locationmenu.plist ShowSystemServices -bool true

    # Verify change
    VERIFY=$(/usr/bin/sudo /usr/bin/osascript -l JavaScript << EOS
$.NSUserDefaults.alloc.initWithSuiteName('com.apple.locationmenu')\
.objectForKey('ShowSystemServices').js
EOS
     2>/dev/null || echo "false")

    if [ "$VERIFY" == "true" ]; then
        echo "✅ Successfully enabled 'Show Location Icon for System Services'."
    else
        echo "❌ Failed to enable 'Show Location Icon for System Services'. Manual check recommended."
    fi
fi

echo "✅ Finished 2.6.1.2_show_location_icon_system_services.sh"