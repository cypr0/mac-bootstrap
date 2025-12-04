#!/bin/bash
echo "📌 Running 6.3.9_safari_popup_block_check.sh (Category: 6_user_applications)..."

# Preferred policy:
# 1 = Block and Notify, 2 = Block
PREFERRED_POPUP_POLICY=1

user_homes=$(ls -1 /Users | grep -vE "Shared|Guest")

for user in $user_homes; do
    plist="/Users/$user/Library/Containers/com.apple.Safari/Data/Library/Preferences/com.apple.Safari.plist"
    
    if [[ -f "$plist" ]]; then
        popup_policy=$(/usr/bin/defaults read "$plist" WebKitPreferences.popUpPolicy 2>/dev/null || echo "Not Set")

        case "$popup_policy" in
            0)
                echo "⚠️ $user: Pop-up windows are ALLOWED (value: 0). Changing to Block and Notify..."
                /usr/bin/sudo -u "$user" /usr/bin/defaults write "$plist" WebKitPreferences.popUpPolicy -int "$PREFERRED_POPUP_POLICY"
                echo "✅ $user: Pop-up windows set to Block and Notify."
                ;;
            1)
                echo "✅ $user: Pop-up windows already set to Block and Notify."
                ;;
            2)
                echo "✅ $user: Pop-up windows already set to Block."
                ;;
            "Not Set")
                echo "ℹ️ $user: Safari preferences not set. Safari may not have been opened yet."
                ;;
            *)
                echo "⚠️ $user: Unknown pop-up policy value ($popup_policy). Setting to Block and Notify..."
                /usr/bin/sudo -u "$user" /usr/bin/defaults write "$plist" WebKitPreferences.popUpPolicy -int "$PREFERRED_POPUP_POLICY"
                echo "✅ $user: Pop-up windows set to Block and Notify."
                ;;
        esac
    else
        echo "ℹ️ $user: Safari plist not found. Safari may not have been opened yet."
    fi
done

echo "✅ Finished 6.3.9_safari_popup_block_check.sh"