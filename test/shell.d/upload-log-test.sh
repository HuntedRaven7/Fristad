#!/bin/bash
set -euo pipefail

# shellcheck source=base-test.sh
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

SCRIPT="$ROOT/bin/fristad-upload-log"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/bin"

# Minimal PATH with no curl or journalctl: the retired command must not call
# any endpoint or gather logs.
for cmd in bash cat rm; do
  ln -s "$(command -v "$cmd")" "$work/bin/$cmd"
done

status=0
out=$(PATH="$work/bin" "$SCRIPT" this-boot 2>"$work/err") || status=$?
(( status == 1 )) || fail "retired upload-log exits 1" "$status"
[[ $out == "" ]] || fail "retired upload-log prints nothing to stdout" "$out"
grep -qF "does not operate a log upload service" "$work/err" ||
  fail "retired upload-log explains that logs stay local" "$(cat "$work/err")"
pass "fristad-upload-log is retired with a local-logs message"
