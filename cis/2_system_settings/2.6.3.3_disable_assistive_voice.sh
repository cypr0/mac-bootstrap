#!/usr/bin/env bash
# CIS macOS 15.0 - Ensure Improve Assistive Voice Features Is Disabled

set -e

echo "📌 Running 2.6.3.3_disable_assistive_voice.sh (Category: 2_system_settings)..."
echo "🔍 Checking if 'Improve Assistive Voice Features' is disabled..."

# Check current status
VOICE_STATUS=$(/usr/bin/sudo /usr/bin/osascript -l JavaScript << EOS
$.NSUserDefaults.alloc.initWithSuiteName('com.apple.Accessibility')\
.objectForKey('AXSAudioDonationSiriImprovementEnabled').js
EOS
)

if [ "$VOICE_STATUS" == "false" ]; then
    echo "✅ 'Improve Assistive Voice Features' is already disabled."
else
    echo "⚠️ 'Improve Assistive Voice Features' is enabled. Checking for existing profile..."

    PROFILE_ID="com.cis.disable.assistivevoice"

    # Robust check for installed profile identifiers
    INSTALLED_IDS=$(/usr/bin/profiles list -v | awk '/attributeIdentifier:/ {print $2}')

    if echo "$INSTALLED_IDS" | grep -q "^${PROFILE_ID}$"; then
        echo "✅ Profile '$PROFILE_ID' is already installed. No action needed."
    else
        echo "🚀 Creating profile to disable Assistive Voice..."

        PROFILE_DIR="/tmp/com.apple.Accessibility.disable"
        PROFILE_PATH="$PROFILE_DIR/com.apple.Accessibility.disable.mobileconfig"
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
            <string>com.apple.Accessibility</string>
            <key>PayloadVersion</key>
            <integer>1</integer>
            <key>PayloadIdentifier</key>
            <string>$PROFILE_ID</string>
            <key>PayloadUUID</key>
            <string>$(uuidgen)</string>
            <key>PayloadDisplayName</key>
            <string>Disable Improve Assistive Voice Features</string>
            <key>AXSAudioDonationSiriImprovementEnabled</key>
            <false/>
        </dict>
    </array>
    <key>PayloadType</key>
    <string>Configuration</string>
    <key>PayloadVersion</key>
    <integer>1</integer>
    <key>PayloadIdentifier</key>
    <string>${PROFILE_ID}.profile</string>
    <key>PayloadUUID</key>
    <string>$(uuidgen)</string>
    <key>PayloadDisplayName</key>
    <string>CIS Apple macOS 15.0 Sequoia Benchmark v1.1.0 - 06-30-2025 - 2.6.3.3</string>
</dict>
</plist>
EOF

        echo "✅ Profile created at $PROFILE_PATH"
        echo "🚀 Opening System Settings to apply the profile..."
        open "$PROFILE_PATH"

        # Prompt user to confirm installation
        read -p "Press Enter once you have installed the Assistive Voice profile in System Settings..."
    fi
fi

echo "✅ Finished 2.6.3.3_disable_assistive_voice.sh"