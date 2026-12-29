#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

require_command jq

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

mkdir -p "$TMPDIR/bin" "$TMPDIR/state"
export HOME="$TMPDIR"
export XDG_STATE_HOME="$TMPDIR/state"
export XDG_RUNTIME_DIR="$TMPDIR/runtime"
export HYPRLAND_INSTANCE_SIGNATURE=test
mkdir -p "$XDG_RUNTIME_DIR/hypr/test"
LOG="$TMPDIR/calls.log"

cat >"$TMPDIR/bin/gsettings" <<'SH'
#!/bin/bash
if [[ $1 == "get" ]]; then
  cat "$HOME/gsettings-value"
elif [[ $1 == "set" ]]; then
  printf '%s\n' "$*" >>"$GSETTINGS_LOG"
  printf "'%s'\n" "$4" >"$HOME/gsettings-value"
fi
SH
printf "'true'\n" >"$TMPDIR/gsettings-value"

cat >"$TMPDIR/bin/fristad-hyprland-toggle" <<'SH'
#!/bin/bash
printf '%s\n' "$*" >>"$HYPR_LOG"
flag="$HOME/.local/state/fristad/toggles/hypr/$1.lua"
if [[ $2 == "on" ]]; then
  mkdir -p "$(dirname "$flag")"
  touch "$flag"
else
  rm -f "$flag"
fi
SH
cat >"$TMPDIR/bin/fristad-hyprland-animations-off" <<'SH'
#!/bin/bash
[[ -f "$HOME/.local/state/fristad/toggles/hypr/no-animations.lua" ]]
SH
chmod +x "$TMPDIR/bin"/*
export PATH="$TMPDIR/bin:$ROOT/bin:$PATH"
export GSETTINGS_LOG="$TMPDIR/gsettings.log"
export HYPR_LOG="$TMPDIR/hypr.log"

status=$("$ROOT/bin/fristad-reduced-motion" status)
[[ $(jq -r .enabled <<<"$status") == "false" ]] || fail "reduced motion starts disabled" "$status"
pass "reduced motion starts disabled"

status=$("$ROOT/bin/fristad-reduced-motion" on)
[[ $(jq -r '(.enabled|tostring) + ":" + (.gtk_animations|tostring) + ":" + (.hyprland_animations|tostring)' <<<"$status") == "true:false:false" ]] ||
  fail "reduced motion disables GTK and Hyprland animations together" "$status"
[[ -f "$XDG_STATE_HOME/fristad/accessibility/reduced-motion" ]] ||
  fail "reduced motion persists its flag in the state dir"
pass "reduced motion disables GTK and Hyprland animations together"

# Boot-time apply re-establishes the persisted preference.
printf "'true'\n" >"$TMPDIR/gsettings-value"
rm -f "$HOME/.local/state/fristad/toggles/hypr/no-animations.lua"
status=$("$ROOT/bin/fristad-reduced-motion" apply)
[[ $(jq -r '(.gtk_animations|tostring) + ":" + (.hyprland_animations|tostring)' <<<"$status") == "false:false" ]] ||
  fail "apply restores the persisted reduced-motion preference on boot" "$status"
pass "apply restores the persisted reduced-motion preference on boot"

# A software-rendered session keeps animations off even when reduced motion is
# turned off, so the toggle must not clear its flag there.
touch "$XDG_RUNTIME_DIR/hypr/test/fristad-software-rendering"
status=$("$ROOT/bin/fristad-reduced-motion" off)
[[ $(jq -r .enabled <<<"$status") == "false" && -f "$HOME/.local/state/fristad/toggles/hypr/no-animations.lua" ]] ||
  fail "turning reduced motion off respects software-rendering's animations flag" "$status"
rm -f "$XDG_RUNTIME_DIR/hypr/test/fristad-software-rendering"
pass "turning reduced motion off respects software-rendering's animations flag"

status=$("$ROOT/bin/fristad-reduced-motion" toggle)
[[ $(jq -r '(.enabled|tostring) + ":" + (.gtk_animations|tostring)' <<<"$status") == "true:false" ]] ||
  fail "toggle turns reduced motion back on" "$status"
status=$("$ROOT/bin/fristad-reduced-motion" toggle)
[[ $(jq -r '(.enabled|tostring) + ":" + (.gtk_animations|tostring)' <<<"$status") == "false:true" ]] ||
  fail "toggle turns reduced motion back off" "$status"
pass "toggle flips reduced motion in both directions"

status=0
"$ROOT/bin/fristad-reduced-motion" bogus >/dev/null 2>&1 || status=$?
(( status != 0 )) || fail "reduced motion rejects unknown subcommands"
pass "reduced motion rejects unknown subcommands"
