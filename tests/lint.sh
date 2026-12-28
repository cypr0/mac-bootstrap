#!/bin/bash
# Static checks for this repository; run locally and in CI.
#
#   tests/lint.sh                      all checks
#   BASE_REF=origin/main tests/lint.sh also checks that every changed profile
#                                      has a new top-level PayloadUUID
#
# Needs: bash, shellcheck, plutil and PlistBuddy (macOS).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

rc=0
problem() { printf 'FAIL: %s\n' "$*"; rc=1; }

scripts=(bootstrap.sh lib/common.sh cis/cis.sh cis/password-breach-check.sh cis/lib/control.sh cis/controls/*.sh tests/lint.sh tests/next-version.sh)

echo "--- syntax (/bin/bash $(/bin/bash -c 'echo $BASH_VERSION'))"
for f in "${scripts[@]}"; do
  /bin/bash -n "$f" || problem "syntax: $f"
done

echo "--- shellcheck"
shellcheck --version | sed -n 2p
shellcheck -s bash "${scripts[@]}" || problem "shellcheck"

echo "--- python"
python3 -m py_compile profiles/mailu/render_profile.py || problem "profiles/mailu/render_profile.py"

echo "--- control catalogue"
ids=$(awk '/^#@ / { sub(/^#@ /, ""); split($0, p, /[[:space:]]*[|][[:space:]]*/); print p[1] }' cis/controls/*.sh)
dups=$(sort <<<"$ids" | uniq -d)
[[ -z "$dups" ]] || problem "duplicate control ids: $dups"
for id in $ids; do
  grep -q "^audit_${id//./_}()" cis/controls/*.sh || problem "no audit function for $id"
done
while read -r fn; do
  grep -qx "${fn//_/.}" <<<"$ids" || problem "function for ${fn//_/.} has no #@ annotation"
done <<<"$(awk -F'(' '/^(audit|fix)_[A-Za-z0-9_]+\(\)/ { sub(/^(audit|fix)_/, "", $1); print $1 }' cis/controls/*.sh | sort -u)"
echo "$(wc -l <<<"$ids" | tr -d ' ') controls"

echo "--- tailoring"
awk -F'\t' 'NR == 1 { next } NF != 3 || $2 != "exclude" || $3 == "" { printf "line %d: want <id>\\texclude\\t<reason>\n", NR; bad = 1 } END { exit bad }' \
  cis/tailoring.tsv || problem "cis/tailoring.tsv"

echo "--- profiles"
uuids=""
for f in profiles/*.mobileconfig; do
  plutil -lint -s "$f" || problem "invalid plist: $f"
  for key in PayloadIdentifier PayloadUUID PayloadDisplayName; do
    /usr/libexec/PlistBuddy -c "Print :$key" "$f" >/dev/null 2>&1 || problem "$f has no $key"
  done
  uuids="$uuids$(grep -A1 '<key>PayloadUUID</key>' "$f" | grep -o '[0-9A-Fa-f-]\{36\}')"$'\n'
done
dup_uuids=$(sort <<<"$uuids" | grep . | uniq -d)
[[ -z "$dup_uuids" ]] || problem "PayloadUUIDs used twice: $dup_uuids"

if [[ -n "${BASE_REF:-}" ]]; then
  echo "--- changed profiles have a new PayloadUUID (against $BASE_REF)"
  # Against the merge base and the working tree, so uncommitted edits count too.
  base=$(git merge-base "$BASE_REF" HEAD)
  for f in $(git diff --name-only "$base" -- 'profiles/*.mobileconfig'); do
    [[ -f "$f" ]] || continue
    old=$(git show "$base:$f" 2>/dev/null | plutil -extract PayloadUUID raw -o - - 2>/dev/null) || continue
    new=$(plutil -extract PayloadUUID raw -o - "$f")
    [[ "$old" != "$new" ]] || problem "$f changed but kept PayloadUUID $new; installed copies would look current"
  done
fi

echo
if [[ $rc -eq 0 ]]; then echo "all checks passed"; fi
exit "$rc"
