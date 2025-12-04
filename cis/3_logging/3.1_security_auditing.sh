#!/usr/bin/env bash
# CIS macOS 15.0 - 3.1 Ensure Security Auditing Is Enabled (Automated)

set -e

echo "📌 Running 3.1_security_auditing.sh (Category: 3_auditing)..."
echo "🔍 Checking if auditd is running..."

if /usr/bin/sudo /bin/launchctl list | /usr/bin/grep -q -i auditd; then
    echo "✅ Security auditing (auditd) is enabled and running."
else
    echo "⚠️ Security auditing (auditd) is not running. Attempting remediation..."
    
    echo "ℹ️ Loading auditd..."
    /usr/bin/sudo /bin/launchctl load -w /System/Library/LaunchDaemons/com.apple.auditd.plist
    
    echo "ℹ️ Copying default audit_control file..."
    /usr/bin/sudo /bin/cp /etc/security/audit_control.example /etc/security/audit_control

    # Verify remediation
    if /usr/bin/sudo /bin/launchctl list | /usr/bin/grep -q -i auditd; then
        echo "✅ Security auditing (auditd) has been enabled successfully."
    else
        echo "❌ Failed to enable security auditing. Manual intervention required."
    fi
fi

echo "✅ Finished 3.1_security_auditing.sh"