#!/bin/bash
# Checks the login password against the Pwned Passwords list of Have I Been
# Pwned. The password never leaves this Mac: only the first five hex digits of
# its SHA-1 hash are sent (k-anonymity), and the match happens locally. A clean
# result is recorded with its date for CIS control MB.3; nothing about the
# password is stored.
#
# This replaces forced password expiry (CIS 5.2.7, see cis/tailoring.tsv): the
# password is changed when it shows up in a breach, not on a timer.
#
# Usage: cis/password-breach-check.sh            (asks for the password)
#        <password source> | cis/password-breach-check.sh
set -euo pipefail
umask 077

if [[ $EUID -eq 0 ]]; then
  echo "run this as yourself, not as root" >&2
  exit 64
fi

state_dir="$HOME/Library/Application Support/mac-bootstrap"
stamp="$state_dir/password-check"

if [[ -t 0 ]]; then
  printf 'Login password for %s (not shown, not stored): ' "$USER" >&2
fi
IFS= read -rs pw || true
[[ -t 0 ]] && echo >&2
if [[ -z "$pw" ]]; then
  echo "no password entered" >&2
  exit 64
fi
# printf is a shell builtin, so the password never appears in a process list.
digest=$(printf '%s' "$pw" | /usr/bin/shasum -a 1 | /usr/bin/awk '{ print toupper($1) }')
pw=""
unset pw
prefix=${digest:0:5}
suffix=${digest:5}

if ! range=$(/usr/bin/curl -fsS --proto '=https' --tlsv1.2 --max-time 20 \
  -A 'mac-bootstrap' -H 'Add-Padding: true' \
  "https://api.pwnedpasswords.com/range/$prefix"); then
  echo "could not reach the Pwned Passwords service; nothing recorded" >&2
  exit 70
fi

# Lines are "SUFFIX:COUNT" with CRLF endings; padding lines have count 0.
count=$(/usr/bin/awk -F: -v s="$suffix" '{ sub(/\r$/, "") } toupper($1) == s { print $2; exit }' <<<"$range")
if [[ "$count" =~ ^[0-9]+$ ]] && ((count > 0)); then
  printf 'This password appears %s times in known breaches. Change it now in System Settings > Users & Groups.\n' "$count" >&2
  exit 1
fi

/bin/mkdir -p "$state_dir"
/bin/date +%s >"$stamp.tmp"
/bin/mv -f "$stamp.tmp" "$stamp"
echo "Not found in known breaches. Recorded today's date for CIS control MB.3."
