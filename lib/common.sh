# shellcheck shell=bash
# Helpers for bootstrap.sh. Sourced, never run. Bash 3.2 compatible.

if [[ -t 1 ]]; then
  C_RED=$'\033[31m' C_GRN=$'\033[32m' C_YLW=$'\033[33m' C_BLU=$'\033[34m' C_RST=$'\033[0m'
else
  C_RED="" C_GRN="" C_YLW="" C_BLU="" C_RST=""
fi

step() { printf '\n%s==> %s%s\n' "$C_BLU" "$*" "$C_RST"; }
ok()   { printf '%s  ok%s   %s\n' "$C_GRN" "$C_RST" "$*"; }
todo() { printf '%s  todo%s %s\n' "$C_YLW" "$C_RST" "$*"; }
warn() { printf '%s  warn%s %s\n' "$C_YLW" "$C_RST" "$*" >&2; }
err()  { printf '%s  err%s  %s\n' "$C_RED" "$C_RST" "$*" >&2; }
die()  { err "$*"; exit 1; }

# Asks a yes/no question. Yes without asking when ASSUME_YES=1; no when stdin
# is not a terminal.
confirm() {
  local reply
  if [[ "${ASSUME_YES:-0}" == 1 ]]; then return 0; fi
  if [[ ! -t 0 ]]; then return 1; fi
  read -r -p "  $1 [y/N] " reply
  case "$reply" in [yY] | [yY][eE][sS]) return 0 ;; *) return 1 ;; esac
}

# Waits for Enter (skipped when not interactive).
pause() {
  if [[ -t 0 && "${ASSUME_YES:-0}" != 1 ]]; then
    read -r -p "  $1 " _
  fi
}

brew_prefix() {
  if [[ "$(/usr/bin/uname -m)" == arm64 ]]; then echo /opt/homebrew; else echo /usr/local; fi
}

# Copies SRC to DEST when they differ. A differing DEST is kept as a
# timestamped backup next to it first.
install_managed() {
  local src=$1 dest=$2 backup
  if [[ -f "$dest" ]] && /usr/bin/cmp -s "$src" "$dest"; then
    ok "$dest is current"
    return 0
  fi
  if [[ "${CHECK_ONLY:-0}" == 1 ]]; then
    if [[ -e "$dest" ]]; then todo "$dest differs from the repository"; else todo "$dest is missing"; fi
    return 1
  fi
  # Explicit checks: callers use "install_managed ... || rc=1", which turns
  # errexit off inside this function.
  /bin/mkdir -p "$(/usr/bin/dirname "$dest")" || return 1
  if [[ -e "$dest" ]]; then
    backup="$dest.bak.$(/bin/date +%Y%m%d-%H%M%S)"
    /bin/cp -p "$dest" "$backup" || { err "could not back up $dest; left unchanged"; return 1; }
    warn "kept the previous version as $backup"
  fi
  /bin/cp "$src" "$dest" || return 1
  /bin/chmod 0644 "$dest" || return 1
  ok "installed $dest"
}

# Copies SRC to DEST only if DEST does not exist yet; never overwrites.
install_if_absent() {
  local src=$1 dest=$2
  if [[ ! -e "$dest" ]]; then
    if [[ "${CHECK_ONLY:-0}" == 1 ]]; then
      todo "$dest is missing"
      return 1
    fi
    /bin/mkdir -p "$(/usr/bin/dirname "$dest")" || return 1
    /bin/cp "$src" "$dest" || return 1
    ok "installed $dest"
  elif /usr/bin/cmp -s "$src" "$dest"; then
    ok "$dest is current"
  else
    ok "$dest exists and differs from the repository; left as is (diff \"$src\" \"$dest\")"
  fi
}

# Prints "<PayloadIdentifier> <PayloadUUID>" for every installed profile.
installed_profiles() {
  /usr/sbin/system_profiler -xml SPConfigurationProfileDataType 2>/dev/null |
    /usr/bin/awk -f "$REPO_DIR/lib/installed_profiles.awk" || true
}
