#!/bin/bash
# Checks that belong to mac-bootstrap itself rather than to a CIS section.
# shellcheck source=../lib/control.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)/lib/control.sh"

#@ MB.1 | -  | system | CIS configuration profiles from this repo are installed and current
audit_MB_1() {
  need_user
  local installed f id uuid missing=0
  installed=$(as_user /usr/sbin/system_profiler -xml SPConfigurationProfileDataType 2>/dev/null |
    /usr/bin/awk -f "$CB_REPO/lib/installed_profiles.awk") || true
  for f in "$CB_REPO"/profiles/cis_*.mobileconfig; do
    id=$(/usr/libexec/PlistBuddy -c 'Print :PayloadIdentifier' "$f")
    uuid=$(/usr/libexec/PlistBuddy -c 'Print :PayloadUUID' "$f")
    if /usr/bin/grep -qxF "$id $uuid" <<<"$installed"; then
      info "$id: current"
    elif /usr/bin/grep -q "^$id " <<<"$installed"; then
      info "$id: an older version is installed; run ./bootstrap.sh profiles"
      missing=1
    else
      info "$id: not installed; run ./bootstrap.sh profiles"
      missing=1
    fi
  done
  if [[ $missing -eq 0 ]]; then pass; fi
  fail
}

#@ MB.2 | -  | system | No passwordless sudo rules (the old bootstrap left one behind)
audit_MB_2() {
  local hits
  hits=$(/usr/bin/grep -lE '^[^#]*NOPASSWD' /etc/sudoers /etc/sudoers.d/* 2>/dev/null) || true
  if [[ -z "$hits" ]]; then pass; fi
  fail "NOPASSWD rules in: ${hits//$'\n'/ }"
}
fix_MB_2() {
  # Removes only the file the old bootstrap created; anything else is reported.
  local legacy=/etc/sudoers.d/mac-bootstrap
  if [[ -f "$legacy" ]]; then
    backup "$legacy"
    /bin/rm -f "$legacy"
    info "removed $legacy"
  fi
}

#@ MB.3 | -  | user   | The login password was checked against known breaches in the last 90 days
audit_MB_3() {
  # Replaces forced password expiry (5.2.7). cis/password-breach-check.sh
  # writes the date of the last clean check; it holds no password data.
  need_user
  local stamp="$CB_HOME/Library/Application Support/mac-bootstrap/password-check"
  local checked="" age_days max_days=90
  if [[ -f "$stamp" && ! -L "$stamp" ]]; then
    checked=$(/usr/bin/head -c 20 "$stamp" | /usr/bin/tr -d '[:space:]') || true
  fi
  if [[ ! "$checked" =~ ^[0-9]+$ ]]; then
    fail "no breach check recorded; run cis/password-breach-check.sh as $CB_USER"
  fi
  age_days=$((($(/bin/date +%s) - checked) / 86400))
  info "last clean breach check: $age_days days ago"
  if ((age_days <= max_days)); then pass; fi
  fail "older than $max_days days; run cis/password-breach-check.sh as $CB_USER"
}

cb_main "$@"
