#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export FRISTAD_PATH="$ROOT"

# Usage is strict: only stable and testing exist, and nothing is invoked on a
# bad argument.
stub_bin="$work/bin"
mkdir -p "$stub_bin"
for name in fristad-refresh-pacman fristad-update sudo; do
  cat >"$stub_bin/$name" <<'STUB'
#!/bin/bash
echo "called:${0##*/} $*" >>"$CHANNEL_TEST_LOG"
STUB
  chmod +x "$stub_bin/$name"
done
export CHANNEL_TEST_LOG="$work/calls"
: >"$CHANNEL_TEST_LOG"

usage=$(bash "$ROOT/bin/fristad-channel-set" 2>&1) && fail "missing channel argument is rejected" ||
  [[ $usage == "Usage: fristad-channel-set [stable|testing]" ]] || fail "usage names only stable and testing" "$usage"
[[ ! -s $CHANNEL_TEST_LOG ]] || fail "bad invocation invokes no helpers" "$(cat "$CHANNEL_TEST_LOG")"
pass "missing channel argument prints usage and invokes no helpers"

for bad in rc edge dev unknown extra; do
  if PATH="$stub_bin:$PATH" bash "$ROOT/bin/fristad-channel-set" "$bad" >"$work/out" 2>&1; then
    fail "channel $bad is refused"
  fi
  [[ ! -s $CHANNEL_TEST_LOG ]] || fail "channel $bad invokes no helpers" "$(cat "$CHANNEL_TEST_LOG")"
done
pass "retired and unknown channels are refused before any helper runs"

# The current channel is read from the active [gems] server, ignoring comments.
version_channel="$work/fristad-version-channel"
sed "s|/etc/pacman.conf|$work/pacman.conf|g" "$ROOT/bin/fristad-version-channel" >"$version_channel"
for channel in stable testing; do
  cp "$ROOT/default/pacman/pacman-$channel.conf" "$work/pacman.conf"
  [[ $(bash "$version_channel") == "$channel" ]] || fail "version channel detects $channel" "$(bash "$version_channel")"
done
cat >"$work/pacman.conf" <<'EOF'
# [gems]
# Server = https://edward.tarxz.zip/gems/arch/stable/$arch
EOF
[[ $(bash "$version_channel") == "unknown" ]] || fail "commented-out Gems server reports unknown" "$(bash "$version_channel")"
pass "fristad-version-channel detects the Gems channel and ignores commented-out servers"
