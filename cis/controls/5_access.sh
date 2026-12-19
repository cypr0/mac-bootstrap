#!/bin/bash
# CIS section 5: system access, authentication and authorization.
# Password rules 5.2.1-5.2.5 and 5.2.8 are set by the user profile. 5.2.7
# (expiry) is an exception; MB.3 checks the password against breaches instead.
# shellcheck source=../lib/control.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)/lib/control.sh"

# --- 5.1 File system permissions and integrity ---------------------------------

insecure_homes() {
  /usr/bin/find /System/Volumes/Data/Users -mindepth 1 -maxdepth 1 -type d \
    ! -perm 700 ! -perm 710 ! -perm 711 ! -name Shared ! -name Guest 2>/dev/null || true
}

#@ 5.1.1 | L1 | system | Home folders are not readable by other users
audit_5_1_1() {
  local homes
  homes=$(insecure_homes)
  if [[ -z "$homes" ]]; then pass; fi
  fail "open home folders: ${homes//$'\n'/ }"
}
fix_5_1_1() {
  # The audit checks the home folder itself. Closing it blocks every path
  # below it, so a recursive chmod (which would also rewrite subfolders that
  # macOS manages, such as Public) is not needed.
  local home
  while IFS= read -r home; do
    [[ -n "$home" && ! -L "$home" ]] || continue
    /bin/chmod -h og-rwx "$home"
    info "closed $home"
  done <<<"$(insecure_homes)"
}

#@ 5.1.2 | L1 | system | System Integrity Protection is on
audit_5_1_2() {
  local out
  out=$(/usr/bin/csrutil status 2>/dev/null) || true
  if [[ "$out" == *"status: enabled."* ]]; then pass; fi
  fail "${out:-csrutil gave no answer}; enable it from Recovery"
}

#@ 5.1.3 | L1 | system | Apple Mobile File Integrity is on
audit_5_1_3() {
  local nvram
  nvram=$(/usr/sbin/nvram -p 2>/dev/null) || true
  if /usr/bin/grep -q 'amfi_get_out_of_my_way=1' <<<"$nvram"; then
    fail "boot-args disable AMFI; investigate and clear them from Recovery"
  fi
  pass
}

#@ 5.1.4 | L1 | system | Signed System Volume is on
audit_5_1_4() {
  local out
  out=$(/usr/bin/csrutil authenticated-root status 2>/dev/null) || true
  if [[ "$out" == *"status: enabled"* ]]; then pass; fi
  fail "${out:-csrutil gave no answer}; treat this Mac as compromised"
}

writable_apps() {
  /usr/bin/find /System/Volumes/Data/Applications -iname '*.app' -type d -perm -2 2>/dev/null |
    /usr/bin/grep -v 'Xcode.app' || true
}

#@ 5.1.5 | L1 | system | Applications are not writable by everyone
audit_5_1_5() {
  local apps
  apps=$(writable_apps)
  if [[ -z "$apps" ]]; then pass; fi
  fail "world-writable: ${apps//$'\n'/ }"
}
fix_5_1_5() {
  local app
  while IFS= read -r app; do
    [[ -n "$app" && ! -L "$app" ]] || continue
    /bin/chmod -R o-w "$app"
    info "fixed $app"
  done <<<"$(writable_apps)"
}

writable_system_dirs() {
  /usr/bin/find /System/Volumes/Data/System -type d -perm -2 2>/dev/null |
    /usr/bin/grep -vE 'downloadDir|locks' || true
}

#@ 5.1.6 | L1 | system | No world-writable folders under /System
audit_5_1_6() {
  local dirs
  dirs=$(writable_system_dirs)
  if [[ -z "$dirs" ]]; then pass; fi
  fail "world-writable: ${dirs//$'\n'/ }"
}
fix_5_1_6() {
  local dir
  while IFS= read -r dir; do
    [[ -n "$dir" && ! -L "$dir" ]] || continue
    /bin/chmod -h o-w "$dir"
    info "fixed $dir"
  done <<<"$(writable_system_dirs)"
}

writable_library_dirs() {
  # Sticky folders (such as caches shared by design) and SIP-managed ones are fine.
  /usr/bin/find /Library -type d -perm -002 ! -perm -1000 ! -xattrname com.apple.rootless 2>/dev/null |
    /usr/bin/grep -v '^/Library/AppStore' || true
}

