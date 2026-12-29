#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

require_command jq
require_command python3

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

mkdir -p "$TMPDIR/bin" "$TMPDIR/.config" "$TMPDIR/state"
export HOME="$TMPDIR"
export XDG_CONFIG_HOME="$TMPDIR/.config"
export XDG_STATE_HOME="$TMPDIR/state"
export FRISTAD_NIGHTLIGHT_CONFIG="$TMPDIR/.config/fristad/nightlight.toml"
export HYPRSUNSET_CONFIG="$TMPDIR/.config/hypr/hyprsunset.conf"

LOG="$TMPDIR/calls.log"
printf '#!/bin/bash\nprintf "%%s\\n" "$0 $*" >>"%s"\n' "$LOG" >"$TMPDIR/bin/fristad-restart-hyprsunset"
cat >"$TMPDIR/bin/pgrep" <<'SH'
#!/bin/bash
exit "${FRISTAD_FAKE_HYPRSUNSET:-1}"
SH
cat >"$TMPDIR/bin/hyprctl" <<'SH'
#!/bin/bash
if [[ $1 == "-j" && $2 == "monitors" ]]; then
  printf '[{"name":"eDP-1"},{"name":"DP-1"}]\n'
  exit 0
fi
printf '%s\n' "$*" >>"$HYPRCTL_LOG"
SH
chmod +x "$TMPDIR/bin"/*
export PATH="$TMPDIR/bin:$ROOT/bin:$PATH"
export HYPRCTL_LOG="$TMPDIR/hyprctl.log"

schedule() {
  "$ROOT/bin/fristad-nightlight-schedule" "$@"
}

status=$(schedule status)
[[ $(jq -r .mode <<<"$status") == "off" && $(jq -r .profile_generated <<<"$status") == "false" ]] ||
  fail "schedule defaults to off with no generated profile" "$status"
pass "schedule defaults to off with no generated profile"

status=$(schedule fixed 19:30 06:45 4200)
[[ $(jq -r '.mode + ":" + .start + ":" + .end + ":" + (.temperature|tostring)' <<<"$status") == "fixed:19:30:06:45:4200" ]] ||
  fail "fixed schedule records its times and temperature" "$status"
grep -q 'time = 19:30' "$HYPRSUNSET_CONFIG" || fail "generated profile contains the warm start time"
grep -q 'identity = true' "$HYPRSUNSET_CONFIG" || fail "generated day profile resets to the identity matrix"
grep -q 'temperature = 4200' "$HYPRSUNSET_CONFIG" || fail "generated profile contains the night temperature"
pass "fixed schedule generates hyprsunset day and night profiles"

# Applying an unchanged profile must not restart hyprsunset.
: >"$LOG"
schedule apply >/dev/null
[[ ! -s $LOG ]] || fail "applying an unchanged schedule does not restart hyprsunset" "$(<"$LOG")"
pass "applying an unchanged schedule does not restart hyprsunset"

FRISTAD_FAKE_HYPRSUNSET=0 schedule temperature 3900 >/dev/null
grep -q 'temperature = 3900' "$HYPRSUNSET_CONFIG" || fail "changing temperature regenerates the profile"
grep -q 'fristad-restart-hyprsunset' "$LOG" || fail "changing a generated profile restarts a running hyprsunset"
pass "changing temperature regenerates the profile and restarts hyprsunset"

status=$(FRISTAD_FAKE_HYPRSUNSET=0 schedule monitor eDP-1 4500)
[[ $(jq -r '.monitors["eDP-1"]' <<<"$status") == "4500" ]] || fail "monitor override is saved in status" "$status"
grep -q 'hyprsunset temperature 4500 eDP-1' "$HYPRCTL_LOG" || fail "monitor override is sent to monitor-aware hyprsunset IPC" "$(<"$HYPRCTL_LOG")"
pass "monitor override is applied to the named output"

: >"$HYPRCTL_LOG"
status=$(FRISTAD_FAKE_HYPRSUNSET=0 schedule monitor eDP-1 auto)
[[ $(jq -r '.monitors | length' <<<"$status") == "0" ]] || fail "monitor auto removes the override" "$status"
[[ ! -s $HYPRCTL_LOG ]] || fail "removing an override sends no temperature command" "$(<"$HYPRCTL_LOG")"
pass "monitor auto removes the override"

status=$(schedule sunset 40.71 -74.01)
[[ $(jq -r .mode <<<"$status") == "sunset" && $(jq -r .start <<<"$status") =~ ^[0-9]{2}:[0-9]{2}$ && $(jq -r .end <<<"$status") =~ ^[0-9]{2}:[0-9]{2}$ ]] ||
  fail "sunset schedule computes local HH:MM start and end times" "$status"
pass "sunset schedule computes local HH:MM start and end times"

status=$(schedule off)
[[ $(jq -r .mode <<<"$status") == "off" && ! -e $HYPRSUNSET_CONFIG ]] ||
  fail "off removes the generated profile" "$status"
pass "off removes the generated profile"

# A user's own hyprsunset.conf must never be deleted by switching off.
printf 'profile {\n    time = 21:00\n    temperature = 5000\n}\n' >"$HYPRSUNSET_CONFIG"
schedule off >/dev/null
grep -q 'time = 21:00' "$HYPRSUNSET_CONFIG" || fail "off leaves a user-owned hyprsunset.conf untouched"
pass "off leaves a user-owned hyprsunset.conf untouched"
rm -f "$HYPRSUNSET_CONFIG"

for bad in "fixed 25:00 07:00" "fixed 19:00 19:00" "fixed 19:00 07:00 7000" "sunset 200 0" "monitor bad! 4500" "bogus"; do
  read -r -a args <<<"$bad"
  status=0
  "$ROOT/bin/fristad-nightlight-schedule" "${args[@]}" >/dev/null 2>&1 || status=$?
  (( status != 0 )) || fail "schedule rejects invalid arguments: $bad"
done
pass "schedule rejects invalid times, temperatures, coordinates, monitor names and commands"

rg -q 'fristad-nightlight-schedule.*apply' "$ROOT/shell/plugins/services/nightlight/Service.qml" >/dev/null ||
  fail "nightlight service applies the schedule through file-watch IPC"
pass "nightlight service applies the schedule through file-watch IPC"
