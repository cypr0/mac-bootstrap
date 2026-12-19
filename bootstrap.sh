#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'

echo "🚀 Starting Mac bootstrap..."

readonly SUDOERS_FILE="/etc/sudoers.d/mac-bootstrap"
SUDOERS_CREATED=0

cleanup() {
    if [[ ${SUDOERS_CREATED:-0} -eq 1 && -f "$SUDOERS_FILE" ]]; then
        echo "🧹 Removing temporary sudoers entry..."
        sudo rm -f "$SUDOERS_FILE"
        echo "✅ Temporary sudoers removed."
        SUDOERS_CREATED=0
    fi
}

trap cleanup EXIT

# ==============================
# 1️⃣ Xcode Command Line Tools
# ==============================
if ! xcode-select -p &>/dev/null; then
  echo "📦 Installing Xcode Command Line Tools..."
  xcode-select --install
  until xcode-select -p &>/dev/null; do
    echo "⏳ Waiting for Xcode Command Line Tools..."
    sleep 5
  done
fi
echo "✅ Xcode Command Line Tools installed."

# ==============================
# 2️⃣ Homebrew
# ==============================
if ! command -v brew &>/dev/null; then
    echo "🍺 Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

if command -v brew &>/dev/null; then
    eval "$($(command -v /opt/homebrew/bin/brew || command -v /usr/local/bin/brew) shellenv)"
    echo "✅ Homebrew ready (prefix: ${HOMEBREW_PREFIX:-unknown})."
else
    echo "❌ Homebrew install failed. Exiting."
    exit 1
fi

# ==============================
# 3️⃣ Brewfile packages
# ==============================
if [[ -f "./Brewfile" ]]; then
    echo "📦 Installing Brewfile packages..."
    if ! brew bundle --file=./Brewfile; then
        echo "❌ Brew bundle failed. Check Brewfile syntax or network connectivity."
        exit 1
    fi
    echo "✅ Brewfile packages installed."
fi

# ==============================
# 4️⃣ Temporary sudoers for CIS scripts
# ==============================
echo "🔐 Creating temporary sudoers entry for CIS scripts..."
sudo tee "$SUDOERS_FILE" >/dev/null <<'EOF'
%admin ALL=(ALL) NOPASSWD: \
    /usr/sbin/softwareupdate, \
    /usr/bin/defaults, \
    /usr/sbin/systemsetup, \
    /usr/sbin/spctl, \
    /usr/bin/fdesetup, \
    /bin/launchctl, \
    /bin/systemsetup
EOF
sudo chmod 440 "$SUDOERS_FILE"
SUDOERS_CREATED=1
echo "✅ Temporary sudoers created."

# ==============================
# 5️⃣ CIS hardening scripts
# ==============================
CIS_SCRIPT="./cis/cis_main.sh"
if [[ -f "$CIS_SCRIPT" ]]; then
    echo "🔐 Running CIS hardening scripts..."
    sudo bash "$CIS_SCRIPT"
    echo "✅ CIS scripts executed."
else
    echo "⚠️ CIS main script not found. Skipping."
fi

# ==============================
# 6️⃣ Remove temporary sudoers
# ==============================
cleanup

# ==============================
# 7️⃣ Python via mise (latest available)
# ==============================
echo "🐍 Installing latest Python via mise..."
if ! mise plugins | grep -q "^python"; then
    echo "🔧 Adding Python plugin to mise..."
    mise plugin add python https://github.com/asdf-community/asdf-python.git || true
fi

