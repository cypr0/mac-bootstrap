#!/usr/bin/env bash
# CIS macOS 15.0 - Ensure Screen Saver Corners Are Secure

set -e

echo "📌 Running 2.7.1_secure_screen_saver_corners.sh (Category: 2_system_settings)..."
echo "🔍 Auditing Hot Corners for screen saver bypass..."

# Check for Hot Corners set to 6 (Disable Screen Saver) in installed profiles
HOT_CORNER_VIOLATIONS=$(profiles -P -o stdout | grep -Ec '"wvous-bl-corner" = 6|"wvous-br-corner" = 6|"wvous-tl-corner" = 6|"wvous-tr-corner" = 6')

if [ "$HOT_CORNER_VIOLATIONS" -eq 0 ]; then
    echo "✅ No Hot Corners are set to disable the screen saver."
else
    echo "⚠️ Found $HOT_CORNER_VIOLATIONS Hot Corner(s) set to disable the screen saver."

    PROFILE_DIR="/tmp/com.apple.dock.securecorners"
    PROFILE_ID="com.cis.secure.hotcorners"
    PROFILE_PATH="$PROFILE_DIR/${PROFILE_ID}.mobileconfig"

    mkdir -p "$PROFILE_DIR"

    # Check if a profile with the same identifier already exists
    if profiles -P -o stdout | grep -q "$PROFILE_ID"; then
        echo "ℹ️ Profile $PROFILE_ID already exists. Skipping creation."
    else
        cat << EOF > "$PROFILE_PATH"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>PayloadContent</key>
    <array>
        <dict>
            <key>PayloadType</key>
            <string>com.apple.dock</string>
            <key>PayloadVersion</key>
            <integer>1</integer>
            <key>PayloadIdentifier</key>
            <string>$PROFILE_ID</string>
            <key>PayloadUUID</key>
            <string>$(uuidgen)</string>
            <key>PayloadDisplayName</key>
            <string>Secure Hot Corners - CIS Level 2</string>
            <key>Forced</key>
            <array>
                <dict>
                    <key>mcx_preference_settings</key>
                    <dict>
                        <key>wvous-bl-corner</key>
                        <integer>0</integer>
                        <key>wvous-br-corner</key>
                        <integer>0</integer>
                        <key>wvous-tl-corner</key>
                        <integer>0</integer>
                        <key>wvous-tr-corner</key>
                        <integer>0</integer>
                    </dict>
                </dict>
            </array>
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
    <string>CIS Apple macOS 15.0 Sequoia Benchmark v1.1.0 - 06-30-2025 - 2.7.1</string>
</dict>
</plist>
EOF

        echo "✅ Profile created at $PROFILE_PATH"
        echo "🚀 Open System Settings > Profiles to install this profile and secure Hot Corners."
    fi
fi

echo "✅ Finished 2.7.1_secure_screen_saver_corners.sh"