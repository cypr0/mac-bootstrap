#!/bin/bash
# Runs the CIS Apple macOS 27 controls that configuration profiles cannot
# enforce. See docs/coverage.md for which recommendation is covered where.
#
#   sudo cis/cis.sh [--check | --apply] [--only ID[,ID...]]
#   cis/cis.sh --list
#
# --check (default) changes nothing. --apply fixes failing controls that have
# a safe automatic fix and checks them again. Controls listed as "exclude" in
# cis/tailoring.tsv are skipped. Each control runs in its own bash process
# with a clean environment, so one control cannot break another.
#
# Exit status: 0 if nothing failed, 1 if a control failed or errored,
# 2 on usage errors.
set -euo pipefail

CIS_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
REPO_DIR=$(dirname "$CIS_DIR")
readonly CIS_DIR REPO_DIR
readonly CONTROLS_DIR="$CIS_DIR/controls"
readonly TAILORING="$CIS_DIR/tailoring.tsv"
readonly STATE_DIR="/Library/Application Support/mac-bootstrap"
readonly LOG_DIR=/var/log/mac-bootstrap

MODE=check
ONLY=""
LIST=0
LOG_FILE=/dev/null

usage() {
  /usr/bin/sed -n '2,15s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --check) MODE=check ;;
    --apply) MODE=apply ;;
    --only)
      [[ $# -ge 2 ]] || { usage >&2; exit 2; }
      ONLY=",$2,"
      shift
      ;;
    --list) LIST=1 ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
  shift
done

say() {
  printf '%s\n' "$*"
  printf '%s\n' "$*" >>"$LOG_FILE"
}

# Prints "id|level|scope|file|title" for every control, in file order.
catalogue() {
  local f
  for f in "$CONTROLS_DIR"/*.sh; do
    /usr/bin/awk -v file="$f" '
      /^#@ / {
        sub(/^#@ /, "")
        n = split($0, p, /[[:space:]]*[|][[:space:]]*/)
        print p[1] "|" p[2] "|" p[3] "|" file "|" p[4]
      }' "$f"
  done
}

# Prints the tailoring reason if a control is excluded, else nothing.
excluded_reason() {
  [[ -f "$TAILORING" ]] || return 0
  /usr/bin/awk -F'\t' -v id="$1" '$1 == id && $2 == "exclude" { print $3; exit }' "$TAILORING"
}

has_fix() {
  /usr/bin/grep -q "^fix_${1//./_}()" "$2"
}

list_controls() {
  local id level scope file title fix reason
  printf '%-9s %-5s %-6s %-4s %s\n' ID LEVEL SCOPE FIX TITLE
  while IFS='|' read -r id level scope file title; do
    fix=no
    if has_fix "$id" "$file"; then fix=yes; fi
    reason=$(excluded_reason "$id")
    printf '%-9s %-5s %-6s %-4s %s%s\n' "$id" "$level" "$scope" "$fix" "$title" "${reason:+  [excluded: $reason]}"
  done <<<"$(catalogue)"
}

if [[ $LIST -eq 1 ]]; then
  list_controls
  exit 0
fi

if [[ $EUID -ne 0 ]]; then
  printf 'cis.sh changes system settings and must run as root: sudo %s\n' "$0" >&2
  exit 2
fi

# Root runs these files, so only root and the invoking admin may be able to
# change them: no group or world write access, no foreign owner, and the same
# for every folder above the repository.
owner_ok="${SUDO_USER:-root}"
loose=$(/usr/bin/find "$REPO_DIR/cis" "$REPO_DIR/lib" "$REPO_DIR/profiles" ! -type l \
  \( -perm +0022 -o \( ! -user root ! -user "$owner_ok" \) \) 2>/dev/null || true)
dir=$REPO_DIR
while [[ "$dir" != / ]]; do
  if [[ -n "$(/usr/bin/find "$dir" -maxdepth 0 -perm +0022 ! -perm -1000 2>/dev/null)" ]]; then
    loose="$loose"$'\n'"$dir"
  fi
  dir=$(/usr/bin/dirname "$dir")
done
if [[ -n "${loose//[[:space:]]/}" ]]; then
  printf 'refusing to run as root; others can change:\n%s\n' "$loose" >&2
  exit 2
fi

# The user logged in at the console owns the user-scope settings.
CB_USER=$(/usr/bin/stat -f %Su /dev/console 2>/dev/null || true)
case "$CB_USER" in
  "" | root | loginwindow | _mbsetupuser) CB_USER=${SUDO_USER:-} ;;
