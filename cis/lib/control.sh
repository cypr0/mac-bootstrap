# shellcheck shell=bash
# Shared code for the control files in cis/controls. Sourced, never run.
#
# Every control file defines audit_<id> and, where an automatic fix is safe,
# fix_<id> (dots in the id become underscores), and ends with: cb_main "$@"
# The runner (cis/cis.sh) starts each control in its own bash process:
#
#   bash controls/<file>.sh audit <id>
#   bash controls/<file>.sh fix <id>
#
# Audits end with one of the result helpers below, which exit the process:
#   pass, fail, not_applicable, manual
# A fix that returns normally counts as applied; the runner audits again to
# confirm it. Any unexpected command failure exits with code 70 (error).
#
# Written for /bin/bash 3.2: no associative arrays, no mapfile, and no
# reliance on a failing [[ ]] to stop a function (bash 3.2 ignores it).

set -Eeuo pipefail
# With errtrace, bash 3.2 also runs this trap inside $(...). There it only
# passes the status on, so "x=$(cmd) || true" leaves x empty instead of
# capturing an error message. BASH_COMMAND is read first, before the trap's
# own commands replace it.
# shellcheck disable=SC2154 # assigned inside the trap string
trap 'cb_rc=$? cb_cmd=$BASH_COMMAND; ((BASH_SUBSHELL == 0)) || exit "$cb_rc"; printf "error: line %s: %s\n" "$LINENO" "$cb_cmd" >&2; exit 70' ERR

readonly RC_PASS=0 RC_FAIL=1 RC_NA=2 RC_MANUAL=3 RC_NOFIX=4

# Set by the runner. Empty CB_USER means no user is logged in at the console.
CB_USER=${CB_USER:-}
CB_UID=${CB_UID:-}
CB_HOME=${CB_HOME:-}
CB_REPO=${CB_REPO:-}
CB_STATE_DIR=${CB_STATE_DIR:-/Library/Application Support/mac-bootstrap}

info() { printf '%s\n' "$*"; }

pass()           { [[ $# -eq 0 ]] || info "$*"; exit "$RC_PASS"; }
fail()           { [[ $# -eq 0 ]] || info "$*"; exit "$RC_FAIL"; }
not_applicable() { [[ $# -eq 0 ]] || info "$*"; exit "$RC_NA"; }
manual()         { [[ $# -eq 0 ]] || info "$*"; exit "$RC_MANUAL"; }

# --- user context -----------------------------------------------------------

need_user() {
  if [[ -z "$CB_USER" ]]; then
    not_applicable "no user logged in at the console"
  fi
}

# Runs a command as the console user inside their login session, so that
# defaults(1) talks to the user's cfprefsd instead of root's.
as_user() {
  need_user
  /bin/launchctl asuser "$CB_UID" /usr/bin/sudo -u "$CB_USER" "$@"
}

# Prints a user default, or nothing if it is not set.
user_default() {
  local value
  value=$(as_user /usr/bin/defaults "$@" 2>/dev/null) || true
  printf '%s' "$value"
}

# Prints a system default from a plist path, or nothing if it is not set.
system_default() {
  local value
  value=$(/usr/bin/defaults read "$1" "$2" 2>/dev/null) || true
  printf '%s' "$value"
}

# --- launchd ----------------------------------------------------------------

# True if the system service is loaded (running or waiting on demand).
service_loaded() {
  /bin/launchctl print "system/$1" >/dev/null 2>&1
}

# True if launchd has an explicit "disabled" override for the service.
service_disabled() {
  local list
  list=$(/bin/launchctl print-disabled system 2>/dev/null) || true
  /usr/bin/grep -Eq "\"$1\" => (disabled|true)" <<<"$list"
}

# Disables a system service persistently and stops it if it is loaded.
service_off() {
  /bin/launchctl disable "system/$1"
  if service_loaded "$1"; then
    /bin/launchctl bootout "system/$1" 2>/dev/null || true
  fi
}

# --- files ------------------------------------------------------------------

# Copies a file or folder into the state folder before it is changed.
backup() {
  local src=$1 stamp dst
  [[ -e "$src" ]] || return 0
  stamp=$(/bin/date +%Y%m%d-%H%M%S)
  dst="$CB_STATE_DIR/backup/$stamp$src"
  /bin/mkdir -p "$(/usr/bin/dirname "$dst")"
  /bin/cp -pR "$src" "$dst"
  info "backup: $dst"
}

# --- sudoers ----------------------------------------------------------------

# One managed drop-in. The name must not contain a dot: sudo skips such files.
readonly SUDOERS_DROPIN=/etc/sudoers.d/50-mac-bootstrap

# Prints sudo's effective settings (sudo -V needs root for the full list).
sudo_settings() {
  /usr/bin/sudo -V 2>/dev/null || true
}

# Adds a line to the managed drop-in, validated with visudo before and after.
sudoers_ensure() {
  local line=$1 tmp previous=""
  if [[ -f "$SUDOERS_DROPIN" ]] && /usr/bin/grep -qxF "$line" "$SUDOERS_DROPIN"; then
    return 0
  fi
  # A name with a dot is ignored by sudo, so the temporary file is inert.
  tmp=$(/usr/bin/mktemp /etc/sudoers.d/.mac-bootstrap.XXXXXX)
  if [[ -f "$SUDOERS_DROPIN" ]]; then
    previous=$(/usr/bin/mktemp /etc/sudoers.d/.mac-bootstrap-prev.XXXXXX)
    /bin/cp -p "$SUDOERS_DROPIN" "$previous"
    /bin/cat "$SUDOERS_DROPIN" >"$tmp"
  else
    printf '# Managed by mac-bootstrap (cis/cis.sh). Changes here are kept,\n# but lines the CIS controls need are added again.\n' >"$tmp"
  fi
  printf '%s\n' "$line" >>"$tmp"
  /usr/sbin/chown root:wheel "$tmp"
  /bin/chmod 0440 "$tmp"
  if ! /usr/sbin/visudo -cqf "$tmp" >/dev/null; then
    /bin/rm -f "$tmp" "$previous"
    info "visudo rejected the new drop-in; nothing changed"
    return 1
  fi
  /bin/mv -f "$tmp" "$SUDOERS_DROPIN"
  if ! /usr/sbin/visudo -cq >/dev/null; then
    if [[ -n "$previous" ]]; then
      /bin/mv -f "$previous" "$SUDOERS_DROPIN"
    else
      /bin/rm -f "$SUDOERS_DROPIN"
    fi
    info "sudo configuration invalid with the change; restored the previous state"
    return 1
  fi
  /bin/rm -f "$previous"
  info "added to $SUDOERS_DROPIN: $line"
}

# --- dispatcher -------------------------------------------------------------

cb_main() {
  local action=${1:-} id=${2:-} fn
  case "$action" in
    audit|fix) ;;
    *) printf 'usage: %s audit|fix <control id>\n' "$0" >&2; exit 64 ;;
  esac
  fn="${action}_${id//./_}"
  if ! declare -F "$fn" >/dev/null; then
    if [[ "$action" == fix ]]; then
      exit "$RC_NOFIX"
    fi
    printf 'unknown control: %s\n' "$id" >&2
    exit 64
  fi
  "$fn"
  if [[ "$action" == fix ]]; then
    exit 0
  fi
  printf 'audit %s ended without a result\n' "$id" >&2
  exit 70
}
