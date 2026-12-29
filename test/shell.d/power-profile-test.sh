#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

require_command jq

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

mkdir -p "$TMPDIR/bin"
export HOME="$TMPDIR"
export FRISTAD_POWERPROFILES_STATE_DIR="$TMPDIR/state/powerprofiles"
LOG="$TMPDIR/calls.log"

cat >"$TMPDIR/bin/busctl" <<'SH'
#!/bin/bash
printf '{"type":"s","data":"%s"}\n' "${FAKE_ACTIVE_PROFILE:-balanced}"
SH
cat >"$TMPDIR/bin/fristad-powerprofiles-list" <<'SH'
#!/bin/bash
printf 'performance\nbalanced\npower-saver\n'
SH
cat >"$TMPDIR/bin/fristad-powerprofiles-set" <<'SH'
#!/bin/bash
printf '%s\n' "$*" >>"$POWER_LOG"
source="$1"
requested="${2:-}"
if [[ -n $requested ]] && ! grep -qx "$requested" <(fristad-powerprofiles-list); then
  echo "Power profile is not available: $requested" >&2
  exit 1
fi
if [[ $source == "autodetect" ]]; then
  if [[ ${FAKE_ON_BATTERY:-false} == "true" ]]; then source=battery; else source=ac; fi
fi
mkdir -p "$FRISTAD_POWERPROFILES_STATE_DIR"
printf '%s\n' "${requested:-balanced}" >"$FRISTAD_POWERPROFILES_STATE_DIR/$source"
SH
cat >"$TMPDIR/bin/fristad-powerprofiles-init" <<'SH'
#!/bin/bash
printf 'init\n' >>"$POWER_LOG"
SH
cat >"$TMPDIR/bin/fristad-shell" <<'SH'
#!/bin/bash
exit 0
SH
chmod +x "$TMPDIR/bin"/*
export PATH="$TMPDIR/bin:$ROOT/bin:$PATH"
export POWER_LOG="$LOG"

status=$("$ROOT/bin/fristad-power-profile" status)
[[ $(jq -r .active <<<"$status") == "balanced" && $(jq -r '.available | length' <<<"$status") == "3" ]] ||
  fail "power profile status reports the active and available profiles" "$status"
pass "power profile status reports the active and available profiles"

"$ROOT/bin/fristad-power-profile" set performance >/dev/null
grep -qx 'autodetect performance' "$LOG" || fail "set delegates to the persisted powerprofiles setter" "$(<"$LOG")"
[[ $(<"$FRISTAD_POWERPROFILES_STATE_DIR/ac") == "performance" ]] ||
  fail "set remembers the chosen profile across reboot"
pass "set delegates to the persisted powerprofiles setter"

status=$("$ROOT/bin/fristad-power-profile" status)
[[ $(jq -r '.ac' <<<"$status") == "performance" ]] || fail "status exposes the saved AC profile" "$status"
pass "status exposes the saved AC profile"

"$ROOT/bin/fristad-power-profile" autodetect >/dev/null
grep -qx 'init' "$LOG" || fail "autodetect delegates to the boot profile initializer"
pass "autodetect delegates to the boot profile initializer"

status=0
"$ROOT/bin/fristad-power-profile" set bogus >/dev/null 2>&1 || status=$?
(( status != 0 )) || fail "set rejects an unavailable profile"
pass "set rejects an unavailable profile"
