#!/usr/bin/env bash
# CIS macOS 15.0 - Ensure Sleep and Display Sleep Is Enabled on Apple Silicon Devices

set -e

echo "📌 Running 2.10.1.2_sleep_display_sleep.sh (Category: 2_system_settings)..."

# Check if device is a MacBook
MODEL=$(/usr/sbin/system_profiler SPHardwareDataType | /usr/bin/grep -i "MacBook" || echo "")
if [ -z "$MODEL" ]; then
    echo "ℹ️ Device is not a MacBook. Skipping sleep and display sleep audit."
    exit 0
fi

# Check if CPU is Apple Silicon
CPU_BRAND=$(/usr/sbin/sysctl -n machdep.cpu.brand_string)
if [[ "$CPU_BRAND" != *"Apple"* ]]; then
    echo "ℹ️ Device is not Apple Silicon. Skipping sleep and display sleep audit."
    exit 0
fi

echo "🔍 Auditing current sleep and display sleep settings..."

# Get current battery sleep and display sleep values
SLEEP_CURRENT=$(/usr/bin/pmset -b -g | /usr/bin/grep "^ sleep" | awk '{print $2}')
DISPLAY_SLEEP_CURRENT=$(/usr/bin/pmset -b -g | /usr/bin/grep "displaysleep" | awk '{print $2}')

echo "ℹ️ Current sleep: $SLEEP_CURRENT minutes"
echo "ℹ️ Current display sleep: $DISPLAY_SLEEP_CURRENT minutes"

# Desired values
SLEEP_DESIRED=15
DISPLAY_SLEEP_DESIRED=10

CHANGES=0

# Check and apply sleep setting
if [ "$SLEEP_CURRENT" -gt "$SLEEP_DESIRED" ]; then
    echo "⚠️ Sleep is greater than $SLEEP_DESIRED minutes. Applying setting..."
    /usr/bin/sudo /usr/bin/pmset -a sleep $SLEEP_DESIRED
    CHANGES=$((CHANGES+1))
else
    echo "✅ Sleep is compliant."
fi

# Check and apply display sleep setting
if [ "$DISPLAY_SLEEP_CURRENT" -gt "$DISPLAY_SLEEP_DESIRED" ] || [ "$DISPLAY_SLEEP_CURRENT" -gt "$SLEEP_DESIRED" ]; then
    echo "⚠️ Display sleep is greater than $DISPLAY_SLEEP_DESIRED or greater than sleep time. Applying setting..."
    /usr/bin/sudo /usr/bin/pmset -a displaysleep $DISPLAY_SLEEP_DESIRED
    CHANGES=$((CHANGES+1))
else
    echo "✅ Display sleep is compliant."
fi

if [ "$CHANGES" -eq 0 ]; then
    echo "✅ No changes required. Sleep and display sleep are compliant."
else
    echo "✅ Sleep and/or display sleep settings updated."
fi

echo "✅ Finished 2.10.1.2_sleep_display_sleep.sh"