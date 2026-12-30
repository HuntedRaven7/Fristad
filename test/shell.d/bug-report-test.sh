#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

redacted=$(USER=alice bash -c '
  printf "%s\n" \
    "alice logged in on 192.168.1.5 and 127.0.0.1" \
    "iface aa:bb:cc:dd:ee:ff fe80::1c2d:3e4f:5a6b:7c8d" \
    "Serial Number: ABC123XYZ" \
    "mail bob@example.com token=hunter2 Authorization: Bearer abc" \
    "/home/alice/.config/x at 12:30:45" \
    "sha 0123456789abcdef0123456789abcdef01234567" |
    "$1" --redact' _ "$ROOT/bin/fristad-bug-report")

for leak in 192.168.1.5 aa:bb:cc fe80:: ABC123XYZ bob@example hunter2 "Bearer abc" alice 0123456789abcdef; do
  if grep -qF -- "$leak" <<<"$redacted"; then
    fail "redaction removes $leak" "$redacted"
  fi
done
for kept in 127.0.0.1 12:30:45 ".config/x"; do
  grep -qF -- "$kept" <<<"$redacted" || fail "redaction keeps $kept" "$redacted"
done
pass "bug report redaction removes identifying values and keeps loopback, times and paths"
