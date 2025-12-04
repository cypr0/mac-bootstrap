#!/usr/bin/env bash
# CIS macOS 15.0 - Ensure Power Nap Is Disabled for Intel Macs

set -e

echo "📌 Running 2.10.2_disable_powernap.sh (Category: 2_system_settings)..."

# Prüfen, ob das Gerät ein Intel-Mac ist
CPU_BRAND=$(/usr/sbin/sysctl -n machdep.cpu.brand_string 2>/dev/null || echo "")

if [[ "$CPU_BRAND" != *"Intel"* ]]; then
    echo "ℹ️ Device is not an Intel Mac. Skipping Power Nap audit."
    return 0 2>/dev/null || exit 0
fi

# Audit Power Nap Status
POWERNAP_BATTERY=$(/usr/bin/pmset -g custom | /usr/bin/grep -c "^\sbattpowernap\s*1" || echo "0")
POWERNAP_AC=$(/usr/bin/pmset -g custom | /usr/bin/grep -c "^\spowernap\s*1" || echo "0")

if [[ "$POWERNAP_BATTERY" -eq 0 && "$POWERNAP_AC" -eq 0 ]]; then
    echo "✅ Power Nap is already disabled for both AC and battery."
else
    echo "⚠️ Power Nap is enabled. Disabling now..."
    /usr/bin/sudo /usr/bin/pmset -a powernap 0
    echo "✅ Power Nap has been disabled."
fi

echo "✅ Finished 2.10.2_disable_powernap.sh"