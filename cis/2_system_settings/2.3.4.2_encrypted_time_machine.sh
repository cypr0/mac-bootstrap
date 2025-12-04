#!/usr/bin/env bash
# CIS macOS 15.0 - Ensure Time Machine Volumes Are Encrypted

set -e

echo "📌 Running 2.3.4.2_encrypted_time_machine.sh (Category: 2_system_settings)..."
echo "🔍 Checking Time Machine settings..."

# Check if Time Machine has any configured destinations
DESTINATIONS=$(tmutil destinationinfo 2>/dev/null || echo "")

if [ -z "$DESTINATIONS" ]; then
    echo "⚠️ Time Machine is not configured. Audit passed by default."
    echo "✅ Finished 2.3.4.2_encrypted_time_machine.sh"
    exit 0
fi

# Count unencrypted volumes
UNENCRYPTED_COUNT=$(defaults read /Library/Preferences/com.apple.TimeMachine.plist 2>/dev/null | grep -c "NotEncrypted" || echo 0)

# Clean the output: remove all whitespace and ensure numeric
UNENCRYPTED_COUNT=$(echo "$UNENCRYPTED_COUNT" | tr -dc '0-9')
UNENCRYPTED_COUNT=${UNENCRYPTED_COUNT:-0}

if [ "$UNENCRYPTED_COUNT" -eq 0 ]; then
    echo "✅ All Time Machine volumes are encrypted."
else
    echo "⚠️ Found $UNENCRYPTED_COUNT unencrypted Time Machine volume(s)."
    echo "ℹ️ Please set up a new encrypted Time Machine backup via System Settings → General → Time Machine."
fi

echo "✅ Finished 2.3.4.2_encrypted_time_machine.sh"