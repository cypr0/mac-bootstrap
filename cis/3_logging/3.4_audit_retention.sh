#!/usr/bin/env bash
# CIS macOS 15.0 - 3.4 Ensure Security Auditing Retention Is Enabled

set -e

echo "📌 Running 3.4_audit_retention.sh (Category: 3_logging)..."

AUDIT_FILE="/etc/security/audit_control"
REQUIRED_RETENTION="expire-after:60d"

# Backup original file
if [ -f "$AUDIT_FILE" ]; then
    /usr/bin/sudo cp "$AUDIT_FILE" "${AUDIT_FILE}.bak"
fi

# Audit current setting
CURRENT_RETENTION=$(/usr/bin/sudo grep -i "^expire-after" "$AUDIT_FILE" || echo "")

if [[ "$CURRENT_RETENTION" == "$REQUIRED_RETENTION" || "$CURRENT_RETENTION" =~ expire-after:[0-9]+d|[0-9]+G ]]; then
    echo "✅ Security auditing retention is compliant ($CURRENT_RETENTION)."
else
    echo "⚠️ Security auditing retention is not compliant. Attempting remediation..."

    if /usr/bin/sudo grep -q "^expire-after" "$AUDIT_FILE"; then
        /usr/bin/sudo sed -i '' "s/^expire-after:.*/$REQUIRED_RETENTION/" "$AUDIT_FILE"
    else
        /usr/bin/sudo sh -c "echo '$REQUIRED_RETENTION' >> $AUDIT_FILE"
    fi

    echo "✅ Remediation complete. Set retention to $REQUIRED_RETENTION."
fi

echo "✅ Finished 3.4_audit_retention.sh"