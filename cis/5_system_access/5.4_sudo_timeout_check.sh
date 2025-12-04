#!/bin/bash
# 5.4 Ensure the Sudo Timeout Period Is Set to Zero (Automated)
# Category: 5_user_accounts
# Level: 1

# Use shell built-in echo and robust paths

echo "📌 Running 5.4_sudo_timeout_check.sh (Category: 5_system_access)..."

# Check current sudo timeout
sudo_timeout=$(sudo sudo -V 2>/dev/null | grep -c "Authentication timestamp timeout: 0.0 minutes")

if [[ "$sudo_timeout" -eq 1 ]]; then
    echo "✅ Sudo timeout is correctly set to 0 minutes."
else
    echo "⚠️ Sudo timeout is not 0. Will attempt to fix..."

    # Ensure /etc/sudoers.d exists and has correct ownership
    if [[ ! -d "/etc/sudoers.d" ]]; then
        sudo mkdir -p /etc/sudoers.d
        sudo chown root:wheel /etc/sudoers.d
        sudo chmod 755 /etc/sudoers.d
        echo "✅ /etc/sudoers.d created with correct ownership and permissions."
    else
        # Correct ownership and permissions if needed
        owner_group=$(stat -f "%Su %Sg" /etc/sudoers.d)
        if [[ "$owner_group" != "root wheel" ]]; then
            sudo chown -R root:wheel /etc/sudoers.d
            sudo chmod 755 /etc/sudoers.d
            echo "✅ Ownership and permissions of /etc/sudoers.d corrected."
        else
            echo "✅ /etc/sudoers.d ownership is already correct."
        fi
    fi

    # Create a config file to set timeout to 0
    config_file="/etc/sudoers.d/10_cissudoconfiguration"
    if [[ ! -f "$config_file" ]]; then
        echo "Defaults timestamp_timeout=0" | sudo tee "$config_file" > /dev/null
        sudo chmod 440 "$config_file"
        echo "✅ Sudo config file created at $config_file with correct permissions."
    else
        echo "ℹ️ Sudo config file already exists. Ensure it contains 'Defaults timestamp_timeout=0'."
    fi

    # Validate syntax
    sudo visudo -cf "$config_file" >/dev/null 2>&1
    if [[ $? -eq 0 ]]; then
        echo "✅ Sudo syntax is valid."
    else
        echo "⚠️ Sudo syntax check failed. Please check $config_file manually."
    fi
fi

echo "✅ Finished 5.4_sudo_timeout_check.sh"