#!/bin/bash
# Prints the next release tag (vX.Y.Z), or nothing if HEAD is already released.
set -euo pipefail

tags=$(git tag --list 'v*' --sort=v:refname --merged HEAD)
last=$(grep -xE 'v[0-9]+\.[0-9]+\.[0-9]+' <<<"$tags" | tail -n 1 || true)
if [[ -z "$last" ]]; then echo v1.0.0; exit 0; fi
if [[ -z "$(git rev-list --max-count=1 "$last..HEAD")" ]]; then exit 0; fi

subjects=$(git log --no-merges --format=%s "$last..HEAD")
bodies=$(git log --no-merges --format=%b "$last..HEAD")
IFS=. read -r major minor patch <<<"${last#v}"
if grep -qE '^[a-z]+(\([^)]*\))?!:' <<<"$subjects" || grep -q '^BREAKING CHANGE: ' <<<"$bodies"; then
  echo "v$((major + 1)).0.0"
elif grep -qE '^feat(\([^)]*\))?:' <<<"$subjects"; then
  echo "v$major.$((minor + 1)).0"
else
  echo "v$major.$minor.$((patch + 1))"
fi
