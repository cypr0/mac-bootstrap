#!/usr/bin/env bash
# CIS L1 macOS 15.0 - Ensure Remote Login (SSH) Is Disabled (Automated)

set -e

echo "🔍 Checking if Remote Login (SSH) is enabled..."

# Check current Remote Login status
REMOTE_LOGIN_STATUS=$(/usr/sbin/systemsetup -getremotelogin | awk '{print $3}')

if [ "$REMOTE_LOGIN_STATUS" = "On" ]; then
    echo "⚠️ Remote Login is currently enabled. Disabling..."
    
    # Disable Remote Login automatically
    yes | sudo /usr/sbin/systemsetup -setremotelogin off
    
    echo "✅ Remote Login has been disabled."
else
    echo "✅ Remote Login is already disabled."
fi