#!/bin/bash
# 5.9 Ensure the Guest Home Folder Does Not Exist (Automated)
# Category: 5_user_accounts
# Level: 1

echo "📌 Running 5.9_remove_guest_home.sh (Category: 5_user_accounts)..."

guest_home="/Users/Guest"

# Use /bin/test to avoid missing command
if /bin/test -d "$guest_home"; then
    echo "⚠️ Guest home folder exists at $guest_home. Attempting removal..."
    /usr/bin/sudo /bin/rm -rf "$guest_home"
    if /bin/test ! -d "$guest_home"; then
        echo "✅ Guest home folder successfully removed."
    else
        echo "❌ Failed to remove Guest home folder. Manual intervention required."
    fi
else
    echo "✅ Guest home folder does not exist. No action required."
fi

echo "✅ Finished 5.9_remove_guest_home.sh"