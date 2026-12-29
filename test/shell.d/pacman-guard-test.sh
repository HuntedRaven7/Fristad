#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

guard="$ROOT/bin/omarchy-update-pacman-guard"
hook="$ROOT/default/libalpm/hooks/00-omarchy-update-guard.hook"

run_guard() {
  OMARCHY_PACMAN_CMDLINE="$1" bash "$guard" >"$test_tmp/out" 2>"$test_tmp/err"
}

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

run_guard "pacman -Syu"
grep -qF 'ujust update' "$test_tmp/err" || fail "the guard points at ujust update" "$(cat "$test_tmp/err")"
! grep -qF 'sudo env OMARCHY_ALLOW_DIRECT_PACMAN' "$test_tmp/err" ||
  fail "the guard no longer asks users to bypass a hard block" "$(cat "$test_tmp/err")"
pass "a direct pacman sysupgrade warns about ujust update without blocking"

run_guard "pacman --sync --refresh --sysupgrade"
grep -qF 'ujust update' "$test_tmp/err" || fail "long-option sysupgrades warn too"
pass "long-option sysupgrade arguments also produce the warning"

run_guard "pacman -S vim"
[[ ! -s $test_tmp/err ]] || fail "single-package installs stay quiet" "$(cat "$test_tmp/err")"
pass "non-upgrade pacman commands stay quiet"

OMARCHY_UPDATE_PACMAN=1 OMARCHY_PACMAN_CMDLINE="pacman -Syu" bash "$guard" >"$test_tmp/out" 2>"$test_tmp/err"
[[ ! -s $test_tmp/err ]] || fail "the internal update helper stays quiet" "$(cat "$test_tmp/err")"
pass "update-owned pacman transactions stay quiet"

! grep -q '^AbortOnFail$' "$hook" || fail "the ALPM hook must not abort direct pacman upgrades"
grep -q '^Exec = /usr/bin/omarchy-update-pacman-guard$' "$hook" ||
  fail "the ALPM hook still runs the guard"
pass "the ALPM hook is warn-only"
