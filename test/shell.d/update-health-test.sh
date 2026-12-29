#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

fake_bin="$test_tmp/bin"
state_dir="$test_tmp/state"
health_home="$test_tmp/home"
sys_root="$test_tmp/sys"
call_log="$test_tmp/calls"
snapshots_file="$test_tmp/snapshots"
lsmod_file="$test_tmp/lsmod"
mkdir -p "$fake_bin" "$state_dir" "$health_home/.config/fristad" "$sys_root/sys/class/drm"
touch "$sys_root/sys/class/drm/card0"
: >"$call_log"
: >"$lsmod_file"
printf 'Type,Number,Pre-number,Date,User,Description,Flags\nsingle,12,,2026-12-29,root,pre-update,\nsingle,11,,2026-12-28,root,pre-update,\n' >"$snapshots_file"

cat >"$fake_bin/systemctl" <<'STUB'
#!/bin/bash
printf 'systemctl %s\n' "$*" >>"$CALL_LOG"
if [[ ${1:-} == "--failed" ]]; then
  printf '%s\n' "${HEALTH_FAILED_UNITS:-}"
  exit 0
fi
if [[ ${1:-} == "is-active" ]]; then
  if [[ $* == *"--user"* ]]; then
    [[ ${HEALTH_USER_ACTIVE:-0} == 0 ]]
  else
    [[ ${HEALTH_SYSTEM_ACTIVE:-0} == 0 ]]
  fi
  exit $?
fi
exit 0
STUB

cat >"$fake_bin/pgrep" <<'STUB'
#!/bin/bash
[[ ${HEALTH_HYPR_PID:-1} == 1 ]] || exit 1
[[ ${1:-} == "-x" && ${2:-} == "Hyprland" ]] || exit 1
printf '1234\n'
STUB

cat >"$fake_bin/lsmod" <<'STUB'
#!/bin/bash
cat "${HEALTH_LSMOD_FILE:?}"
STUB

cat >"$fake_bin/fristad-hw-nvidia" <<'STUB'
#!/bin/bash
[[ ${HEALTH_NVIDIA:-0} == 1 ]]
STUB

cat >"$fake_bin/pacman" <<'STUB'
#!/bin/bash
[[ ${1:-} == "-Q" ]]
STUB

cat >"$fake_bin/fristad-doctor" <<'STUB'
#!/bin/bash
printf 'fristad-doctor %s\n' "$*" >>"$CALL_LOG"
[[ ${HEALTH_DOCTOR_FAIL:-0} != 1 ]] || { echo "doctor detected a broken config" >&2; exit 1; }
STUB

cat >"$fake_bin/snapper" <<'STUB'
#!/bin/bash
printf 'snapper %s\n' "$*" >>"$CALL_LOG"
if [[ ${1:-} == "-c" && ${2:-} == "root" && ${3:-} == "list" ]]; then
  cat "${SNAPSHOTS_FILE:?}"
fi
exit 0
STUB

cat >"$fake_bin/sudo" <<'STUB'
#!/bin/bash
printf 'sudo %s\n' "$*" >>"$CALL_LOG"
[[ ${1:-} == "-n" ]] && shift
exec "$@"
STUB

cat >"$fake_bin/fristad-boot-backend" <<'STUB'
#!/bin/bash
printf '%s\n' "${HEALTH_BACKEND:-limine}"
STUB

cat >"$fake_bin/fristad-boot-sync" <<'STUB'
#!/bin/bash
printf 'fristad-boot-sync %s\n' "$*" >>"$CALL_LOG"
STUB

cat >"$fake_bin/limine-snapper-restore" <<'STUB'
#!/bin/bash
printf 'limine-snapper-restore %s\n' "$*" >>"$CALL_LOG"
STUB

cat >"$fake_bin/gum" <<'STUB'
#!/bin/bash
printf 'gum %s\n' "$*" >>"$CALL_LOG"
[[ ${HEALTH_CONFIRM:-0} == 1 ]]
STUB

cat >"$fake_bin/fristad-version" <<'STUB'
#!/bin/bash
printf '1.2.3\n'
STUB

