#!/usr/bin/env bash
# Checks that a platform's module compiles and holds a library for that platform.
#
#   scripts/check.sh [platform...]
#
# Without platforms it checks all of them.
set -euo pipefail
cd "$(dirname "$0")/.."
only=" $* "
library=$(mktemp)
trap 'rm -f "$library"' EXIT

while read -r platform target _; do
  [[ $only == "  " || $only == *" $platform "* ]] || continue
  [[ -e $platform/go.mod ]] || { echo "$platform is missing"; exit 1; }
  (cd "$platform" && go vet .)
  # Not through a pipe: file stops reading early, and gzip then fails.
  gzip -dc "$platform/library.gz" >"$library"
  kind=$(file -b "$library")
  case $target in
    x86_64-*-linux-*) want='ELF 64-bit.*x86-64' ;;
    aarch64-*-linux-*) want='ELF 64-bit.*aarch64' ;;
    x86_64-apple-*) want='Mach-O 64-bit.*x86_64' ;;
    aarch64-apple-*) want='Mach-O 64-bit.*arm64' ;;
    x86_64-pc-windows-*) want='PE32\+.*x86-64' ;;
    aarch64-pc-windows-*) want='PE32\+.*[Aa]arch64' ;;
  esac
  [[ $kind =~ $want ]] || { echo "$platform holds: $kind"; exit 1; }
  echo "$platform: $(du -k "$platform/library.gz" | cut -f1) KB, $kind" | cut -c1-120
done <scripts/platforms.txt
