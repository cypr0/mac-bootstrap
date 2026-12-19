#!/bin/bash
# CIS section 1: software updates. 1.2-1.6 are enforced by the system profile.
# shellcheck source=../lib/control.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)/lib/control.sh"

#@ 1.1 | L1 | system | Apple software updates are installed
audit_1_1() {
  # Report only: installing updates can force a restart, so that stays a
  # deliberate step (System Settings or softwareupdate -i -a).
  local plist=/Library/Preferences/com.apple.SoftwareUpdate pending last
  local checked now age_days
  last=$(system_default "$plist" LastFullSuccessfulDate)
  info "last successful update check: ${last:-never}"
  checked=$(/bin/date -j -f '%Y-%m-%d %H:%M:%S %z' "$last" +%s 2>/dev/null) || true
  if [[ ! "$checked" =~ ^[0-9]+$ ]]; then fail "macOS has not completed an update check"; fi
  now=$(/bin/date +%s)
  age_days=$(((now - checked) / 86400))
  if ((age_days > 30)); then fail "the last update check is $age_days days old"; fi
  pending=$(system_default "$plist" RecommendedUpdates)
  if [[ -z "${pending//[[:space:]()]/}" ]]; then pass; fi
  info "pending updates:"
  /usr/bin/awk -F'= ' '/"Display Name"/ { gsub(/[";]/, "", $2); print "  " $2 }' <<<"$pending"
  fail
}

cb_main "$@"
