#!/usr/bin/env bash
# CIS macOS 15.0 - Ensure Share iCloud Analytics Is Disabled (Manual)

set -e

echo "📌 Running 2.6.3.5_disable_icloud_analytics.sh (Category: 2_system_settings)..."
echo "🔍 Checking iCloud Analytics status..."

# Prüfen, ob der Benutzer in iCloud angemeldet ist
ICLOUD_USER=$(defaults read MobileMeAccounts | grep -i AccountID || echo "")

if [ -z "$ICLOUD_USER" ]; then
    echo "ℹ️ No iCloud account detected. Audit not applicable."
    exit 0
fi

# Prüfen, ob Share iCloud Analytics deaktiviert ist
ICLOUD_ANALYTICS=$(/usr/bin/sudo -u "$USER" /usr/bin/osascript -l JavaScript << EOS
$.NSUserDefaults.alloc.initWithSuiteName('com.apple.analyticsd')\
.objectForKey('DidSeePrivacyNotice').js
EOS
)

if [ "$ICLOUD_ANALYTICS" == "true" ]; then
    echo "✅ Share iCloud Analytics appears disabled."
else
    echo "⚠️ Share iCloud Analytics is enabled or could not be determined."
    echo "ℹ️ Please disable manually via System Settings -> Privacy & Security -> Analytics & Improvements -> Share iCloud Analytics."
fi

echo "✅ Finished 2.6.3.5_disable_icloud_analytics.sh"