#!/bin/bash
# CIS section 6: applications. Safari (6.3.x) and Terminal (6.4.1) settings are
# in the user profile; 6.2.1, 6.3.5, 6.3.9 and 6.5.1 are manual reviews.
# shellcheck source=../lib/control.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)/lib/control.sh"

#@ 6.1.1 | L1 | user | Finder shows all file name extensions
audit_6_1_1() {
  local value
  value=$(user_default read -g AppleShowAllExtensions)
  if [[ "$value" == 1 ]]; then pass; fi
  fail "AppleShowAllExtensions=${value:-unset}"
}
fix_6_1_1() {
  as_user /usr/bin/defaults write -g AppleShowAllExtensions -bool true
  info "takes effect when Finder restarts"
}

cb_main "$@"
