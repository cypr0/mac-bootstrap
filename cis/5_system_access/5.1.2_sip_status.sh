#!/usr/bin/env bash
# CIS macOS 15.0 - 5.1.2 Ensure System Integrity Protection (SIP) Is Enabled

set -e

echo "📌 Running 5.1.2_sip_status.sh (Category: 5_user_accounts)..."
echo "🔍 Checking System Integrity Protection (SIP) status..."

# Prüfen des SIP-Status
SIP_STATUS=$(/usr/bin/csrutil status 2>/dev/null)

if echo "$SIP_STATUS" | grep -iq "enabled"; then
    echo "✅ System Integrity Protection is enabled."
else
    echo "⚠️ System Integrity Protection is NOT enabled."
    echo "ℹ️ Manual remediation required: Reboot into Recovery OS and run:"
    echo "# csrutil enable"
    echo "Then restart the Mac for changes to take effect."
fi

echo "✅ Finished 5.1.2_sip_status.sh"