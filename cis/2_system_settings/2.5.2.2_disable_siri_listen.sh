#!/usr/bin/env bash
# CIS macOS 15.0 - Ensure Listen for (Siri) Is Disabled

set -e

echo "📌 Running 2.5.2.2_disable_siri_listen.sh (Category: 2_system_settings)..."
echo "🔍 Checking if 'Listen for Siri' is disabled..."

# Check Siri status
SIRI_STATUS=$(/usr/bin/sudo /usr/bin/osascript -l JavaScript -e \
"$.NSUserDefaults.alloc.initWithSuiteName('com.apple.Siri').objectForKey('VoiceTriggerUserEnabled').js" 2>/dev/null || echo "false")

if [ "$SIRI_STATUS" == "false" ]; then
    echo "✅ 'Listen for Siri' is already disabled."
else
    echo "⚠️ 'Listen for Siri' is enabled. Checking if disable profile is already installed..."

    PROFILE_ID="com.cis.disable.siri.profile"
    
    # Robust check: list installed profile identifiers
    INSTALLED_IDS=$(/usr/bin/profiles list -o stdout | awk '/attributeIdentifier:/ {print $2}')
    
    if echo "$INSTALLED_IDS" | grep -q "^$PROFILE_ID$"; then
        echo "✅ 'Disable Siri Listen' profile is already installed. Skipping."
    else
        echo "⚠️ No existing profile found. Creating and prompting user to install..."

        PROFILE_DIR="/tmp/com.apple.Siri.disable"
        PROFILE_PATH="$PROFILE_DIR/com.apple.Siri.disable.mobileconfig"
        mkdir -p "$PROFILE_DIR"

        cat << EOF > "$PROFILE_PATH"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>PayloadContent</key>
    <array>
        <dict>
            <key>PayloadType</key>
            <string>com.apple.Siri</string>
            <key>PayloadVersion</key>
            <integer>1</integer>
            <key>PayloadIdentifier</key>
            <string>com.cis.disable.siri</string>
            <key>PayloadUUID</key>
            <string>$(uuidgen)</string>
            <key>PayloadDisplayName</key>
            <string>Ensure Listen for (Siri) Is Disabled - Level 1</string>
            <key>VoiceTriggerUserEnabled</key>
            <false/>
        </dict>
    </array>
    <key>PayloadType</key>
    <string>Configuration</string>
    <key>PayloadVersion</key>
    <integer>1</integer>
    <key>PayloadIdentifier</key>
    <string>$PROFILE_ID</string>
    <key>PayloadUUID</key>
    <string>$(uuidgen)</string>
    <key>PayloadDisplayName</key>
    <string>CIS Apple macOS 15.0 Sequoia Benchmark v1.1.0 - 06-30-2025 - 2.5.2.2</string>
</dict>
</plist>
EOF

        echo "✅ Profile created at $PROFILE_PATH"
        echo "🚀 Opening System Settings to apply the profile..."
        open "$PROFILE_PATH"

        # Prompt user to confirm installation
        read -p "Press Enter once you have installed the Siri profile in System Settings..."
    fi
fi

echo "✅ Finished 2.5.2.2_disable_siri_listen.sh"