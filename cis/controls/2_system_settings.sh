#!/bin/bash
# CIS section 2: system settings that the configuration profiles cannot set.
# shellcheck source=../lib/control.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)/lib/control.sh"

# --- 2.3.2 Date & Time ---------------------------------------------------------

#@ 2.3.2.1 | L1 | system | Set time and date automatically is on
audit_2_3_2_1() {
  local out
  out=$(/usr/sbin/systemsetup -getusingnetworktime 2>&1) || true
  info "$out"
  if [[ "$out" == *": On"* ]]; then pass; fi
  fail
}
fix_2_3_2_1() {
  /usr/sbin/systemsetup -setusingnetworktime on >/dev/null
}

#@ 2.3.2.2 | L1 | system | The time service (timed) is running
audit_2_3_2_2() {
  # No automatic fix: a disabled timed means the system was tampered with.
  local out state
  out=$(/bin/launchctl print system/com.apple.timed 2>/dev/null) || true
  state=$(/usr/bin/sed -nE 's/^[[:space:]]*state = (.*)$/\1/p' <<<"$out" | /usr/bin/head -1)
  if [[ "$state" == running ]]; then pass "timed: running"; fi
  fail "timed: ${state:-not loaded}; investigate before trusting this Mac"
}

# --- 2.3.3 Sharing -------------------------------------------------------------

#@ 2.3.3.1 | L1 | system | Screen Sharing is off
audit_2_3_3_1() {
  if service_loaded com.apple.screensharing; then fail "screensharing is loaded"; fi
  pass
}
fix_2_3_3_1() { service_off com.apple.screensharing; }

#@ 2.3.3.2 | L1 | system | File Sharing (SMB) is off
audit_2_3_3_2() {
  if service_loaded com.apple.smbd; then fail "smbd is loaded"; fi
  pass
}
fix_2_3_3_2() { service_off com.apple.smbd; }

#@ 2.3.3.3 | L1 | system | Printer Sharing is off
audit_2_3_3_3() {
  local out
  out=$(/usr/sbin/cupsctl 2>/dev/null) || true
  if /usr/bin/grep -qx '_share_printers=0' <<<"$out"; then pass; fi
  fail "CUPS shares printers"
}
fix_2_3_3_3() { /usr/sbin/cupsctl --no-share-printers; }

#@ 2.3.3.4 | L1 | system | Remote Login (SSH) is off
audit_2_3_3_4() {
  # CIS wants an explicit launchd override, not only a stopped sshd.
  if service_loaded com.openssh.sshd; then fail "sshd is loaded"; fi
  if ! service_disabled com.openssh.sshd; then fail "sshd has no disabled override"; fi
  pass
}
fix_2_3_3_4() { service_off com.openssh.sshd; }

#@ 2.3.3.5 | L1 | system | Remote Management (ARD) is off
audit_2_3_3_5() {
  if /usr/bin/pgrep -qx ARDAgent; then fail "ARDAgent is running"; fi
  pass
}
fix_2_3_3_5() {
  /System/Library/CoreServices/RemoteManagement/ARDAgent.app/Contents/Resources/kickstart \
    -deactivate -stop >/dev/null
}

#@ 2.3.3.6 | L1 | system | Remote Apple Events are off
audit_2_3_3_6() {
  if service_loaded com.apple.AEServer; then fail "AEServer is loaded"; fi
  pass
}
fix_2_3_3_6() { service_off com.apple.AEServer; }

#@ 2.3.3.10 | L1 | user | Bluetooth Sharing is off
audit_2_3_3_10() {
  local value
  value=$(user_default -currentHost read com.apple.Bluetooth PrefKeyServicesEnabled)
  if [[ "$value" == 0 ]]; then pass; fi
  fail "PrefKeyServicesEnabled=${value:-unset}"
}
fix_2_3_3_10() {
  as_user /usr/bin/defaults -currentHost write com.apple.Bluetooth PrefKeyServicesEnabled -bool false
}

#@ 2.3.3.11 | L2 | system | Computer name contains no personal or organisational data
audit_2_3_3_11() {
  info "ComputerName:  $(/usr/sbin/scutil --get ComputerName 2>/dev/null || true)"
  info "LocalHostName: $(/usr/sbin/scutil --get LocalHostName 2>/dev/null || true)"
  manual "review the names; change them in System Settings > General > Sharing"
}

