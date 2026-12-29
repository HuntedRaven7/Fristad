#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

require_command jq

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

mkdir -p "$TMPDIR/bin"
export HOME="$TMPDIR"
export XDG_STATE_HOME="$TMPDIR/state"
echo off >"$TMPDIR/dnd"
: >"$TMPDIR/bar-off"

cat >"$TMPDIR/bin/fristad-shell" <<'SH'
#!/bin/bash
if [[ $1 == "-q" ]]; then
  shift
  exit 0
fi
if [[ $1 == "notifications" && $2 == "isDnd" ]]; then
  cat "$HOME/dnd"
elif [[ $1 == "notifications" && $2 == "setDnd" ]]; then
  printf '%s\n' "$3" >"$HOME/dnd"
  printf '%s\n' "$3"
fi
SH
cat >"$TMPDIR/bin/fristad-toggle-enabled" <<'SH'
#!/bin/bash
[[ -s "$HOME/bar-off" ]]
SH
cat >"$TMPDIR/bin/fristad-toggle" <<'SH'
#!/bin/bash
[[ $1 == "bar-off" ]] || exit 1
case ${2:-toggle} in
  on) printf 'yes\n' >"$HOME/bar-off" ;;
  off) : >"$HOME/bar-off" ;;
esac
SH
cat >"$TMPDIR/bin/fristad-toggle-bar" <<'SH'
#!/bin/bash
printf '%s\n' "$*" >>"$FOCUS_BAR_LOG"
SH
chmod +x "$TMPDIR/bin"/*
export PATH="$TMPDIR/bin:$ROOT/bin:$PATH"
export FOCUS_BAR_LOG="$TMPDIR/bar.log"

focus() {
  "$ROOT/bin/fristad-focus-mode" "$@"
}

status=$(focus status)
[[ $(jq -r .enabled <<<"$status") == "false" ]] || fail "focus mode starts off" "$status"
pass "focus mode starts off"

status=$(focus on)
[[ $(jq -r '(.enabled|tostring) + ":" + (.previous.dnd|tostring) + ":" + (.previous.bar_hidden|tostring)' <<<"$status") == "true:false:false" ]] ||
  fail "focus mode records the prior DND and bar state" "$status"
[[ $(<"$TMPDIR/dnd") == "on" ]] || fail "focus mode enables DND"
grep -qx 'off' "$FOCUS_BAR_LOG" || fail "focus mode hides the bar through fristad-toggle-bar"
pass "focus mode enables DND and hides the bar"

: >"$FOCUS_BAR_LOG"
status=$(focus on)
[[ $(jq -r '(.enabled|tostring) + ":" + (.previous.dnd|tostring)' <<<"$status") == "true:false" ]] ||
  fail "entering focus mode twice preserves the original saved state" "$status"
[[ ! -s $FOCUS_BAR_LOG ]] || fail "entering focus mode twice is a no-op"
pass "entering focus mode twice preserves the original saved state"

status=$(focus off)
[[ $(jq -r .enabled <<<"$status") == "false" ]] || fail "focus mode leaves cleanly" "$status"
[[ $(<"$TMPDIR/dnd") == "off" ]] || fail "focus mode restores DND off"
grep -qx 'on' "$FOCUS_BAR_LOG" || fail "focus mode shows the bar again"
pass "focus mode restores the prior DND and bar state on exit"

# Prior DND-on and bar-hidden states must survive focus mode too.
printf 'on\n' >"$TMPDIR/dnd"
printf 'yes\n' >"$TMPDIR/bar-off"
: >"$FOCUS_BAR_LOG"
status=$(focus toggle)
[[ $(jq -r '(.previous.dnd|tostring) + ":" + (.previous.bar_hidden|tostring)' <<<"$status") == "true:true" ]] ||
  fail "focus mode records a prior DND-on and bar-hidden state" "$status"
status=$(focus toggle)
[[ $(<"$TMPDIR/dnd") == "on" ]] || fail "exiting focus mode restores prior DND on"
grep -qx 'off' "$FOCUS_BAR_LOG" || fail "exiting focus mode restores the prior hidden bar"
pass "focus mode restores prior DND-on and bar-hidden states"

grep -q 'SUPER + SHIFT + CTRL + F.*fristad-focus-mode toggle' "$ROOT/default/hypr/bindings/utilities.lua" >/dev/null ||
  fail "focus mode has a keybinding"
pass "focus mode has a keybinding"

status=0
focus bogus >/dev/null 2>&1 || status=$?
(( status != 0 )) || fail "focus mode rejects unknown subcommands"
pass "focus mode rejects unknown subcommands"
