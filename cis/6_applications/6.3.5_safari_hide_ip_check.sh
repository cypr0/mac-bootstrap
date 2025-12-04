#!/bin/bash
echo "📌 Running 6.3.5_safari_hide_ip_check.sh (Category: 6_user_applications)..."

# Set your organization's preferred mode:
# 33422564 = Hide from Trackers Only
# 33422572 = Hide from Trackers and Websites
PREFERRED_MODE=33422564

user_homes=$(ls -1 /Users | grep -vE "Shared|Guest")

for user in $user_homes; do
    plist="/Users/$user/Library/Containers/com.apple.Safari/Data/Library/Preferences/com.apple.Safari.plist"
    
    if [[ -f "$plist" ]]; then
        ip_setting=$(/usr/bin/defaults read "$plist" WBSPrivacyProxyAvailabilityTraffic 2>/dev/null || echo "Not Set")

        case "$ip_setting" in
            33422560)
                echo "⚠️ $user: Hide IP from trackers is DISABLED (value: $ip_setting). Enabling..."
                /usr/bin/sudo -u "$user" /usr/bin/defaults write "$plist" WBSPrivacyProxyAvailabilityTraffic -int "$PREFERRED_MODE"
                echo "✅ $user: Hide IP Address enabled (value: $PREFERRED_MODE)."
                ;;
            33422564)
                echo "✅ $user: Hide IP Address is enabled for Trackers Only."
                ;;
            33422572)
                echo "✅ $user: Hide IP Address is enabled for Trackers and Websites."
                ;;
            "Not Set")
                echo "ℹ️ $user: Safari preference key not found. Safari may not have been opened yet."
                ;;
            *)
                echo "⚠️ $user: Unknown WBSPrivacyProxyAvailabilityTraffic value: $ip_setting. Setting to preferred mode..."
                /usr/bin/sudo -u "$user" /usr/bin/defaults write "$plist" WBSPrivacyProxyAvailabilityTraffic -int "$PREFERRED_MODE"
                echo "✅ $user: Hide IP Address corrected (value: $PREFERRED_MODE)."
                ;;
        esac
    else
        echo "ℹ️ $user: Safari plist not found. Safari may not have been opened yet."
    fi
done

echo "✅ Finished 6.3.5_safari_hide_ip_check.sh"