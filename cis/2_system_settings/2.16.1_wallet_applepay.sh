#!/usr/bin/env bash
# CIS macOS 15.0 - 2.16.1 Ensure Wallet & Apple Pay Settings (Manual)

set -e

echo "📌 Running 2.16.1_wallet_applepay.sh (Category: 2_system_settings)..."
echo "🔍 Wallet & Apple Pay audit is manual."

echo "ℹ️ Please perform the following steps to audit Wallet & Apple Pay settings:"
echo "   1. Open System Settings"
echo "   2. Select Wallet & Apple Pay"
echo "   3. Verify the settings match your organization's requirements"
echo "      - For example, Apple Pay disabled on managed devices, only approved cards allowed"

echo "ℹ️ Remediation (manual if needed):"
echo "   1. Open System Settings → Wallet & Apple Pay"
echo "   2. Adjust settings to comply with organizational policy"

echo "⚠️ Manual verification required. This script does not make changes automatically."

echo "✅ Finished 2.16.1_wallet_applepay.sh"