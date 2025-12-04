#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'

echo "🔐 Starting CIS macOS Hardening..."

BASE_DIR="$(cd "$(dirname "$0")" && pwd)"

# Find all .sh scripts recursively, excluding cis_main.sh and sudo timeout script
SCRIPTS=()
while IFS= read -r SCRIPT_PATH; do
    SCRIPTS+=("$SCRIPT_PATH")
done < <(find "$BASE_DIR" -type f -name "*.sh" ! -name "cis_main.sh" ! -name "5.4_sudo_timeout_check.sh" | sort)

for SCRIPT in "${SCRIPTS[@]}"; do
    SCRIPT_NAME=$(basename "$SCRIPT")
    
    # Determine category (parent folder name or "root" if same level)
    CATEGORY=$(basename "$(dirname "$SCRIPT")")
    [[ "$CATEGORY" == "$(basename "$BASE_DIR")" ]] && CATEGORY="root"

    echo "📌 Running $SCRIPT_NAME (Category: $CATEGORY)..."

    # Ensure executable
    chmod +x "$SCRIPT"

    # Execute script safely, catch errors
    if ! source "$SCRIPT"; then
        echo "⚠️ Warning: $SCRIPT_NAME in $CATEGORY failed, continuing with next script..."
    else
        echo "✅ Finished $SCRIPT_NAME"
    fi
done

# ==============================
# Run sudo timeout script last
# ==============================
SUDO_TIMEOUT_SCRIPT="$BASE_DIR/5_system_access/5.4_sudo_timeout_check.sh"
if [[ -f "$SUDO_TIMEOUT_SCRIPT" ]]; then
    echo "📌 Running $SUDO_TIMEOUT_SCRIPT (Category: 5_user_accounts) at the end..."
    chmod +x "$SUDO_TIMEOUT_SCRIPT"
    if ! source "$SUDO_TIMEOUT_SCRIPT"; then
        echo "⚠️ Warning: $SUDO_TIMEOUT_SCRIPT failed. Manual intervention may be required."
    else
        echo "✅ Finished $SUDO_TIMEOUT_SCRIPT"
    fi
fi

echo "🎯 CIS macOS Hardening complete!"