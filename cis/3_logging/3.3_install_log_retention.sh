#!/usr/bin/env bash
# CIS macOS 15.0 - 3.3 Ensure install.log Is Retained for 365 or More Days and No Maximum Size

set -e

echo "📌 Running 3.3_install_log_retention.sh (Category: 3_logging)..."

ASL_FILE="/etc/asl/com.apple.install"
REQUIRED_TTL=365

# Backup original file
if [ -f "$ASL_FILE" ]; then
    /usr/bin/sudo cp "$ASL_FILE" "${ASL_FILE}.bak"
fi

# Audit current settings
CURRENT_TTL=$(/usr/bin/sudo grep -i "ttl" "$ASL_FILE" | awk -F'=' '{print $2}' || echo "0")
ALL_MAX=$(/usr/bin/sudo grep -i "all_max=" "$ASL_FILE" || echo "")

if [ "$CURRENT_TTL" -ge "$REQUIRED_TTL" ] && [ -z "$ALL_MAX" ]; then
    echo "✅ install.log retention is compliant (ttl=$CURRENT_TTL, no all_max)."
else
    echo "⚠️ install.log retention is not compliant. Attempting remediation..."

    # Remove all_max if present
    /usr/bin/sudo sed -i '' '/all_max=/d' "$ASL_FILE"

    # Update or add ttl
    if /usr/bin/sudo grep -iq "ttl=" "$ASL_FILE"; then
        /usr/bin/sudo sed -i '' "s/ttl=.*/ttl=$REQUIRED_TTL/" "$ASL_FILE"
    else
        /usr/bin/sudo sh -c "echo 'ttl=$REQUIRED_TTL' >> $ASL_FILE"
    fi

    echo "✅ Remediation complete. TTL set to $REQUIRED_TTL and all_max removed."
fi

echo "✅ Finished 3.3_install_log_retention.sh"