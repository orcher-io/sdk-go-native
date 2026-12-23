#!/usr/bin/env bash
# Checks that a platform's module compiles and holds a library for that platform.
#
#   scripts/check.sh [platform...]
#
# Without platforms it checks all of them.
set -euo pipefail
cd "$(dirname "$0")/.."
only=" $* "
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
go build -o "$work/platform" scripts/platform.go

while read -r platform _; do
  [[ $only == "  " || $only == *" $platform "* ]] || continue
  [[ -e $platform/go.mod ]] || { echo "$platform is missing"; exit 1; }
  (cd "$platform" && go vet .)
  gzip -dc "$platform/library.gz" >"$work/library"
  if ! holds=$("$work/platform" "$work/library" 2>&1) || [[ $holds != "$platform" ]]; then
    echo "$platform holds: $holds"; exit 1
  fi
  echo "$platform: $(du -k "$platform/library.gz" | cut -f1) KB"
done <scripts/platforms.txt