chmod +x "$fake_bin"/*

export PATH="$fake_bin:$ROOT/bin:$PATH"
export FRISTAD_PATH="$ROOT"
export FRISTAD_UPDATE_HEALTH_STATE_DIR="$state_dir"
export FRISTAD_UPDATE_HEALTH_SYS_ROOT="$sys_root"
export FRISTAD_UPDATE_HEALTH_PACMAN_LOCK="$test_tmp/db.lck"
export CALL_LOG="$call_log"
export SNAPSHOTS_FILE="$snapshots_file"
export HEALTH_LSMOD_FILE="$lsmod_file"
export HOME="$health_home"
export WAYLAND_DISPLAY=wayland-0

# A healthy session passes every check and reports machine-readable results.
output=$(fristad-update-health) || fail "healthy system passes the health check" "$output"
grep -q 'OK   compositor' <<<"$output" || fail "compositor check passes" "$output"
grep -q 'OK   session' <<<"$output" || fail "session service check passes" "$output"
grep -q 'OK   graphics' <<<"$output" || fail "graphics check passes" "$output"
grep -q 'OK   doctor' <<<"$output" || fail "doctor quick pass passes" "$output"
pass "healthy compositor, session, graphics and doctor pass"

json=$(fristad-update-health --json)
jq -e 'length == 4 and all(.[]; .status == "pass")' <<<"$json" >/dev/null ||
  fail "--json reports every passing check" "$json"
pass "--json reports check results"

# No graphical session: compositor check skips instead of failing headless hosts.
output=$(env -u WAYLAND_DISPLAY -u XDG_SESSION_TYPE HEALTH_HYPR_PID=0 fristad-update-health) ||
  fail "headless system without Hyprland does not fail the compositor check" "$output"
grep -q 'SKIP compositor' <<<"$output" || fail "compositor check skips on headless systems" "$output"
pass "headless systems skip the compositor check"

# Simulated broken compositor and session services: clear one-command rollback,
# no automatic rollback (prompt-only), non-zero exit for a standalone check.
: >"$call_log"
status=0
output=$(HEALTH_HYPR_PID=0 HEALTH_SYSTEM_ACTIVE=1 HEALTH_USER_ACTIVE=1 fristad-update-health 2>&1) || status=$?
(( status == 1 )) || fail "a failed health check exits 1" "$output"
grep -q 'Hyprland is not running' <<<"$output" || fail "failure names the compositor problem" "$output"
grep -q 'inactive session services' <<<"$output" || fail "failure names inactive session services" "$output"
grep -Fxq '  sudo fristad-update-health rollback 12' <<<"$output" ||
  fail "failure prints the one-command Snapper rollback" "$output"
if grep -Eq '(restore-stage|limine-snapper-restore|reboot|snapper .* modify)' "$call_log"; then
  fail "failure does not roll back automatically" "$(cat "$call_log")"
fi
pass "a broken session reports failures and a one-command rollback without auto-rolling back"

# --post-update never aborts fristad-update, and does not mark a broken system good.
: >"$call_log"
output=$(FRISTAD_UPDATE_UNATTENDED=1 HEALTH_HYPR_PID=0 fristad-update-health --post-update 2>&1) ||
  fail "--post-update does not fail the update" "$output"
grep -q 'sudo fristad-update-health rollback 12' <<<"$output" ||
  fail "--post-update prints rollback guidance" "$output"
[[ ! -e $state_dir/last-known-good ]] ||
  fail "a failed post-update check does not record last-known-good"
pass "--post-update is advisory and does not mark a broken update good"

# --post-update on success records the latest Snapper snapshot and protects it
# from NUMBER_LIMIT cleanup via Snapper's important flag.
: >"$call_log"
fristad-update-health --post-update >/dev/null
grep -qx 'snapshot=12' "$state_dir/last-known-good" ||
  fail "a healthy post-update check records last-known-good snapshot" "$(cat "$state_dir/last-known-good")"
grep -Fxq 'sudo -n snapper -c root modify --important yes 12' "$call_log" ||
  fail "last-known-good snapshot is marked important for Snapper prune policy" "$(cat "$call_log")"
pass "a healthy post-update check records and protects last-known-good snapshot"

# NVIDIA driver failure is called out explicitly; loading the module clears it.
mkdir -p "$sys_root/sys/module/nvidia"
output=$(HEALTH_NVIDIA=1 fristad-update-health --json) || fail "NVIDIA module present passes"
jq -e 'map(select(.check == "graphics")) | .[0].status == "pass"' <<<"$output" >/dev/null ||
  fail "NVIDIA module check passes when nvidia is loaded" "$output"
rmdir "$sys_root/sys/module/nvidia" "$sys_root/sys/module"
output=$(HEALTH_NVIDIA=1 fristad-update-health 2>&1) || true
grep -q 'NVIDIA kernel module is not loaded' <<<"$output" ||
  fail "missing NVIDIA module is called out specifically" "$output"
pass "graphics check detects a missing or loaded NVIDIA driver"

# Doctor quick pass failure is surfaced by the health check.
output=$(HEALTH_DOCTOR_FAIL=1 fristad-update-health 2>&1 || true)
grep -q 'doctor detected a broken config' <<<"$output" ||
  fail "doctor quick pass failure is reported" "$output"
pass "doctor quick pass failure is reported"

# Interactive prompt: prompt-only rollback is performed only when confirmed.
: >"$call_log"
script -qefc "HEALTH_CONFIRM=0 HEALTH_HYPR_PID=0 fristad-update-health; true" /dev/null >"$test_tmp/prompt-no.out" 2>&1 ||
  fail "an unconfirmed interactive failed check runs to completion" "$(cat "$test_tmp/prompt-no.out")"
grep -qx 'gum confirm Roll back to snapshot 12 now?' "$call_log" ||
  fail "an interactive failed check prompts before rolling back" "$(cat "$call_log")"
! grep -Eq '(restore-stage|limine-snapper-restore|reboot|snapper .* modify)' "$call_log" ||
  fail "declining the rollback prompt changes nothing" "$(cat "$call_log")"
pass "interactive failure prompts for rollback and respects declining it"

: >"$call_log"
script -qefc "HEALTH_BACKEND=systemd-boot HEALTH_CONFIRM=1 HEALTH_HYPR_PID=0 fristad-update-health --no-reboot; true" /dev/null \
  >"$test_tmp/prompt-yes.out" 2>&1 ||
  fail "a confirmed interactive failed check performs rollback" "$(cat "$test_tmp/prompt-yes.out")"
grep -Fxq 'sudo fristad-boot-sync restore-stage 12' "$call_log" ||
  fail "confirmed rollback stages the recorded snapshot on systemd-boot" "$(cat "$call_log")"
! grep -q 'systemctl reboot' "$call_log" ||
  fail "--no-reboot keeps a staged rollback from rebooting" "$(cat "$call_log")"
pass "confirming the prompt stages the recorded Snapper rollback"

# One-command rollback works from a TTY without a graphical session: it reads
# the last-known-good marker and reboots to the restored snapshot.
: >"$call_log"
env -u WAYLAND_DISPLAY HEALTH_BACKEND=systemd-boot fristad-update-health rollback >/dev/null
grep -Fxq 'sudo fristad-boot-sync restore-stage 12' "$call_log" ||
  fail "rollback from a TTY stages the last-known-good snapshot" "$(cat "$call_log")"
grep -Fxq 'sudo systemctl reboot --no-wall' "$call_log" ||
  fail "one-command rollback reboots into the restored snapshot" "$(cat "$call_log")"
pass "one-command rollback works headless from a TTY"

: >"$call_log"
env -u WAYLAND_DISPLAY HEALTH_BACKEND=limine fristad-update-health rollback 11 --no-reboot >/dev/null
grep -Fxq 'sudo limine-snapper-restore' "$call_log" ||
  fail "rollback on Limine uses limine-snapper-restore" "$(cat "$call_log")"
pass "rollback works on the Limine backend"

printf 'Type,Number,Pre-number,Date,User,Description,Flags\n' >"$snapshots_file"
rm -f "$state_dir/last-known-good"
status=0
fristad-update-health rollback >/dev/null 2>&1 || status=$?
(( status == 1 )) || fail "rollback without any Snapper snapshot fails clearly"
pass "rollback without a Snapper snapshot fails clearly"
