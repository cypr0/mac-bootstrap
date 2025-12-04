#!/usr/bin/env bash
# CIS L1 macOS 15.0 - Ensure the Time Service (timed) is Enabled
# Automated audit; remediation not possible on modern macOS

set -e

echo "🔍 Auditing timed service status..."

# On macOS 15+, 'timed' is managed by the system; we cannot reliably start it manually
TIMED_COUNT=$(launchctl print system/com.apple.timed 2>/dev/null || true)

if [ -n "$TIMED_COUNT" ]; then
    echo "✅ 'timed' service appears active (system-managed)."
else
    echo "⚠️ 'timed' service status could not be verified."
    echo "   CIS recommends a clean OS install if the service has been disabled."
fi