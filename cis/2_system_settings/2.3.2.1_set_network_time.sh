#!/usr/bin/env bash
# CIS L1 macOS 15.0 - Ensure Set Time and Date Automatically is Enabled (Automated)
# Using Apple NTP server for stable macOS behavior

set -e

TIME_SERVER="time.apple.com"

echo "🔍 Checking Network Time settings..."

# Check if network time is enabled
NETWORK_TIME_ENABLED=$(/usr/sbin/systemsetup -getusingnetworktime | awk '{print $3}')
CURRENT_SERVER=$(/usr/sbin/systemsetup -getnetworktimeserver | awk '{print $4}')

if [ "$NETWORK_TIME_ENABLED" = "On" ] && [ "$CURRENT_SERVER" = "$TIME_SERVER" ]; then
    echo "✅ Network Time is already enabled and using $TIME_SERVER."
else
    echo "⚠️ Network Time not properly configured. Correcting..."
    
    # Set the Apple NTP server (reliable on macOS 15+)
    sudo /usr/sbin/systemsetup -setnetworktimeserver "$TIME_SERVER"
    
    # Enable network time
    sudo /usr/sbin/systemsetup -setusingnetworktime on
    
    echo "✅ Network Time configured to use $TIME_SERVER."
fi