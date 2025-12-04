#!/usr/bin/env bash
# CIS macOS 15.0 - Audit Lockdown Mode (Manual)

set -e

echo "📌 Running 2.6.7_audit_lockdown_mode.sh (Category: 2_system_settings)..."
echo "🔍 Auditing Lockdown Mode for user '$USER'..."

# Prüfen, ob Lockdown Mode für den aktuellen Benutzer aktiviert ist
LOCKDOWN_STATUS=$(/usr/bin/sudo -u "$USER" /usr/bin/defaults read "$HOME/Library/Preferences/.GlobalPreferences.plist" LDMGlobalEnabled 2>/dev/null || echo "not set")

case "$LOCKDOWN_STATUS" in
    1)
        echo "✅ Lockdown Mode is enabled for user '$USER'."
        ;;
    0)
        echo "⚠️ Lockdown Mode is disabled for user '$USER'."
        ;;
    not\ set)
        echo "ℹ️ Lockdown Mode has never been enabled for user '$USER'."
        ;;
    *)
        echo "⚠️ Unable to determine Lockdown Mode status for user '$USER'."
        ;;
esac

echo "ℹ️ To change Lockdown Mode, open System Settings -> Privacy & Security -> Lockdown Mode."
echo "✅ Finished 2.6.7_audit_lockdown_mode.sh"