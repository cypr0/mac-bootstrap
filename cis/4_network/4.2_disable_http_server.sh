#!/usr/bin/env bash
# CIS macOS 15.0 - 4.2 Ensure HTTP Server Is Disabled

set -e

echo "📌 Running 4.2_disable_http_server.sh (Category: 4_network)..."
echo "🔍 Checking if HTTP server (Apache) is running..."

HTTPD_RUNNING=$(/bin/launchctl list | /usr/bin/grep -c "org.apache.httpd")

if [ "$HTTPD_RUNNING" -eq 0 ]; then
    echo "✅ HTTP server is not running."
else
    echo "⚠️ HTTP server is running. Attempting to stop..."
    sudo /usr/sbin/apachectl stop
    sudo /bin/launchctl unload -w /System/Library/LaunchDaemons/org.apache.httpd.plist
    echo "✅ HTTP server has been stopped and disabled."
fi

echo "✅ Finished 4.2_disable_http_server.sh"