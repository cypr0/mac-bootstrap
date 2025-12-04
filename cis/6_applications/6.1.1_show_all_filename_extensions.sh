#!/usr/bin/env bash
# CIS macOS 15.0 - Ensure Show All Filename Extensions Setting is Enabled
# Category: 6_user_settings
# Level: 1

echo "📌 Running 6.1.1_show_all_filename_extensions.sh (Category: 6_user_settings)..."
echo "🔍 Finding local user accounts (UID >= 501)..."

# Find local human users
users=$(dscl . -list /Users UniqueID 2>/dev/null | awk '$2 >= 501 {print $1}' | while read -r u; do
    homedir=$(dscl . -read /Users/"$u" NFSHomeDirectory 2>/dev/null | grep -Eo '/.*' || true)
    [ -z "$homedir" ] && homedir="/Users/$u"
    [ -d "$homedir" ] && printf '%s\n' "$u"
done)

if [ -z "$users" ]; then
    echo "ℹ️ No local users with home directories found. Nothing to do."
    echo "✅ Finished 6.1.1_show_all_filename_extensions.sh"
    exit 0
fi

echo "ℹ️ Found users:"
printf '%s\n' "$users"

# Iterate over users
while IFS= read -r user; do
    homedir=$(dscl . -read /Users/"$user" NFSHomeDirectory 2>/dev/null | grep -Eo '/.*' || true)
    [ -z "$homedir" ] && homedir="/Users/$user"
    plist="$homedir/Library/Preferences/.GlobalPreferences.plist"

    echo "🔍 Checking AppleShowAllExtensions for user '$user'..."
    current=$(/usr/bin/sudo -u "$user" defaults read "$plist" AppleShowAllExtensions 2>/dev/null || true)

    if [ "$current" = "1" ] || [ "$current" = "true" ]; then
        echo "✅ User '$user': AppleShowAllExtensions is already enabled."
        continue
    fi

    echo "⚠️ User '$user': AppleShowAllExtensions not enabled. Applying setting..."
    [ ! -d "$homedir/Library/Preferences" ] && /usr/bin/sudo /bin/mkdir -p "$homedir/Library/Preferences"
    /usr/bin/sudo -u "$user" defaults write "$plist" AppleShowAllExtensions -bool true
    /usr/bin/sudo /usr/sbin/chown "$user":staff "$plist" 2>/dev/null

    # Restart Finder for immediate effect (if user logged in)
    pkill -x -u "$user" Finder >/dev/null 2>&1 || true
    sleep 1
    echo "✅ Applied and attempted to restart Finder for user '$user'."
done <<< "$users"

echo "✅ Finished 6.1.1_show_all_filename_extensions.sh"