esac
[[ "$CB_USER" != root ]] || CB_USER=""
CB_UID=""
CB_HOME=""
if [[ -n "$CB_USER" ]]; then
  CB_UID=$(/usr/bin/id -u "$CB_USER")
  CB_HOME=$(/usr/bin/dscl . -read "/Users/$CB_USER" NFSHomeDirectory | /usr/bin/awk '{ print $2 }')
fi

/bin/mkdir -p "$STATE_DIR" "$LOG_DIR"
/bin/chmod 0700 "$STATE_DIR" "$LOG_DIR"
LOG_FILE="$LOG_DIR/cis-$(/bin/date +%Y%m%d-%H%M%S).log"
: >"$LOG_FILE"
/bin/chmod 0600 "$LOG_FILE"

# Runs one control action. Sets OUT (its output) and RC (its exit status).
run_control() {
  local action=$1 id=$2 file=$3
  RC=0
  OUT=$(/usr/bin/env -i \
    PATH=/usr/bin:/bin:/usr/sbin:/sbin HOME=/var/root LC_ALL=C \
    CB_USER="$CB_USER" CB_UID="$CB_UID" CB_HOME="$CB_HOME" \
    CB_REPO="$REPO_DIR" CB_STATE_DIR="$STATE_DIR" \
    /bin/bash "$file" "$action" "$id" 2>&1 </dev/null) || RC=$?
}

report() {
  local id=$1 status=$2 title=$3 details=$4
  say "$(printf '%-9s %-7s %s' "$id" "$status" "$title")"
  if [[ -n "$details" ]]; then
    while IFS= read -r line; do
      say "                  $line"
    done <<<"$details"
  fi
}

n_pass=0 n_fixed=0 n_fail=0 n_error=0 n_na=0 n_manual=0 n_skip=0
macos=$(/usr/bin/sw_vers -productVersion)
say "mac-bootstrap CIS controls, mode=$MODE, macOS $macos, user=${CB_USER:-none}, $(/bin/date '+%Y-%m-%d %H:%M')"
case "$macos" in 27.*) ;; *) say "warning: these controls follow the macOS 27 benchmark" ;; esac
say ""

while IFS='|' read -r id level scope file title; do
  [[ -n "$id" ]] || continue
  if [[ -n "$ONLY" && "$ONLY" != *",$id,"* ]]; then
    continue
  fi
  reason=$(excluded_reason "$id")
  if [[ -n "$reason" ]]; then
    report "$id" SKIP "$title" "tailoring: $reason"
    n_skip=$((n_skip + 1))
    continue
  fi
  if [[ "$scope" == user && -z "$CB_USER" ]]; then
    report "$id" N/A "$title" "no user logged in at the console"
    n_na=$((n_na + 1))
    continue
  fi

  run_control audit "$id" "$file"
  audit_out=$OUT
  case $RC in
    0) report "$id" PASS "$title" "$audit_out"; n_pass=$((n_pass + 1)); continue ;;
    1) ;;
    2) report "$id" N/A "$title" "$audit_out"; n_na=$((n_na + 1)); continue ;;
    3) report "$id" MANUAL "$title" "$audit_out"; n_manual=$((n_manual + 1)); continue ;;
    *) report "$id" ERROR "$title" "$audit_out"; n_error=$((n_error + 1)); continue ;;
  esac

  # The control failed.
  if [[ "$MODE" == check ]]; then
    report "$id" FAIL "$title" "$audit_out"
    n_fail=$((n_fail + 1))
    continue
  fi
  run_control fix "$id" "$file"
  fix_out=$OUT
  case $RC in
    0) ;;
    4)
      report "$id" FAIL "$title" "$audit_out"$'\n'"no automatic fix; see docs/coverage.md"
      n_fail=$((n_fail + 1))
      continue
      ;;
    *)
      report "$id" ERROR "$title" "$audit_out"$'\n'"fix failed:"$'\n'"$fix_out"
      n_error=$((n_error + 1))
      continue
      ;;
  esac
  run_control audit "$id" "$file"
  if [[ $RC -eq 0 ]]; then
    report "$id" FIXED "$title" "$fix_out"
    n_fixed=$((n_fixed + 1))
  else
    report "$id" FAIL "$title" "$fix_out"$'\n'"still failing after the fix:"$'\n'"$OUT"
    n_fail=$((n_fail + 1))
  fi
done <<<"$(catalogue)"

say ""
say "pass $n_pass, fixed $n_fixed, fail $n_fail, error $n_error, manual $n_manual, n/a $n_na, skipped $n_skip"
say "log: $LOG_FILE"
if ((n_fail + n_error > 0)); then
  exit 1
fi
exit 0
