# Core setup. Homebrew installs libraries these tools depend on by itself, so
# only tools you use directly are listed. Large apps are in Brewfile.optional
# (./bootstrap.sh --optional packages).

# Shell
brew "bash"                 # current Bash (macOS ships 3.2)
brew "fish"                 # login shell
brew "starship"             # prompt
brew "coreutils"            # GNU core utilities
brew "moreutils"            # sponge, ts, vipe and friends
brew "tmux"                 # terminal multiplexer
brew "direnv"               # per-directory environments
brew "mise"                 # runtime version manager

# Development
brew "git"
brew "gh"                   # GitHub CLI
brew "jq"                   # JSON processor
brew "yq"                   # YAML processor
brew "go"
brew "python"

# Security
brew "sops"                 # encrypted secrets in Git
brew "cosign"               # Sigstore signing and verification
brew "nmap"                 # network scanner
brew "swaks"                # SMTP test tool
brew "ykman"                # YubiKey Manager (PIV, OATH, FIDO)

# Kubernetes and Talos
brew "kubernetes-cli"
brew "helm"
brew "helmfile"
brew "kustomize"
brew "kubeconform"
brew "flux"
brew "talosctl"

# Documents
brew "tesseract"            # OCR
brew "ghostscript"          # PDF processing

# Apps
cask "1password"
cask "tabby"                # terminal
cask "visual-studio-code"
cask "lens"                 # Kubernetes IDE
cask "nextcloud"
cask "microsoft-word"
cask "microsoft-excel"
cask "microsoft-powerpoint"
cask "microsoft-auto-update"

# Fonts
cask "font-fira-code-nerd-font"
cask "font-hack-nerd-font"
cask "font-jetbrains-mono-nerd-font"

# Mac App Store (needs an App Store sign-in)
brew "mas"
mas "Magnet", id: 441258766           # window manager
mas "WireGuard", id: 1451685025       # VPN client
mas "Xcode", id: 497799835