# --- 2.3.4 Time Machine --------------------------------------------------------

#@ 2.3.4.2 | L1 | system | Time Machine destinations are encrypted
audit_2_3_4_2() {
  # Report only: encrypting a destination means erasing or converting it.
  local plist=/Library/Preferences/com.apple.TimeMachine.plist out
  if ! out=$(/usr/bin/defaults read "$plist" 2>/dev/null); then
    manual "cannot read $plist (grant Full Disk Access to the terminal to check)"
  fi
  if ! /usr/bin/grep -q 'Destinations' <<<"$out"; then
    not_applicable "no Time Machine destination configured"
  fi
  if /usr/bin/grep -q 'NotEncrypted' <<<"$out"; then
    fail "at least one destination is not encrypted"
  fi
  pass
}

# --- 2.6 Privacy & Security ----------------------------------------------------

#@ 2.6.1.1 | L2 | system | Location Services are on
audit_2_6_1_1() {
  local value
  if ! service_loaded com.apple.locationd; then fail "locationd is not loaded"; fi
  value=$(/usr/bin/sudo -u _locationd /usr/bin/defaults -currentHost read com.apple.locationd LocationServicesEnabled 2>/dev/null) || true
  if [[ "$value" == 1 ]]; then pass; fi
  fail "LocationServicesEnabled=${value:-unset}"
}
fix_2_6_1_1() {
  /usr/bin/sudo -u _locationd /usr/bin/defaults -currentHost write com.apple.locationd LocationServicesEnabled -bool true
  /bin/launchctl kickstart -k system/com.apple.locationd
}

#@ 2.6.1.2 | L2 | system | Location icon shows when system services use the location
audit_2_6_1_2() {
  local value
  value=$(system_default /Library/Preferences/com.apple.locationmenu ShowSystemServices)
  if [[ "$value" == 1 ]]; then pass; fi
  fail "ShowSystemServices=${value:-unset}"
}
fix_2_6_1_2() {
  /usr/bin/defaults write /Library/Preferences/com.apple.locationmenu ShowSystemServices -bool true
}

# Authorization rights that guard system-wide settings panes.
readonly PREF_RIGHTS="system.preferences system.preferences.energysaver system.preferences.network system.preferences.printing system.preferences.sharing system.preferences.softwareupdate system.preferences.startupdisk system.preferences.timemachine"

# Prints "<key>=<value>" for the keys CIS checks on one authorization right.
right_state() {
  local right=$1 tmp key value
  tmp=$(/usr/bin/mktemp)
  /usr/bin/security -q authorizationdb read "$right" >"$tmp" 2>/dev/null || true
  for key in shared group authenticate-user session-owner; do
    value=$(/usr/libexec/PlistBuddy -c "Print :$key" "$tmp" 2>/dev/null) || true
    printf '%s=%s\n' "$key" "$value"
  done
  /bin/rm -f "$tmp"
}

#@ 2.6.8 | L1 | system | An administrator password is required for system-wide settings
audit_2_6_8() {
  local right state bad=0
  for right in $PREF_RIGHTS; do
    state=$(right_state "$right")
    if [[ "$state" != $'shared=false\ngroup=admin\nauthenticate-user=true\nsession-owner=false' ]]; then
      info "$right: ${state//$'\n'/ }"
      bad=1
    fi
  done
  if [[ $bad -eq 0 ]]; then pass; fi
  fail
}
fix_2_6_8() {
  local right tmp key type value
  for right in $PREF_RIGHTS; do
    tmp=$(/usr/bin/mktemp)
    /usr/bin/security -q authorizationdb read "$right" >"$tmp"
    while read -r key type value; do
      if /usr/libexec/PlistBuddy -c "Print :$key" "$tmp" >/dev/null 2>&1; then
        /usr/libexec/PlistBuddy -c "Set :$key $value" "$tmp"
      else
        /usr/libexec/PlistBuddy -c "Add :$key $type $value" "$tmp"
      fi
    done <<'EOF'
class string user
group string admin
shared bool false
authenticate-user bool true
session-owner bool false
EOF
    /usr/bin/security -q authorizationdb write "$right" <"$tmp"
    /bin/rm -f "$tmp"
  done
}

