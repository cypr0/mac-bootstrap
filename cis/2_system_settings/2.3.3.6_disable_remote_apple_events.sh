#!/usr/bin/env bash
# CIS L1 macOS 15.0 - Ensure Remote Apple Events Is Disabled (Automated)

set -e

echo "🔍 Checking if Remote Apple Events is enabled..."

# Check current Remote Apple Events status
RAE_STATUS=$(/usr/sbin/systemsetup -getremoteappleevents | awk '{print $4}')

if [ "$RAE_STATUS" = "On" ]; then
    echo "⚠️ Remote Apple Events is currently enabled. Disabling..."
    
    # Disable Remote Apple Events
    sudo /usr/sbin/systemsetup -setremoteappleevents off
    
    echo "✅ Remote Apple Events has been disabled."
else
    echo "✅ Remote Apple Events is already disabled."
fi