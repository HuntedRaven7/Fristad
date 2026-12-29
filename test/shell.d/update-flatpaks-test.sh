#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT
stub_bin="$test_tmp/bin"
mkdir -p "$stub_bin"

cat >"$stub_bin/omarchy-cmd-missing" <<'SH'
#!/bin/bash
[[ $1 != "flatpak" ]]
SH
cat >"$stub_bin/flatpak" <<'SH'
#!/bin/bash
printf 'flatpak %s\n' "$*" >>"$FLATPAK_LOG"
case "$1 $2" in
  "list --app")
    [[ ${FLATPAK_FAIL_LIST:-0} != 1 ]] || exit 1
    printf '%s\n' "${FLATPAK_INSTALLED:-}"
    ;;
  "update --noninteractive")
    [[ ${FLATPAK_FAIL_UPDATE:-0} != 1 ]]
    ;;
esac
SH
chmod +x "$stub_bin/"*

run_step() {
  FLATPAK_LOG="$test_tmp/flatpak.log" \
    PATH="$stub_bin:$ROOT/bin:$PATH" \
    bash "$ROOT/bin/omarchy-update-flatpaks" >"$test_tmp/out" 2>"$test_tmp/err"
}

: >"$test_tmp/flatpak.log"
FLATPAK_INSTALLED="com.google.Chrome
com.discordapp.Discord" run_step
grep -Fxq 'flatpak update --noninteractive --app com.google.Chrome com.discordapp.Discord' "$test_tmp/flatpak.log" ||
  fail "only installed Fristad Flatpak preinstalls are updated" "$(cat "$test_tmp/flatpak.log")"
pass "installed Chrome and Discord Flatpaks are updated"

: >"$test_tmp/flatpak.log"
FLATPAK_INSTALLED="org.mozilla.firefox" run_step
! grep -q 'flatpak update' "$test_tmp/flatpak.log" || fail "unrelated Flatpaks are not updated" "$(cat "$test_tmp/flatpak.log")"
pass "a system without Fristad Flatpak preinstalls does nothing"

FLATPAK_FAIL_UPDATE=1 FLATPAK_INSTALLED="com.google.Chrome" run_step
grep -q 'Warning: Flatpak app update failed' "$test_tmp/err" ||
  fail "a Flatpak update failure warns" "$(cat "$test_tmp/err")"
pass "a Flatpak update failure warns without aborting the update"

FLATPAK_FAIL_LIST=1 run_step
grep -q 'Warning: could not list Flatpak apps' "$test_tmp/err" ||
  fail "a Flatpak listing failure warns" "$(cat "$test_tmp/err")"
pass "a Flatpak listing failure warns without aborting the update"
