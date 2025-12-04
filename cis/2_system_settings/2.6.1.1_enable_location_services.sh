#!/usr/bin/env bash
# CIS macOS 15.0 - 2.6.1.1 Ensure Location Services Is Enabled (Automated)
# Level 2 Control

set -e

echo "📌 Running 2.6.1.1_enable_location_services.sh (Category: 2_system_settings)..."
echo "🔍 Auditing Location Services status..."

# Ensure locationd is running
if ! /usr/bin/sudo /bin/launchctl list | /usr/bin/grep -q "com.apple.locationd"; then
    echo "⚠️ locationd service not loaded — loading now..."
    /usr/bin/sudo /bin/launchctl load -w /System/Library/LaunchDaemons/com.apple.locationd.plist
else
    echo "✅ locationd service already loaded."
fi

# Check Location Services status
STATUS=$(/usr/bin/sudo -u _locationd /usr/bin/osascript -l JavaScript -e \
"$.NSUserDefaults.alloc.initWithSuiteName('com.apple.locationd').objectForKey('LocationServicesEnabled').js" 2>/dev/null || echo "false")

if [ "$STATUS" == "true" ]; then
    echo "✅ Location Services are already enabled."
else
    echo "⚠️ Location Services are disabled. Enabling now..."

    # Enable and restart
    /usr/bin/sudo /usr/bin/defaults write \
        /var/db/locationd/Library/Preferences/ByHost/com.apple.locationd \
        LocationServicesEnabled -bool true

    echo "🔁 Restarting locationd..."
    /usr/bin/sudo /usr/bin/killall locationd || true

    sleep 2

    # Recheck
    NEW_STATUS=$(/usr/bin/sudo -u _locationd /usr/bin/osascript -l JavaScript -e \
    "$.NSUserDefaults.alloc.initWithSuiteName('com.apple.locationd').objectForKey('LocationServicesEnabled').js" 2>/dev/null || echo "false")

    if [ "$NEW_STATUS" == "true" ]; then
        echo "✅ Location Services successfully enabled."
    else
        echo "❌ Failed to enable Location Services. Manual intervention required."
        exit 1
    fi
fi

echo "✅ Finished 2.6.1.1_enable_location_services.sh"