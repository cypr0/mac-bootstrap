#!/bin/bash
# 5.11 Ensure Logging Is Enabled for Sudo (Automated)
# Category: 5_system_access
# Level: 1

echo "📌 Running 5.11_sudo_logging_check.sh (Category: 5_system_access)..."

# Check if sudo logging is enabled
sudo_logging=$(/usr/bin/sudo /usr/bin/sudo -V 2>/dev/null | /usr/bin/grep -c "Log when a command is allowed by sudoers")

if [[ "$sudo_logging" -eq 1 ]]; then
    echo "✅ Sudo logging is enabled."
else
    echo "⚠️ Sudo logging is not enabled. Attempting to remediate..."

    # Ensure /etc/sudoers.d exists and has correct ownership
    if [[ ! -d "/etc/sudoers.d" ]]; then
        /usr/bin/sudo /bin/mkdir -p /etc/sudoers.d
        /usr/bin/sudo /usr/sbin/chown root:wheel /etc/sudoers.d
        /usr/bin/sudo /bin/chmod 755 /etc/sudoers.d
        echo "✅ /etc/sudoers.d created with correct ownership and permissions."
    else
        owner_group=$(/usr/bin/stat -f "%Su %Sg" /etc/sudoers.d)
        if [[ "$owner_group" != "root wheel" ]]; then
            /usr/bin/sudo /usr/sbin/chown -R root:wheel /etc/sudoers.d
            /usr/bin/sudo /bin/chmod 755 /etc/sudoers.d
            echo "✅ Ownership and permissions of /etc/sudoers.d corrected."
        fi
    fi

    # Create or update configuration file
    config_file="/etc/sudoers.d/10_cissudoconfiguration"
    if [[ ! -f "$config_file" ]]; then
        echo "Defaults log_allowed" | /usr/bin/sudo /usr/bin/tee "$config_file" > /dev/null
        /usr/bin/sudo /bin/chmod 440 "$config_file"
        echo "✅ Sudo config file created with logging enabled."
    else
        if ! /usr/bin/grep -q "Defaults log_allowed" "$config_file"; then
            echo "Defaults log_allowed" | /usr/bin/sudo /usr/bin/tee -a "$config_file" > /dev/null
            echo "✅ Added 'Defaults log_allowed' to existing config file."
        else
            echo "✅ 'Defaults log_allowed' already present in config file."
        fi
    fi

    # Validate syntax
    /usr/bin/sudo /usr/sbin/visudo -cf "$config_file" >/dev/null 2>&1
    if [[ $? -eq 0 ]]; then
        echo "✅ Sudo syntax is valid."
    else
        echo "⚠️ Sudo syntax check failed. Please check $config_file manually."
    fi
fi

echo "✅ Finished 5.11_sudo_logging_check.sh"