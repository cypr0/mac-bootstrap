#!/usr/bin/env bash
# CIS macOS 15.0 - 5.1.3 Ensure Apple Mobile File Integrity (AMFI) Is Enabled
# Category: 5_user_accounts
# Level: 1
set -e

echo "📌 Running 5.1.3_amfi_check.sh (Category: 5_user_accounts)..."
echo "🔍 Auditing Apple Mobile File Integrity (AMFI) status via NVRAM..."

# Helper to run nvram with sudo and capture output safely
NV_OUTPUT=$(/usr/sbin/nvram -p 2>/dev/null || true)

# Check for explicit AMFI bypass flag
if echo "$NV_OUTPUT" | /usr/bin/grep -q "amfi_get_out_of_my_way=1"; then
    echo "⚠️ AMFI bypass flag found in NVRAM (amfi_get_out_of_my_way=1)."
    echo "ℹ️ Attempting remediation: clearing boot-args (this will remove custom boot arguments)."

    # Backup current nvram boot-args to a temp file (for review)
    CURRENT_BOOTARGS=$(/usr/sbin/nvram boot-args 2>/dev/null || echo "")
    BACKUP_FILE="/tmp/boot-args-backup-$(date +%Y%m%d%H%M%S).txt"
    echo "Current boot-args: $CURRENT_BOOTARGS" > "$BACKUP_FILE"
    echo "Backup of current boot-args saved to: $BACKUP_FILE"

    # Attempt remediation: clear boot-args
    if /usr/bin/sudo /usr/sbin/nvram boot-args=""; then
        sleep 1
        # Verify remediation
        NEW_NV_OUTPUT=$(/usr/sbin/nvram -p 2>/dev/null || true)
        if echo "$NEW_NV_OUTPUT" | /usr/bin/grep -q "amfi_get_out_of_my_way=1"; then
            echo "❌ Failed to remove AMFI bypass flag from NVRAM. Manual investigation required."
            echo "ℹ️ Boot args may be protected by firmware/SIP or other controls."
            exit 1
        else
            echo "✅ AMFI bypass flag removed (boot-args cleared)."
            echo "ℹ️ A reboot may be required for changes to take effect."
        fi
    else
        echo "❌ Failed to modify NVRAM (permission denied or protected). Manual remediation required."
        exit 1
    fi
else
    # No bypass flag present — report AMFI appears enabled from nvram perspective
    echo "✅ No AMFI bypass flag found in NVRAM (amfi_get_out_of_my_way not set)."
    echo "ℹ️ Note: AMFI can still be effectively disabled by other mechanisms; verify SIP status as well."
fi

# Recommend cross-checking SIP status
SIP_STATUS=$(/usr/bin/csrutil status 2>/dev/null || echo "unknown")
if echo "$SIP_STATUS" | /usr/bin/grep -iq "enabled"; then
    echo "✅ SIP status: enabled."
else
    echo "⚠️ SIP status: $SIP_STATUS"
    echo "ℹ️ If SIP is disabled, AMFI protections may be weakened even if the NVRAM flag was absent."
fi

echo "✅ Finished 5.1.3_amfi_check.sh"