#!/usr/bin/env bash
# CIS macOS 15.0 - 2.17.1 Audit Internet Accounts for Authorized Use (Manual)

set -e

echo "📌 Running 2.17.1_internet_accounts.sh (Category: 2_system_settings)..."
echo "🔍 Internet Accounts audit is manual."

echo "ℹ️ Please perform the following steps to audit Internet Accounts:"
echo "   1. Open System Settings"
echo "   2. Select Internet Accounts"
echo "   3. Verify that all accounts are configured according to your organization's requirements"
echo "      - Remove any unauthorized accounts"
echo "      - Ensure sync options for each account are compliant with policy"
echo "      - Add any required accounts as needed"

echo "ℹ️ Remediation (manual if needed):"
echo "   1. Open System Settings → Internet Accounts"
echo "   2. For each account, select the account and verify sync options"
echo "   3. Delete unauthorized accounts"
echo "   4. Add authorized accounts if missing"

echo "⚠️ Manual verification required. This script does not make changes automatically."

echo "✅ Finished 2.17.1_internet_accounts.sh"