#@ 5.1.7 | L2 | system | No world-writable folders under /Library
audit_5_1_7() {
  local dirs
  dirs=$(writable_library_dirs)
  if [[ -z "$dirs" ]]; then pass; fi
  fail "world-writable: ${dirs//$'\n'/ }"
}
fix_5_1_7() {
  local dir
  while IFS= read -r dir; do
    [[ -n "$dir" && ! -L "$dir" ]] || continue
    /bin/chmod -h o-w "$dir"
    info "fixed $dir"
  done <<<"$(writable_library_dirs)"
}

# --- 5.2 Password policy ----------------------------------------------------------

#@ 5.2.6 | L2 | system | Passwords need upper and lower case letters
audit_5_2_6() {
  local policies value
  policies=$(/usr/bin/pwpolicy -getaccountpolicies 2>/dev/null) || true
  value=$(/usr/bin/awk '/minimumMixedCaseCharacters/ { getline; gsub(/<[^>]*>|[[:space:]]/, ""); print; exit }' <<<"$policies")
  if [[ "$value" =~ ^[0-9]+$ ]] && ((value >= 1)); then pass; fi
  fail "no mixed-case rule in the account policies"
}
fix_5_2_6() {
  # Profiles have no key for this rule, so CIS uses pwpolicy. Applies at the
  # next password change.
  /usr/bin/pwpolicy -n /Local/Default -setglobalpolicy "requiresMixedCase=1" >/dev/null
}

# --- 5.3 Encryption -------------------------------------------------------------

# Prints "<identifier>|<name>|<mount point>|<read-only>|<FileVault>" per volume.
volume_facts() {
  local id facts
  for id in "$@"; do
    facts=$(/usr/sbin/diskutil info "$id" 2>/dev/null) || continue
    /usr/bin/awk -F': +' -v id="$id" '
      /^ *Volume Name:/       { name = $2 }
      /^ *Mount Point:/       { mount = $2 }
      /^ *Volume Read-Only:/  { ro = $2 }
      /^ *FileVault:/         { fv = $2 }
      END { print id "|" name "|" mount "|" ro "|" fv }' <<<"$facts"
  done
}

#@ 5.3.1 | L1 | system | Internal APFS volumes with user data are encrypted
audit_5_3_1() {
  local ids name fv bad=0
  ids=$(/usr/sbin/diskutil list internal | /usr/bin/awk '/APFS Volume/ { print $NF }')
  # shellcheck disable=SC2086 # one identifier per word
  while IFS='|' read -r _ name _ _ fv; do
    case "$name" in Preboot|Recovery|VM|Update|xART|Hardware|iSCPreboot|"") continue ;; esac
    if [[ "$fv" != Yes ]]; then info "not encrypted: $name"; bad=1; fi
  done <<<"$(volume_facts $ids)"
  if [[ $bad -eq 0 ]]; then pass; fi
  fail
}

#@ 5.3.2 | L1 | system | Writable external APFS and HFS+ volumes are encrypted
audit_5_3_2() {
  # Report only: encrypting means erasing or converting the disk.
  local ids name mount ro fv seen=0 bad=0
  ids=$(/usr/sbin/diskutil list external 2>/dev/null | /usr/bin/awk '/APFS Volume|Apple_HFS/ { print $NF }') || true
  # shellcheck disable=SC2086 # one identifier per word
  while IFS='|' read -r _ name mount ro fv; do
    [[ -n "$mount" && "$mount" != "Not applicable"* && "$ro" != Yes* ]] || continue
    seen=1
    if [[ "$fv" == Yes ]]; then
      info "encrypted: $name"
    else
      info "NOT encrypted: $name ($mount)"
      bad=1
    fi
  done <<<"$(volume_facts $ids)"
  if [[ $seen -eq 0 ]]; then not_applicable "no writable external volume mounted"; fi
  if [[ $bad -eq 0 ]]; then pass; fi
  fail
}

#@ 5.3.3 | L2 | system | Connected FAT32 and exFAT drives are reviewed
audit_5_3_3() {
  local mounts
  mounts=$(/sbin/mount | /usr/bin/awk '/\((msdos|exfat)/ { print $3 }') || true
  if [[ -z "$mounts" ]]; then not_applicable "no FAT or exFAT volume mounted"; fi
  manual "unencrypted file systems mounted: ${mounts//$'\n'/ }"
}

# --- 5.4-5.11 Accounts and sudo ------------------------------------------------

sudoers_dir_ok() {
  [[ "$(/usr/bin/stat -f '%Su:%Sg' /etc/sudoers.d)" == root:wheel ]]
}

