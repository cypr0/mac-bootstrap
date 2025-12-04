#!/usr/bin/env bash
# CIS macOS 15.0 - 3.2 Ensure Security Auditing Flags for User-Attributable Events Are Configured (Automated)

set -e

echo "📌 Running 3.2_audit_flags.sh (Category: 3_auditing)..."
echo "🔍 Checking configured audit flags..."

AUDIT_FILE="/etc/security/audit_control"
REQUIRED_FLAGS="aa,ad,-ex,-fm,-fr,-fw,lo"

# Read current flags with sudo
CURRENT_FLAGS=$(/usr/bin/sudo grep -E "^flags:" "$AUDIT_FILE" | cut -d':' -f2 | tr -d ' ' || echo "")

if [[ "$CURRENT_FLAGS" == *"$REQUIRED_FLAGS"* ]]; then
    echo "✅ Required audit flags are already configured: $CURRENT_FLAGS"
else
    echo "⚠️ Audit flags are not fully configured. Current flags: $CURRENT_FLAGS"
    echo "ℹ️ Attempting remediation..."

    # Backup original audit_control file
    /usr/bin/sudo cp "$AUDIT_FILE" "${AUDIT_FILE}.bak"

    # Replace flags line with required flags
    /usr/bin/sudo sed -i '' -E "s/^flags:.*/flags:$REQUIRED_FLAGS/" "$AUDIT_FILE"

    # Verify changes
    UPDATED_FLAGS=$(/usr/bin/sudo grep -E "^flags:" "$AUDIT_FILE" | cut -d':' -f2 | tr -d ' ')
    if [[ "$UPDATED_FLAGS" == "$REQUIRED_FLAGS" ]]; then
        echo "✅ Audit flags successfully updated to: $UPDATED_FLAGS"
    else
        echo "❌ Failed to update audit flags. Manual intervention required."
    fi
fi

echo "✅ Finished 3.2_audit_flags.sh"