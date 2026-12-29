#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT
root="$test_tmp/root"
mkdir -p "$root/bin" "$root/default/pacman" "$root/install/helpers" "$test_tmp/home"

cp "$ROOT/bin/omarchy-channel-set" "$root/bin/"
cp "$ROOT/install/helpers/pacman.sh" "$root/install/helpers/"
cat >"$root/bin/omarchy-update" <<'SH'
#!/bin/bash
printf "update %s\n" "$*" >>"$LOG"
SH
chmod +x "$root/bin/omarchy-update"
: >"$root/default/pacman/pacman-stable.conf"
: >"$root/default/pacman/mirrorlist-stable"
: >"$root/default/pacman/pacman-testing.conf"
: >"$root/default/pacman/mirrorlist-testing"

stub_bin="$test_tmp/bin"
mkdir -p "$stub_bin"
log="$test_tmp/log"

write_stub() {
  local name=$1 body=$2
  cat >"$stub_bin/$name" <<<"$body"
  chmod +x "$stub_bin/$name"
}

write_stub omarchy-hw-platform '#!/bin/bash
echo x86
'
write_stub omarchy-refresh-pacman '#!/bin/bash
printf "refresh %s\n" "$*" >>"$LOG"
[[ ${TEST_REFRESH_FAIL:-0} != 1 ]]
'
write_stub omarchy-snapshot '#!/bin/bash
printf "snapshot %s\n" "$*" >>"$LOG"
exit "${TEST_SNAPSHOT_RC:-0}"
'
write_stub sudo '#!/bin/bash
printf "sudo %s\n" "$*" >>"$LOG"
[[ ${TEST_SWAP_FAIL:-0} != 1 ]]
'
write_stub pacman '#!/bin/bash
[[ $1 == "-Qq" ]] || exit 1
[[ $2 != "omarchy" ]]
'
write_stub omarchy-update '#!/bin/bash
printf "update %s\n" "$*" >>"$LOG"
'

run_channel() {
  : >"$log"
  LOG="$log" OMARCHY_PATH="$root" OMARCHY_UPDATE_LOGGED=1 HOME="$test_tmp/home" \
    PATH="$stub_bin:$ROOT/bin:$PATH" "$root/bin/omarchy-channel-set" "$@" >"$test_tmp/out" 2>"$test_tmp/err"
}

if run_channel; then
  fail "missing channel argument must fail"
fi
grep -Fxq 'Usage: omarchy-channel-set [stable|testing]' "$test_tmp/out" ||
  fail "usage message names stable and testing" "$(cat "$test_tmp/out")"
[[ ! -s $log ]] || fail "invalid invocation must invoke no helpers" "$(cat "$log")"
pass "missing channel argument is rejected before any work"

if run_channel rc; then
  fail "retired rc channel must be rejected"
fi
[[ ! -s $log ]] || fail "retired channel must invoke no helpers" "$(cat "$log")"
pass "retired channels are rejected before any work"

for channel in stable testing; do
  run_channel "$channel" || fail "$channel switch failed" "$(cat "$test_tmp/err")"
  diff <(printf '%s\n' \
    "snapshot create" \
    "refresh $channel" \
    "sudo env OMARCHY_UPDATE_PACMAN=1 pacman -S --needed --noconfirm fristad fristad-settings" \
    "update -y") "$log" ||
    fail "$channel switch did not take a snapshot, refresh, swap and hand off to the update" "$(cat "$log")"
  pass "$channel takes a pre-switch snapshot, refreshes, swaps packages and hands off to the update"
done

TEST_SNAPSHOT_RC=127 run_channel stable || fail "a system without Snapper may still switch channels"
grep -Fxq 'refresh stable' "$log" || fail "missing Snapper must not block a channel switch" "$(cat "$log")"
pass "a system without Snapper can still switch channels"

TEST_REFRESH_FAIL=1 run_channel testing && fail "a failed refresh must stop the switch"
! grep -q '^update ' "$log" || fail "a failed refresh must not hand off to the update" "$(cat "$log")"
pass "a failed refresh stops the switch before the update"

TEST_SWAP_FAIL=1 run_channel testing && fail "a failed package swap must stop the switch"
! grep -q '^update ' "$log" || fail "a failed swap must not hand off to the update" "$(cat "$log")"
pass "a failed package swap stops the switch before the update"

rm "$root/default/pacman/pacman-testing.conf"
if run_channel testing; then
  fail "a channel without templates must be refused"
fi
[[ ! -s $log ]] || fail "a missing template must be refused before any work" "$(cat "$log")"
grep -q "Fristad has no testing channel for x86" "$test_tmp/err" ||
  fail "the refusal explains the missing template" "$(cat "$test_tmp/err")"
pass "a channel with no template for the platform is refused before any change"
