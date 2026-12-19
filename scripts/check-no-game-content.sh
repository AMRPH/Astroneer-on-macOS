#!/bin/sh
set -eu

failed=0

scan_source() {
  find . \( -path './.git' -o -path './.build' -o -path './dist' \) -prune -o \
    -type f "$@" -print
}

forbidden=$(scan_source \( \
  -iname 'Astro.exe' -o \
  -iname 'Astro-Win64-Shipping.exe' -o \
  -iname 'AstroEA.exe' -o \
  -iname 'steam_api.dll' -o \
  -iname 'steam_api64.dll' -o \
  -iname '*.pak' \
\))
if [ -n "$forbidden" ]; then
  echo "Forbidden game files:" >&2
  echo "$forbidden" >&2
  failed=1
fi

large=$(scan_source -size +25M)
if [ -n "$large" ]; then
  echo "Unexpected files larger than 25 MB:" >&2
  echo "$large" >&2
  failed=1
fi

if [ "$failed" -ne 0 ]; then
  exit 1
fi
