#!/usr/bin/env bash
# CIS L2 macOS 15.0 - Ensure Computer Name Does Not Contain PII

set -e

# Read current computer name
CURRENT_NAME=$(scutil --get ComputerName)
echo "🔍 Current computer name: $CURRENT_NAME"

# Basic PII check (simple examples: digits, full names, etc.)
if [[ "$CURRENT_NAME" =~ [0-9] ]] || [[ "$CURRENT_NAME" =~ [A-Z][a-z]+[[:space:]][A-Z][a-z]+ ]]; then
    echo "⚠️ Current computer name may contain PII or sensitive information."
    
    # Ask user for new name
    read -rp "Please enter a new, safe computer name: " NEW_NAME
    
    if [ -n "$NEW_NAME" ]; then
        echo "⚙️ Setting new computer name to: $NEW_NAME"
        sudo scutil --set ComputerName "$NEW_NAME"
        sudo scutil --set LocalHostName "$NEW_NAME"
        sudo scutil --set HostName "$NEW_NAME"
        echo "✅ Computer name updated."
    else
        echo "❌ No new name provided. Keeping existing name."
    fi
else
    echo "✅ Computer name appears safe: $CURRENT_NAME"
fi