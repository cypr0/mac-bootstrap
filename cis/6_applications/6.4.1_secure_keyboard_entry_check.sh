#!/usr/bin/env bash
# CIS macOS 15.0 - Ensure Secure Keyboard Entry Terminal.app Is Enabled

set -e

echo "📌 Running 6.4.1_secure_keyboard_entry.sh (Category: 6_user_applications)..."
echo "🔍 Checking if Secure Keyboard Entry is enabled in Terminal.app..."

# Check current status
SECURE_KEYBOARD_STATUS=$(/usr/bin/sudo /usr/bin/osascript -l JavaScript << EOS
$.NSUserDefaults.alloc.initWithSuiteName('com.apple.Terminal')\
.objectForKey('SecureKeyboardEntry').js
EOS
)

if [[ "$SECURE_KEYBOARD_STATUS" == "true" ]]; then
    echo "✅ Secure Keyboard Entry is already enabled."
else
    echo "⚠️ Secure Keyboard Entry is not enabled. Checking for existing profile..."

    PROFILE_ID="com.cis.security.terminal.securekeyboardentry"
    # Robust check for installed profile identifiers
    INSTALLED_IDS=$(/usr/bin/profiles list -v | awk '/attributeIdentifier:/ {print $2}')

    if echo "$INSTALLED_IDS" | grep -q "^${PROFILE_ID}$"; then
        echo "✅ Profile '$PROFILE_ID' is already installed. No action needed."
    else
        echo "🚀 Creating configuration profile for Secure Keyboard Entry..."

        PROFILE_DIR="/tmp/com.cis.security.terminal.securekeyboardentry"
        PROFILE_PATH="$PROFILE_DIR/com.cis.security.terminal.securekeyboardentry.mobileconfig"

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
            <string>com.apple.Terminal</string>
            <key>PayloadVersion</key>
            <integer>1</integer>
            <key>PayloadIdentifier</key>
            <string>$PROFILE_ID</string>
            <key>PayloadUUID</key>
            <string>$(uuidgen)</string>
            <key>PayloadDisplayName</key>
            <string>Enable Secure Keyboard Entry - Level 1</string>
            <key>SecureKeyboardEntry</key>
            <true/>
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
    <string>CIS Apple macOS 15.0 Sequoia Benchmark v1.1.0 - 06-30-2025 - 6.4.1</string>
</dict>
</plist>
EOF

        echo "✅ Profile created at $PROFILE_PATH"
        echo "🚀 Opening System Settings to apply the profile..."
        open "$PROFILE_PATH"

        # Prompt user to confirm installation
        read -p "Press Enter once you have installed the Secure Keyboard Entry profile in System Settings..."
    fi
fi

echo "✅ Finished 6.4.1_secure_keyboard_entry.sh"