#@ 5.4 | L1 | system | sudo asks for the password every time (timeout 0)
audit_5_4() {
  if ! sudoers_dir_ok; then fail "/etc/sudoers.d is not owned by root:wheel"; fi
  if /usr/bin/grep -q 'Authentication timestamp timeout: 0.0 minutes' <<<"$(sudo_settings)"; then pass; fi
  fail "sudo caches the password"
}
fix_5_4() {
  /usr/sbin/chown root:wheel /etc/sudoers.d
  sudoers_ensure 'Defaults timestamp_timeout=0'
}

#@ 5.5 | L1 | system | sudo keeps a separate timestamp per terminal
audit_5_5() {
  if /usr/bin/grep -q 'Type of authentication timestamp record: tty' <<<"$(sudo_settings)"; then pass; fi
  fail "sudo timestamps are not per tty"
}
fix_5_5() {
  sudoers_ensure 'Defaults timestamp_type=tty'
}

#@ 5.6 | L1 | system | The root account is disabled
audit_5_6() {
  local out
  out=$(/usr/bin/dscl . -read /Users/root AuthenticationAuthority 2>&1) || true
  if [[ "$out" == *"No such key"* ]]; then pass; fi
  fail "root has an AuthenticationAuthority (it can log in)"
}
fix_5_6() {
  /usr/bin/fdesetup remove -user root 2>/dev/null || true
  /usr/bin/dscl . -delete /Users/root AuthenticationAuthority
}

#@ 5.7 | L1 | system | Admins cannot unlock another user's locked session
audit_5_7() {
  local rule
  rule=$(/usr/bin/security authorizationdb read system.login.screensaver 2>/dev/null) || true
  if [[ "$(/usr/bin/awk -F'[<>]' '$3 == "authenticate-session-owner" { n++ } END { print n + 0 }' <<<"$rule")" -ge 1 ]]; then
    pass
  fi
  fail "the screen saver rule lets other accounts unlock"
}
fix_5_7() {
  /usr/bin/security authorizationdb write system.login.screensaver authenticate-session-owner >/dev/null 2>&1
  # The rule above turns off Touch ID for unlocking; CIS documents this key
  # to turn it back on, which keeps unlocking limited to the session owner.
  /usr/bin/defaults write /Library/Preferences/com.apple.loginwindow screenUnlockMode -int 1
}

readonly BANNER_SOURCE_REL=cis/files/PolicyBanner.txt

#@ 5.8 | L2 | system | A login window banner is shown
audit_5_8() {
  local f
  for f in /Library/Security/PolicyBanner.txt /Library/Security/PolicyBanner.rtf /Library/Security/PolicyBanner.rtfd; do
    if [[ -e "$f" ]]; then
      if [[ "$(/usr/bin/stat -f '%Lp' "$f")" =~ [4567]$ ]]; then pass "$f"; fi
      fail "$f is not readable by everyone, so it is not shown"
    fi
  done
  fail "no PolicyBanner file in /Library/Security"
}
fix_5_8() {
  if [[ ! -e /Library/Security/PolicyBanner.txt && ! -e /Library/Security/PolicyBanner.rtf && ! -e /Library/Security/PolicyBanner.rtfd ]]; then
    /usr/bin/install -o root -g wheel -m 0644 "$CB_REPO/$BANNER_SOURCE_REL" /Library/Security/PolicyBanner.txt
  else
    /bin/chmod o+r /Library/Security/PolicyBanner.*
  fi
}

#@ 5.9 | L1 | system | No leftover Guest home folder
audit_5_9() {
  if [[ -e /Users/Guest ]]; then
    fail "/Users/Guest exists; review its contents, then remove it"
  fi
  pass
}

#@ 5.10 | L1 | system | XProtect is running
audit_5_10() {
  local status version
  status=$(/usr/bin/xprotect status 2>/dev/null) || true
  version=$(/usr/bin/xprotect version 2>/dev/null | /usr/bin/head -1) || true
  info "${version:-version unknown}"
  if [[ "$status" == *"launch scans: enabled"* && "$status" == *"background scans: enabled"* ]]; then
    pass
  fi
  fail "XProtect is not fully enabled; with SIP on this means compromise"
}

#@ 5.11 | L1 | system | sudo logs every allowed command
audit_5_11() {
  if /usr/bin/grep -q 'Log when a command is allowed by sudoers' <<<"$(sudo_settings)"; then pass; fi
  fail "sudo does not log allowed commands"
}
fix_5_11() {
  sudoers_ensure 'Defaults log_allowed'
}

cb_main "$@"
