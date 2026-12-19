#!/bin/bash
# mac-bootstrap: set up and harden a Mac running macOS 27 (Golden Gate).
#
# Every step checks first and changes only what is missing, so the script can
# be run again at any time. Run it as your own (admin) user, not with sudo;
# it asks for your password where root is needed.
set -euo pipefail

REPO_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
readonly REPO_DIR
# shellcheck source=lib/common.sh
. "$REPO_DIR/lib/common.sh"

readonly ALL_STEPS="clt homebrew packages profiles cis dotfiles shell"
CHECK_ONLY=0
ASSUME_YES=0
WITH_OPTIONAL=0
STEPS=""

usage() {
  cat <<EOF
Usage: ./bootstrap.sh [options] [step ...]

Steps, run in this order (default: all):
  clt        Xcode Command Line Tools
  homebrew   Homebrew, from its signed and notarized installer package
  packages   Formulae, casks and App Store apps from the Brewfile
  profiles   Open configuration profiles that are missing or outdated
  cis        CIS controls the profiles cannot set (cis/cis.sh)
  dotfiles   fish drop-in, starship and Tabby configuration
  shell      fish as login shell

Options:
  --check      Only report what is missing or different; change nothing
  --optional   Also install Brewfile.optional (large apps)
  -y, --yes    Do not ask before changes
  -h, --help   Show this help
EOF
}

# --- steps -------------------------------------------------------------------

step_clt() {
  step "Xcode Command Line Tools"
  if /usr/bin/xcode-select -p >/dev/null 2>&1; then
    ok "installed at $(/usr/bin/xcode-select -p)"
    return 0
  fi
  if [[ $CHECK_ONLY == 1 ]]; then todo "not installed"; return 1; fi
  /usr/bin/xcode-select --install 2>/dev/null || true
  todo "confirm the installation dialog; waiting up to 30 minutes"
  local waited=0
  until /usr/bin/xcode-select -p >/dev/null 2>&1; do
    if ((waited >= 1800)); then
      err "the Command Line Tools did not appear within 30 minutes"
      return 1
    fi
    sleep 10
    waited=$((waited + 10))
  done
  ok "installed"
}

