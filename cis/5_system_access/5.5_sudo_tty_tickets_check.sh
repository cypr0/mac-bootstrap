#!/bin/bash
# 5.5 Ensure a Separate Timestamp Is Enabled for Each User/tty (Automated)
# Category: 5_user_accounts
# Level: 1

echo "📌 Running 5.5_sudo_tty_tickets_check.sh (Category: 5_user_accounts)..."

# Check current sudo timestamp type
tty_tickets=$(/usr/bin/sudo /usr/bin/sudo -V 2>/dev/null | /usr/bin/grep -c "Type of authentication timestamp record: tty")

if [[ "$tty_tickets" -eq 1 ]]; then
    /bin/echo "✅ Sudo timestamp type is correctly set to tty."
else
    /bin/echo "⚠️ Sudo timestamp type is not tty. Will attempt to fix..."

    # Ensure /etc/sudoers.d exists and has correct ownership
    if [[ ! -d "/etc/sudoers.d" ]]; then
        /usr/bin/sudo /bin/mkdir -p /etc/sudoers.d
        /usr/bin/sudo /usr/sbin/chown root:wheel /etc/sudoers.d
        /usr/bin/sudo /bin/chmod 755 /etc/sudoers.d
        /bin/echo "✅ /etc/sudoers.d created with correct ownership and permissions."
    else
        # Correct ownership and permissions if needed
        owner_group=$(/usr/bin/stat -f "%Su %Sg" /etc/sudoers.d)
        if [[ "$owner_group" != "root wheel" ]]; then
            /usr/bin/sudo /usr/sbin/chown -R root:wheel /etc/sudoers.d
            /usr/bin/sudo /bin/chmod 755 /etc/sudoers.d
            /bin/echo "✅ Ownership and permissions of /etc/sudoers.d corrected."
        else
            /bin/echo "✅ /etc/sudoers.d ownership is already correct."
        fi
    fi

    # Create or update a config file to set tty_tickets
    config_file="/etc/sudoers.d/10_cissudoconfiguration"
    if [[ ! -f "$config_file" ]]; then
        /bin/echo "Defaults timestamp_type=tty" | /usr/bin/sudo /usr/bin/tee "$config_file" > /dev/null
        /usr/bin/sudo /bin/chmod 440 "$config_file"
        /bin/echo "✅ Sudo config file created at $config_file with correct permissions."
    else
        # Update existing file if line not present
        if ! /usr/bin/grep -q "^Defaults timestamp_type=tty" "$config_file"; then
            /bin/echo "Defaults timestamp_type=tty" | /usr/bin/sudo /usr/bin/tee -a "$config_file" > /dev/null
            /bin/echo "✅ Added 'Defaults timestamp_type=tty' to existing config file."
        else
            /bin/echo "ℹ️ Config file already contains 'Defaults timestamp_type=tty'."
        fi
    fi

    # Validate syntax
    /usr/bin/sudo /usr/sbin/visudo -cf "$config_file" >/dev/null 2>&1
    if [[ $? -eq 0 ]]; then
        /bin/echo "✅ Sudo syntax is valid."
    else
        /bin/echo "⚠️ Sudo syntax check failed. Please check $config_file manually."
    fi
fi

echo "✅ Finished 5.5_sudo_tty_tickets_check.sh"