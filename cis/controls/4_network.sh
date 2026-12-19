#!/bin/bash
# CIS section 4: network services. 4.1 (Bonjour) is a profile setting.
# shellcheck source=../lib/control.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)/lib/control.sh"

#@ 4.2 | L1 | system | The built-in Apache web server is off
audit_4_2() {
  if service_loaded org.apache.httpd; then fail "httpd is loaded"; fi
  pass
}
fix_4_2() {
  /usr/sbin/apachectl stop 2>/dev/null || true
  service_off org.apache.httpd
}

#@ 4.3 | L1 | system | The NFS server is off and nothing is exported
audit_4_3() {
  local status bad=0
  status=$(/sbin/nfsd status 2>&1) || true
  if [[ "$status" != *"nfsd service is disabled"* ]]; then info "nfsd service is not disabled"; bad=1; fi
  if [[ -e /etc/exports ]]; then info "/etc/exports exists"; bad=1; fi
  if [[ $bad -eq 0 ]]; then pass; fi
  fail
}
fix_4_3() {
  service_off com.apple.nfsd
  if [[ -e /etc/exports ]]; then
    backup /etc/exports
    /bin/rm -f /etc/exports
  fi
}

cb_main "$@"