step_homebrew() {
  step "Homebrew"
  local brew tag tmp pkg assessment
  brew="$(brew_prefix)/bin/brew"
  if [[ -x "$brew" ]]; then
    ok "installed ($("$brew" --version | /usr/bin/head -1))"
    return 0
  fi
  if [[ $CHECK_ONLY == 1 ]]; then todo "not installed"; return 1; fi

  # The latest release tag, from the redirect of /releases/latest.
  tag=$(/usr/bin/curl -fsSLI --proto '=https' --tlsv1.2 -o /dev/null -w '%{url_effective}' \
    https://github.com/Homebrew/brew/releases/latest)
  tag=${tag##*/}
  if [[ ! "$tag" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    err "could not determine the latest Homebrew release (got: $tag)"
    return 1
  fi
  tmp=$(/usr/bin/mktemp -d)
  pkg="$tmp/Homebrew-$tag.pkg"
  /usr/bin/curl -fsSL --proto '=https' --tlsv1.2 -o "$pkg" \
    "https://github.com/Homebrew/brew/releases/download/$tag/Homebrew-$tag.pkg"

  # Gatekeeper accepts only packages signed with a Developer ID and notarized
  # by Apple. Show the signer so a changed identity does not go unnoticed.
  if ! assessment=$(/usr/sbin/spctl --assess --type install -vv "$pkg" 2>&1); then
    err "Gatekeeper rejected the Homebrew package:"
    printf '%s\n' "$assessment" >&2
    /bin/rm -rf "$tmp"
    return 1
  fi
  ok "Gatekeeper: $(/usr/bin/awk -F= '/^origin=/ { print $2 }' <<<"$assessment")"
  if ! confirm "Install Homebrew $tag from this signed package?"; then
    /bin/rm -rf "$tmp"
    return 1
  fi
  /usr/bin/sudo /usr/sbin/installer -pkg "$pkg" -target /
  /bin/rm -rf "$tmp"
  ok "installed Homebrew $tag"
}

step_packages() {
  step "Packages"
  local brew file rc=0
  brew="$(brew_prefix)/bin/brew"
  if [[ ! -x "$brew" ]]; then err "Homebrew is missing; run the homebrew step first"; return 1; fi
  export HOMEBREW_NO_ANALYTICS=1 HOMEBREW_NO_INSECURE_REDIRECT=1
  for file in "$REPO_DIR/Brewfile" "$REPO_DIR/Brewfile.optional"; do
    if [[ "$file" == *.optional && $WITH_OPTIONAL != 1 ]]; then continue; fi
    if "$brew" bundle check --no-upgrade --file="$file" >/dev/null 2>&1; then
      ok "$(basename "$file") is satisfied"
      continue
    fi
    if [[ $CHECK_ONLY == 1 ]]; then
      todo "$(basename "$file") has missing entries:"
      "$brew" bundle check --no-upgrade --verbose --file="$file" 2>&1 | /usr/bin/grep '^→' || true
      rc=1
      continue
    fi
    # Installs only what is missing; upgrades stay a separate, deliberate step
    # (brew upgrade). App Store entries need an App Store sign-in.
    if ! "$brew" bundle install --no-upgrade --file="$file"; then
      err "$(basename "$file") is only partly installed"
      rc=1
    fi
  done
  return "$rc"
}

step_profiles() {
  step "Configuration profiles"
  local installed file id uuid name rc=0
  installed=$(installed_profiles)
  for file in "$REPO_DIR"/profiles/*.mobileconfig; do
    id=$(/usr/libexec/PlistBuddy -c 'Print :PayloadIdentifier' "$file")
    uuid=$(/usr/libexec/PlistBuddy -c 'Print :PayloadUUID' "$file")
    name=$(/usr/libexec/PlistBuddy -c 'Print :PayloadDisplayName' "$file")
    if /usr/bin/grep -qxF "$id $uuid" <<<"$installed"; then
      ok "$name"
      continue
    fi
    if /usr/bin/grep -q "^$id " <<<"$installed"; then
      todo "$name: an older version is installed"
    else
      todo "$name: not installed"
    fi
    if [[ $CHECK_ONLY == 1 ]] || ! confirm "Open \"$name\" for installation?"; then
      rc=1
      continue
    fi
    # A downloaded profile waits in System Settings for a few minutes only,
    # so the profiles are opened one at a time.
    /usr/bin/open "$file"
    /usr/bin/open "x-apple.systempreferences:com.apple.Profiles-Settings.extension"
    pause "Install it under System Settings > General > Device Management, then press Enter."
    installed=$(installed_profiles)
    if /usr/bin/grep -qxF "$id $uuid" <<<"$installed"; then
      ok "$name installed"
    else
      warn "$name is still not installed"
      rc=1
    fi
  done

  # Mail, calendar and contacts accounts: rendered from a private config file
  # outside the repository (see profiles/mailu/mailu.example.json).
  if [[ -f "$HOME/.config/mac-bootstrap/mailu.json" ]]; then
    if /usr/bin/grep -q '^com.settings.mailu ' <<<"$installed"; then
      ok "Mailu accounts"
    elif [[ $CHECK_ONLY == 1 ]]; then
      todo "Mailu accounts: not installed"
      rc=1
    elif confirm "Render and open the Mailu accounts profile?"; then
      /usr/bin/python3 -I "$REPO_DIR/profiles/mailu/render_profile.py" --install
      pause "Install it in System Settings (it asks for the account passwords), then press Enter."
    fi
  fi
  return "$rc"
}

step_cis() {
  step "CIS controls outside the profiles"
  local mode=--apply
  if [[ $CHECK_ONLY == 1 ]]; then
    mode=--check
  elif ! confirm "Fix failing CIS controls now (runs cis/cis.sh --apply as root)?"; then
    mode=--check
  fi
  /usr/bin/sudo /bin/bash "$REPO_DIR/cis/cis.sh" "$mode"
}

step_dotfiles() {
  step "Dotfiles"
  local rc=0 fish_dir="$HOME/.config/fish"
  install_managed "$REPO_DIR/dotfiles/fish/conf.d/mac-bootstrap.fish" "$fish_dir/conf.d/mac-bootstrap.fish" || rc=1

  # Leftovers of the old bootstrap, which copied whole files over yours.
  if /usr/bin/grep -qs 'mac-bootstrap Fish Aliases' "$fish_dir/aliases.fish"; then
    warn "$fish_dir/aliases.fish is an old copy; the aliases now come from conf.d/mac-bootstrap.fish."
    warn "Remove it and the line in config.fish that sources it."
  fi
  if /usr/bin/grep -qs 'Fish Config - Main' "$fish_dir/config.fish"; then
    warn "$fish_dir/config.fish still holds the old bootstrap block (starship, brew shellenv, aliases);"
    warn "the drop-in does this now, so keep only your own additions in config.fish."
  fi
  if /usr/bin/grep -qs '^SETUVAR fish_history:' "$fish_dir/fish_variables"; then
    warn "the universal variable fish_history renames your history file (an old bootstrap bug)."
    warn "Fix it in fish with: set -Ue fish_history"
  fi

  install_if_absent "$REPO_DIR/dotfiles/starship.toml" "$HOME/.config/starship.toml" || rc=1
  install_if_absent "$REPO_DIR/dotfiles/tabby/config.yaml" "$HOME/Library/Application Support/tabby/config.yaml" || rc=1
  return "$rc"
}

step_shell() {
  step "Login shell"
  local fish current
  fish="$(brew_prefix)/bin/fish"
  if [[ ! -x "$fish" ]]; then err "fish is not installed; run the packages step first"; return 1; fi
  if /usr/bin/grep -qxF "$fish" /etc/shells; then
    ok "$fish is listed in /etc/shells"
  elif [[ $CHECK_ONLY == 1 ]]; then
    todo "$fish is not listed in /etc/shells"
    return 1
  else
    printf '%s\n' "$fish" | /usr/bin/sudo /usr/bin/tee -a /etc/shells >/dev/null
    ok "added $fish to /etc/shells"
  fi
  current=$(/usr/bin/dscl . -read "/Users/$USER" UserShell | /usr/bin/awk '{ print $2 }')
  if [[ "$current" == "$fish" ]]; then
    ok "login shell is fish"
  elif [[ $CHECK_ONLY == 1 ]]; then
    todo "login shell is $current"
    return 1
  else
    /usr/bin/sudo /usr/bin/chsh -s "$fish" "$USER"
    ok "login shell is now fish (applies to new terminal windows)"
  fi
}

# --- main --------------------------------------------------------------------

while [[ $# -gt 0 ]]; do
  case "$1" in
    --check) CHECK_ONLY=1 ;;
    --optional) WITH_OPTIONAL=1 ;;
    -y | --yes) ASSUME_YES=1 ;;
    -h | --help) usage; exit 0 ;;
    -*) usage >&2; exit 2 ;;
    *)
      case " $ALL_STEPS " in
        *" $1 "*) STEPS="$STEPS $1" ;;
        *) err "unknown step: $1"; usage >&2; exit 2 ;;
      esac
      ;;
  esac
  shift
done
STEPS=${STEPS:-$ALL_STEPS}
export CHECK_ONLY ASSUME_YES

[[ "$(/usr/bin/uname -s)" == Darwin ]] || die "this script is for macOS"
[[ $EUID -ne 0 ]] || die "run it as your own user, not as root; it uses sudo where needed"
/usr/sbin/dseditgroup -o checkmember -m "$USER" admin >/dev/null 2>&1 ||
  die "$USER is not an administrator"
case "$(/usr/bin/sw_vers -productVersion)" in
  27.*) ;;
  *) warn "profiles and CIS controls follow the macOS 27 benchmark; this Mac runs $(/usr/bin/sw_vers -productVersion)" ;;
esac

failed=""
for s in $STEPS; do
  # Each step runs in its own subshell: a failing step is reported and the
  # next one still runs, but nothing inside a step continues after an error.
  set +e
  (
    set -eE
    # Report unexpected failures, not a step returning its own result.
    trap '[[ $BASH_COMMAND == return* || $BASH_COMMAND == *step_* ]] || err "stopped at line $LINENO: $BASH_COMMAND"' ERR
    "step_$s"
  )
  rc=$?
  set -e
  if [[ $rc -ne 0 ]]; then failed="$failed $s"; fi
done

echo
if [[ -n "$failed" ]]; then
  warn "steps with open items or errors:$failed"
  exit 1
fi
ok "all steps done"
