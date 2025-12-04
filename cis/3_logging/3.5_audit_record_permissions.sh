#!/usr/bin/env bash
# CIS macOS 15.0 - 3.5 Ensure Access to Audit Records Is Controlled

set -e

echo "📌 Running 3.5_audit_record_permissions.sh (Category: 3_logging)..."
echo "🔍 Checking audit record permissions..."

# Bestimme das Audit-Verzeichnis aus audit_control
AUDIT_DIR=$(sudo grep '^dir' /etc/security/audit_control 2>/dev/null | awk -F: '{print $2}')

# Setze root:wheel Ownership und 440 Permissions für audit_control
if [ -f /etc/security/audit_control ]; then
    sudo chown root:wheel /etc/security/audit_control
    sudo chmod 440 /etc/security/audit_control
fi

# Setze root:wheel Ownership und 440 Permissions für Audit-Verzeichnis
if [ -d "$AUDIT_DIR" ]; then
    sudo chown -R root:wheel "$AUDIT_DIR"
    sudo chmod -R 440 "$AUDIT_DIR"
fi

echo "✅ Audit record access control set to root:wheel with 440 permissions."
echo "✅ Finished 3.5_audit_record_permissions.sh"