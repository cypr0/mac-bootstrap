#!/usr/bin/env bash
# CIS macOS 15.0 - 3.6 Audit Software Inventory (Manual)

set -e

echo "📌 Running 3.6_audit_software_inventory.sh (Category: 3_inventory)..."
echo "🔍 Gathering installed applications and installations..."

# Liste alle installierten Anwendungen auf
echo "ℹ️ Installed Applications (System & User):"
sudo /usr/sbin/system_profiler SPApplicationsDataType | grep -E "Location:|Version:|Obtained from:"

echo ""
echo "ℹ️ Installed Packages:"
pkgutil --pkgs

echo ""
echo "ℹ️ Manual audit required: Review the output and ensure no unauthorized software is installed."
echo "✅ Finished 3.6_audit_software_inventory.sh"