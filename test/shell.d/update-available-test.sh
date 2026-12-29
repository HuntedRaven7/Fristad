#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT
stub_bin="$test_tmp/bin"
mkdir -p "$stub_bin"

cat >"$stub_bin/checkupdates" <<'SH'
#!/bin/bash
case "${TEST_CHECKUPDATES:-updates}" in
  updates)
    printf 'linux 6.1-1 -> 6.1-2\nfristad 1.0.0-1 -> 1.0.1-1\n'
    exit 0
    ;;
  arch-only)
    printf 'linux 6.1-1 -> 6.1-2\n'
    exit 0
    ;;
  none)
    exit 2
    ;;
  fail)
    echo "check failed" >&2
    exit 1
    ;;
esac
SH
chmod +x "$stub_bin/checkupdates"

run_checker() {
  PATH="$stub_bin:$ROOT/bin:$PATH" bash "$ROOT/bin/omarchy-update-available"
}

capture_checker() {
  set +e
  (export "$@"; run_checker) >"$test_tmp/out" 2>"$test_tmp/err"
  local status=$?
  set -e
  return "$status"
}

if capture_checker TEST_CHECKUPDATES=updates; then
  status=0
else
  status=$?
fi
(( status == 0 )) || fail "available Gems/Arch updates exit 0"
grep -q '^fristad ' "$test_tmp/out" || fail "Gems updates are reported" "$(cat "$test_tmp/out")"
grep -q '^linux ' "$test_tmp/out" || fail "Arch updates are reported" "$(cat "$test_tmp/out")"
pass "the indicator reports available Gems and Arch updates"

if capture_checker TEST_CHECKUPDATES=arch-only; then
  status=0
else
  status=$?
fi
(( status == 0 )) || fail "available rolling Arch updates exit 0"
grep -q '^linux ' "$test_tmp/out" || fail "rolling Arch updates are reported" "$(cat "$test_tmp/out")"
pass "rolling Arch updates light up the indicator even without a Fristad package update"

if capture_checker TEST_CHECKUPDATES=none; then
  status=0
else
  status=$?
fi
(( status == 1 )) || fail "no updates exits 1"
grep -qx 'Fristad is up to date' "$test_tmp/out" || fail "up-to-date message" "$(cat "$test_tmp/out")"
pass "an up-to-date system reports no updates"

if capture_checker TEST_CHECKUPDATES=fail; then
  status=0
else
  status=$?
fi
(( status == 2 )) || fail "a failed check exits 2"
[[ -s $test_tmp/err ]] || fail "a failed check explains itself on stderr"
pass "a failed check reports exit 2 so the indicator keeps its previous state"
