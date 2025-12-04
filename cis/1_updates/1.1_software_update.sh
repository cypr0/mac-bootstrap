#!/usr/bin/env bash
# CIS L1 macOS 15.0 - Ensure All Apple-provided Software Is Current (Automated)

set -e

# Default flag to indicate whether updates should be applied
UPDATE_NEEDED=false

echo "🔍 Checking last successful software update..."

LAST_UPDATE=$(/usr/bin/sudo defaults read /Library/Preferences/com.apple.SoftwareUpdate | grep -e LastFullSuccessfulDate | awk -F= '{print $2}' | tr -d ' "')
if [ -n "$LAST_UPDATE" ]; then
    LAST_UPDATE_EPOCH=$(date -j -f "%Y-%m-%d %H:%M:%S %z" "$LAST_UPDATE" "+%s" 2>/dev/null || date -j -f "%Y-%m-%d %H:%M:%S" "$LAST_UPDATE" "+%s" )
    NOW_EPOCH=$(date "+%s")
    DIFF_DAYS=$(( (NOW_EPOCH - LAST_UPDATE_EPOCH) / 86400 ))

    if [ "$DIFF_DAYS" -le 30 ]; then
        echo "✅ Last full successful update was $DIFF_DAYS days ago — within 30-day compliance."
    else
        echo "⚠️ Last update was $DIFF_DAYS days ago — applying updates now."
        UPDATE_NEEDED=true
    fi
else
    echo "⚠️ No previous update found — applying updates now."
    UPDATE_NEEDED=true
fi

# Check for available updates
AVAILABLE_UPDATES=$(/usr/bin/sudo /usr/sbin/softwareupdate -l 2>&1 | grep -i "Label:")
if [ -n "$AVAILABLE_UPDATES" ]; then
    echo "⚠️ Found available software updates:"
    echo "$AVAILABLE_UPDATES"
    UPDATE_NEEDED=true
else
    echo "✅ No updates available."
fi

# Apply updates if needed
if [ "$UPDATE_NEEDED" = true ]; then
    echo "⚡ Installing all available updates..."
    # Accept license automatically if needed
    /usr/bin/sudo /usr/sbin/softwareupdate -i -a --agree-to-license

    # Check if any update requires restart
    RESTART_REQUIRED=$(/usr/bin/sudo /usr/sbin/softwareupdate -l | grep -i "restart" || true)
    if [ -n "$RESTART_REQUIRED" ]; then
        echo "⚠️ One or more updates require restart. Restarting system..."
        /usr/bin/sudo /usr/sbin/softwareupdate -i -a -R --agree-to-license
    fi
    echo "✅ All software updates applied."
else
    echo "✅ System is up to date — no action needed."
fi