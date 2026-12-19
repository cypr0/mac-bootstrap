#!/bin/bash
# CIS section 3: logging and auditing.
# shellcheck source=../lib/control.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)/lib/control.sh"

readonly AUDIT_CONTROL=/etc/security/audit_control
readonly INSTALL_ASL=/etc/asl/com.apple.install

# Replaces a file with an edited copy: backup, keep owner and mode, atomic move.
replace_file() {
  local target=$1 new=$2 owner mode
  owner=$(/usr/bin/stat -f '%u:%g' "$target")
  mode=$(/usr/bin/stat -f '%Lp' "$target")
  backup "$target"
  /usr/sbin/chown "$owner" "$new"
  /bin/chmod "$mode" "$new"
  /bin/mv -f "$new" "$target"
}

# Prints the value of a "key:value" line in audit_control.
ac_value() {
  /usr/bin/awk -F: -v key="$1" '$1 == key { sub(/^[^:]*:/, ""); print; exit }' "$AUDIT_CONTROL"
}

need_audit_control() {
  if [[ ! -f "$AUDIT_CONTROL" ]]; then fail "$AUDIT_CONTROL does not exist (see 3.1)"; fi
}

#@ 3.1 | L1 | system | Security auditing (auditd) is on
audit_3_1() {
  local bad=0
  if ! service_loaded com.apple.auditd; then info "auditd is not loaded"; bad=1; fi
  if [[ ! -f "$AUDIT_CONTROL" ]]; then info "$AUDIT_CONTROL is missing"; bad=1; fi
  if [[ $bad -eq 0 ]]; then pass; fi
  fail
}
fix_3_1() {
  if [[ ! -f "$AUDIT_CONTROL" ]]; then
    /usr/bin/install -o root -g wheel -m 0440 "$AUDIT_CONTROL.example" "$AUDIT_CONTROL"
  fi
  /bin/launchctl enable system/com.apple.auditd
  if ! service_loaded com.apple.auditd; then
    /bin/launchctl bootstrap system /System/Library/LaunchDaemons/com.apple.auditd.plist
  fi
}

# Flags CIS requires; -all may replace the four failure flags.
readonly AUDIT_FLAGS_ALWAYS="aa ad lo"
readonly AUDIT_FLAGS_FAILURES="-ex -fm -fr -fw"

missing_audit_flags() {
  local flags flag
  flags=",$(ac_value flags),"
  for flag in $AUDIT_FLAGS_ALWAYS; do
    [[ "$flags" == *",$flag,"* ]] || printf '%s\n' "$flag"
  done
  if [[ "$flags" != *",-all,"* ]]; then
    for flag in $AUDIT_FLAGS_FAILURES; do
      [[ "$flags" == *",$flag,"* ]] || printf '%s\n' "$flag"
    done
  fi
}

#@ 3.2 | L2 | system | Audit flags cover user-attributable events
audit_3_2() {
  local missing
  need_audit_control
  missing=$(missing_audit_flags)
  if [[ -z "$missing" ]]; then pass; fi
  fail "missing flags: ${missing//$'\n'/ }"
}
fix_3_2() {
  local missing current tmp
  missing=$(missing_audit_flags)
  [[ -n "$missing" ]] || return 0
  current=$(ac_value flags)
  tmp=$(/usr/bin/mktemp)
  /usr/bin/awk -v flags="${current:+$current,}${missing//$'\n'/,}" \
    'BEGIN { done = 0 } /^flags:/ { print "flags:" flags; done = 1; next } { print } END { if (!done) print "flags:" flags }' \
    "$AUDIT_CONTROL" >"$tmp"
  replace_file "$AUDIT_CONTROL" "$tmp"
  /usr/sbin/audit -s 2>/dev/null || true
}

#@ 3.3 | L1 | system | install.log is kept for 365 days without a size cap
audit_3_3() {
  local line ttl
  line=$(/usr/bin/grep -E '^\* file /var/log/install.log' "$INSTALL_ASL") || true
  if [[ -z "$line" ]]; then fail "no install.log rule in $INSTALL_ASL"; fi
  ttl=$(/usr/bin/sed -nE 's/.*[[:space:]]ttl=([0-9]+).*/\1/p' <<<"$line")
  if [[ "$line" == *"all_max="* ]]; then fail "all_max caps the total size"; fi
  if [[ ! "$ttl" =~ ^[0-9]+$ ]] || ((ttl < 365)); then fail "ttl=${ttl:-unset}"; fi
  pass
}
fix_3_3() {
  local tmp
  tmp=$(/usr/bin/mktemp)
  # Drop all_max, then set ttl=365 (replacing a shorter ttl or adding one).
  /usr/bin/sed -E '/^\* file \/var\/log\/install.log/{
s/[[:space:]]all_max=[^[:space:]]+//
s/[[:space:]]ttl=[0-9]+//
s/$/ ttl=365/
}' "$INSTALL_ASL" >"$tmp"
  replace_file "$INSTALL_ASL" "$tmp"
  /usr/bin/killall -HUP syslogd 2>/dev/null || true
}

#@ 3.4 | L1 | system | Security audit logs are kept for at least 30 days
audit_3_4() {
  local value days
  need_audit_control
  value=$(ac_value expire-after)
  days=$(/usr/bin/sed -nE 's/^[[:space:]]*([0-9]+)[dD].*/\1/p' <<<"$value")
  if [[ "$days" =~ ^[0-9]+$ ]] && ((days >= 30)); then pass "expire-after:$value"; fi
  fail "expire-after:${value:-unset}"
}
fix_3_4() {
  local tmp
  tmp=$(/usr/bin/mktemp)
  /usr/bin/awk 'BEGIN { done = 0 } /^expire-after:/ { print "expire-after:60d OR 5G"; done = 1; next } { print } END { if (!done) print "expire-after:60d OR 5G" }' \
    "$AUDIT_CONTROL" >"$tmp"
  replace_file "$AUDIT_CONTROL" "$tmp"
  /usr/sbin/audit -s 2>/dev/null || true
}

# Prints files whose owner, group or mode do not match root:wheel 0440.
loose_audit_files() {
  local dir
  /usr/bin/find "$AUDIT_CONTROL" \( ! -user root -o ! -group wheel -o ! -perm 0440 \) -print
  dir=$(ac_value dir)
  if [[ -n "$dir" && -d "$dir" ]]; then
    /usr/bin/find "$dir" -type f ! -name current \( ! -user root -o ! -group wheel -o ! -perm 0440 \) -print
  fi
}

#@ 3.5 | L1 | system | Only root can read audit records
audit_3_5() {
  local loose
  need_audit_control
  loose=$(loose_audit_files)
  if [[ -z "$loose" ]]; then pass; fi
  fail "too open: ${loose//$'\n'/ }"
}
fix_3_5() {
  local dir
  /usr/sbin/chown root:wheel "$AUDIT_CONTROL"
  /bin/chmod 0440 "$AUDIT_CONTROL"
  dir=$(ac_value dir)
  if [[ -n "$dir" && -d "$dir" ]]; then
    # Files only: the folder itself must stay traversable for auditd.
    /usr/bin/find "$dir" -type f ! -name current -exec /usr/sbin/chown root:wheel {} + -exec /bin/chmod 0440 {} +
  fi
}

#@ 3.6 | L2 | system | Installed software is inventoried and reviewed
audit_3_6() {
  manual "review /Applications and brew list against the approved software list"
}

cb_main "$@"