# --- 2.7 Desktop & Dock --------------------------------------------------------

#@ 2.7.1 | L1 | user | No hot corner turns the screen saver off
audit_2_7_1() {
  local corner value bad=0
  for corner in tl tr bl br; do
    value=$(user_default read com.apple.dock "wvous-$corner-corner")
    if [[ "$value" == 6 ]]; then
      info "corner $corner disables the screen saver"
      bad=1
    fi
  done
  if [[ $bad -eq 0 ]]; then pass; fi
  fail
}
fix_2_7_1() {
  local corner
  for corner in tl tr bl br; do
    if [[ "$(user_default read com.apple.dock "wvous-$corner-corner")" == 6 ]]; then
      as_user /usr/bin/defaults delete com.apple.dock "wvous-$corner-corner"
      as_user /usr/bin/defaults delete com.apple.dock "wvous-$corner-modifier" 2>/dev/null || true
    fi
  done
  as_user /usr/bin/killall Dock 2>/dev/null || true
}

# --- 2.10 Energy ---------------------------------------------------------------

#@ 2.10.1 | L2 | system | Sleep and display sleep are on for battery power
audit_2_10_1() {
  local batt settings sleep display idle
  batt=$(/usr/bin/pmset -g batt 2>/dev/null) || true
  if [[ "$batt" != *InternalBattery* ]]; then not_applicable "no battery"; fi
  # "pmset -b -g" ignores -b, so read the battery section of the full list.
  settings=$(/usr/bin/pmset -g custom 2>/dev/null |
    /usr/bin/awk '/^Battery Power:/ { on = 1; next } /^[^ ]/ { on = 0 } on') || true
  sleep=$(/usr/bin/awk '$1 == "sleep" { print $2; exit }' <<<"$settings")
  display=$(/usr/bin/awk '$1 == "displaysleep" { print $2; exit }' <<<"$settings")
  info "battery: sleep=${sleep:-?} displaysleep=${display:-?}"
  if [[ "$sleep" =~ ^[0-9]+$ && "$display" =~ ^[0-9]+$ ]] &&
    ((sleep >= 1 && sleep <= 15 && display >= 1 && display <= 10 && display <= sleep)); then
    pass
  fi
  # CIS accepts this control when the screen saver starts within 15 minutes.
  if [[ -n "$CB_USER" ]]; then
    idle=$(system_default "/Library/Managed Preferences/$CB_USER/com.apple.screensaver" idleTime)
    if [[ "$idle" =~ ^[0-9]+$ ]] && ((idle >= 1 && idle <= 900)); then
      pass "screen saver starts after ${idle}s (enforced by profile), which satisfies CIS"
    fi
  fi
  fail
}
fix_2_10_1() {
  /usr/bin/pmset -b sleep 15 displaysleep 10
}

# --- 2.12 Users & Groups -------------------------------------------------------

#@ 2.12.1 | L1 | system | No user account has a password hint
audit_2_12_1() {
  local users
  users=$(/usr/bin/dscl . -list /Users hint 2>/dev/null | /usr/bin/awk 'NF > 1 { print $1 }') || true
  if [[ -z "$users" ]]; then pass; fi
  fail "accounts with a password hint: ${users//$'\n'/ }"
}
fix_2_12_1() {
  local user
  for user in $(/usr/bin/dscl . -list /Users hint | /usr/bin/awk 'NF > 1 { print $1 }'); do
    /usr/bin/dscl . -delete "/Users/$user" hint
    info "removed the hint of $user"
  done
}

#@ 2.12.2 | L1 | system | Touch ID settings match policy
audit_2_12_2() {
  manual "review System Settings > Touch ID & Password"
}

# --- 2.13 Lock screen & guest --------------------------------------------------

#@ 2.13.2 | L1 | system | Guests cannot access shared folders
audit_2_13_2() {
  local out
  out=$(/usr/sbin/sysadminctl -smbGuestAccess status 2>&1) || true
  if [[ "$out" == *"SMB guest access disabled"* ]]; then pass; fi
  fail "${out##*] }"
}
fix_2_13_2() {
  /usr/sbin/sysadminctl -smbGuestAccess off 2>/dev/null
}

cb_main "$@"
