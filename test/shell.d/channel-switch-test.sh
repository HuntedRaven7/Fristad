#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export FRISTAD_UPDATE_LOGGED=1
export FRISTAD_PATH="$work/root"
mkdir -p "$FRISTAD_PATH/bin" "$FRISTAD_PATH/default"

cp -r "$ROOT/default/pacman" "$FRISTAD_PATH/default/"
cp "$ROOT/bin/fristad-channel-set" "$FRISTAD_PATH/bin/"
cp "$ROOT/install/helpers/pacman.sh" "$FRISTAD_PATH/install/" 2>/dev/null ||
  { mkdir -p "$FRISTAD_PATH/install/helpers"; cp "$ROOT/install/helpers/pacman.sh" "$FRISTAD_PATH/install/helpers/"; }

export CHANNEL_TEST_LOG="$work/calls"
for name in fristad-refresh-pacman fristad-update; do
  cat >"$FRISTAD_PATH/bin/$name" <<'STUB'
#!/bin/bash
printf 'step:%s %s\n' "${0##*/}" "$*" >>"$CHANNEL_TEST_LOG"
STUB
  chmod +x "$FRISTAD_PATH/bin/$name"
done
cat >"$FRISTAD_PATH/bin/sudo" <<'STUB'
#!/bin/bash
printf 'step:sudo %s\n' "$*" >>"$CHANNEL_TEST_LOG"
STUB
chmod +x "$FRISTAD_PATH/bin/sudo"
export PATH="$FRISTAD_PATH/bin:$PATH"

run_channel() {
  : >"$CHANNEL_TEST_LOG"
  "$FRISTAD_PATH/bin/fristad-channel-set" "$@" >"$work/output" 2>&1
}

for channel in stable testing; do
  run_channel "$channel" || fail "$channel switch failed" "$(cat "$work/output")"
  expected=$(cat <<EOF
step:fristad-refresh-pacman $channel
step:sudo env FRISTAD_UPDATE_PACMAN=1 pacman -S --needed --noconfirm --ask 4 fristad fristad-settings
step:fristad-update -y
EOF
)
  [[ $(cat "$CHANNEL_TEST_LOG") == "$expected" ]] ||
    fail "$channel switch refreshes, swaps packages, then updates once" "$(cat "$CHANNEL_TEST_LOG")"
  pass "$channel switch refreshes, swaps packages, then hands off to one update"
done

# A missing template is refused before any privileged or package step runs.
mv "$FRISTAD_PATH/default/pacman/pacman-testing.conf" "$work/saved.conf"
if run_channel testing; then
  fail "testing without its template is refused"
fi
grep -q "Fristad has no testing channel" "$work/output" || fail "refusal explains the missing channel" "$(cat "$work/output")"
[[ ! -s $CHANNEL_TEST_LOG ]] || fail "refusal invokes no helpers" "$(cat "$CHANNEL_TEST_LOG")"
pass "a missing channel template is refused before any change"