AVAILABLE_PYTHON=$(mise list-all python 2>/dev/null | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' | sort -V || true)
if [[ -z "$AVAILABLE_PYTHON" ]]; then
    echo "⚠️ Could not fetch Python versions from mise. Installing system python3 if missing..."
    if ! command -v python3 >/dev/null; then
        brew install python
    fi
else
    LATEST_PYTHON=$(echo "$AVAILABLE_PYTHON" | tail -n1)
    echo "🚀 Installing Python $LATEST_PYTHON via mise..."
    mise install python "$LATEST_PYTHON"
    mise global python "$LATEST_PYTHON"
    echo "✅ Python $LATEST_PYTHON installed and set as global default."
fi

# ==============================
# 8️⃣ Configuration Profiles
# ==============================
PROFILES_DIR="./profiles"
echo "📂 Preparing configuration profiles for installation..."

# System-Level profile (device)
SYSTEM_PROFILE=$(find "$PROFILES_DIR" -type f -name "*system_profile.mobileconfig" | head -n 1)
if [[ -n "$SYSTEM_PROFILE" ]]; then
    echo "🔐 Opening system-level profile: $(basename "$SYSTEM_PROFILE")"
    open "$SYSTEM_PROFILE"
    read -p "ℹ️ Press Enter once the system profile has been installed in System Settings..."
else
    echo "⚠️ No system-level profile found."
fi

# User-Level profiles
for profile in "$PROFILES_DIR"/*user_profile.mobileconfig; do
    [[ ! -f "$profile" ]] && continue
    PROFILE_ID=$(xmllint --xpath "string(//plist/dict/key[text()='PayloadIdentifier']/following-sibling::string[1])" "$profile" 2>/dev/null || true)
    if [[ -z "$PROFILE_ID" ]]; then
        echo "⚠️ Skipping invalid $(basename "$profile")"
        continue
    fi

    INSTALLED_IDS=$(profiles list -o stdout | awk '/attributeIdentifier:/ {print $2}' || true)
    if echo "$INSTALLED_IDS" | grep -q "^$PROFILE_ID$"; then
        echo "✅ $(basename "$profile") already installed. Skipping."
    else
        echo "🚀 Opening user-level profile: $(basename "$profile")"
        open "$profile"
        read -p "ℹ️ Press Enter once you have installed $(basename "$profile") in System Settings..."
        echo "✅ User-level profile installation confirmed."
    fi
done
# Mailu accounts (optional): rendered from a local config outside the repo,
# because it holds personal addresses. The profile has no passwords; macOS
# asks for them during installation.
MAILU_CONFIG="$HOME/.config/mac-bootstrap/mailu.json"
if [[ -f "$MAILU_CONFIG" ]]; then
    if profiles list -o stdout | awk '/attributeIdentifier:/ {print $2}' | grep -q '^com.settings.mailu$'; then
        echo "✅ Mailu accounts profile already installed. Skipping."
    else
        echo "📬 Rendering the Mailu accounts profile from $MAILU_CONFIG..."
        python3 -I "$PROFILES_DIR/mailu/render_profile.py" --config "$MAILU_CONFIG" --install
        read -p "ℹ️ Press Enter once you have installed the Mailu accounts profile in System Settings..."
    fi
else
    echo "ℹ️ No $MAILU_CONFIG found; skipping the Mailu accounts profile."
fi
echo "ℹ️ All profiles processed."

# ==============================
# 9️⃣ Fish + Starship configuration
# ==============================
echo "🐟 Configuring Fish + Starship..."

FISH_PATH="$(which fish)"
FISH_CONFIG_DIR="$HOME/.config/fish"
mkdir -p "$FISH_CONFIG_DIR"

# Copy dotfiles
cp -v dotfiles/fish/config.fish "$FISH_CONFIG_DIR/config.fish"
cp -v dotfiles/fish/aliases.fish "$FISH_CONFIG_DIR/aliases.fish"
if ! grep -q 'aliases.fish' "$FISH_CONFIG_DIR/config.fish"; then
    echo "source $FISH_CONFIG_DIR/aliases.fish" >> "$FISH_CONFIG_DIR/config.fish"
fi

# Ensure Homebrew PATH is available in this shell session
eval "$(/opt/homebrew/bin/brew shellenv)"
echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> "$HOME/.config/fish/config.fish"

# Copy Starship config
mkdir -p "$HOME/.config"
cp -v dotfiles/starship.toml "$HOME/.config/starship.toml"

# Add Fish to /etc/shells if not already present
if [[ -n "$FISH_PATH" ]] && ! grep -Fxq "$FISH_PATH" /etc/shells; then
    echo "🔐 Adding Fish to /etc/shells..."
    echo "$FISH_PATH" | sudo tee -a /etc/shells
fi

# Set Fish as default shell for current user
CURRENT_SHELL=$(dscl . -read /Users/$USER UserShell | awk '{print $2}')
if [[ -n "$FISH_PATH" && "$CURRENT_SHELL" != "$FISH_PATH" ]]; then
    echo "🔐 Setting Fish as the default shell..."
    sudo chsh -s "$FISH_PATH" "$USER"
    echo "✅ Default shell changed."
fi

# ==============================
# 1️⃣0️⃣ Tabby Configuration
# ==============================
echo "🐙 Configuring Tabby terminal..."

TABBY_CONFIG_SRC="./dotfiles/tabby/config.yaml"
TABBY_CONFIG_DIR="$HOME/Library/Application Support/Tabby"
TABBY_CONFIG_DEST="$TABBY_CONFIG_DIR/config.yaml"

if [[ -f "$TABBY_CONFIG_SRC" ]]; then
    mkdir -p "$TABBY_CONFIG_DIR"
    cp -v "$TABBY_CONFIG_SRC" "$TABBY_CONFIG_DEST"
    echo "✅ Tabby config applied to $TABBY_CONFIG_DEST"
else
    echo "⚠️ Tabby config source not found: $TABBY_CONFIG_SRC"
fi

# ==============================
# 1️⃣1️⃣ Final User Instructions
# ==============================
echo "✅ Bootstrap complete!"
echo "ℹ️ Open a new terminal or log out and back in to start using Fish with Starship."
echo "ℹ️ All Python, Brew packages, CIS settings, configuration profiles, and Tabby config should now be in place."