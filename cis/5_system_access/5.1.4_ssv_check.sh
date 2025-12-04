#!/usr/bin/env bash
# CIS macOS 15.0 - 5.1.4 Ensure Signed System Volume (SSV) Is Enabled
# Category: 5_user_accounts
# Level: 1
set -e

echo "📌 Running 5.1.4_ssv_check.sh (Category: 5_system_access)..."
echo "🔍 Checking Signed System Volume (SSV) status..."

# Check SSV status
SSV_STATUS=$(/usr/bin/sudo /usr/bin/csrutil authenticated-root status 2>/dev/null || echo "unknown")

if echo "$SSV_STATUS" | /usr/bin/grep -iq "enabled"; then
    echo "✅ Signed System Volume (SSV) is enabled."
else
    echo "⚠️ Signed System Volume (SSV) is not enabled."
    echo "ℹ️ This may indicate system compromise or modification."
    echo "ℹ️ Recommended remediation: back up files and perform a clean macOS installation."
fi

echo "✅ Finished 5.1.4_ssv_check.sh"