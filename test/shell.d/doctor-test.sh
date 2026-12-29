#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

doctor="$ROOT/bin/fristad-doctor"
tmp=$(mktemp -d)
cleanup() { rm -rf "$tmp"; }
trap cleanup EXIT

fixture="$tmp/fixture"
bin="$tmp/bin"
log="$tmp/fixes.log"
mkdir -p "$bin" "$fixture/home/.config/fristad" "$fixture/home/.config/hypr" \
  "$fixture/config/hypr" "$fixture/pacman/local" "$fixture/paru-cache"

cat >"$fixture/pacman.conf" <<'EOF'
[gems]
Server = https://gems.example.invalid/gems/arch/stable

[multilib]
Include = /etc/pacman.d/mirrorlist
EOF
printf 'NUMBER_LIMIT="5"\n' >"$fixture/snapper-config"
printf 'default\n' >"$fixture/config/hypr/hyprland.conf"
printf 'default\n' >"$fixture/home/.config/hypr/hyprland.conf"

write_stub() {
  printf '#!/bin/bash\n%s\n' "$2" >"$bin/$1"
  chmod +x "$bin/$1"
}

write_stub pacman '
  [[ ${FRISTAD_TEST_PACMAN_FAIL:-0} == 1 ]] && exit 1
  [[ $1 == -Q ]] && printf "alpha\nbeta\ngamma\n"
  exit 0
'
write_stub curl '
  [[ ${FRISTAD_TEST_GEMS_REACHABLE:-1} == 1 ]]
'
write_stub sudo '[[ ${1:-} == -n ]] && shift; exec "$@"'
write_stub gpg '
  [[ ${FRISTAD_TEST_GPG_UNAVAILABLE:-0} == 0 ]] || exit 1
  if [[ ${FRISTAD_TEST_GEMS_KEY_TRUSTED:-1} == 1 || -f ${FRISTAD_DOCTOR_HOME:?}/.keyring-refreshed ]]; then
    printf "pub:u:1234567890ABCDEF::::::\n"
  fi
'
write_stub flatpak '
  [[ $1 == remotes ]] || exit 1
  if [[ -f ${FRISTAD_DOCTOR_HOME:?}/.flathub-ready ]]; then
    printf "flathub\n"
  else
    printf "%s\n" ${FRISTAD_TEST_FLATPAK_REMOTES-flathub}
  fi
'
write_stub paru '
  [[ ${FRISTAD_TEST_PARU_FAIL:-0} == 0 ]] || exit 1
  [[ $1 == -Q ]] || exit 1
  if [[ ${FRISTAD_TEST_PARU_LOCKS:-0} == 1 ]]; then
    printf "stale\n" >"${FRISTAD_DOCTOR_PARU_CACHE:?}/clone.lock"
  fi
'
write_stub systemctl '
  [[ ${FRISTAD_TEST_SYSTEMCTL_FAIL:-0} == 0 ]] || exit 1
  unit=${FRISTAD_TEST_FAILED_UNITS:-}
  [[ -n $unit ]] && printf "%s loaded failed failed Broken\n" "$unit"
  exit 0
'
write_stub snapper '
  count=${FRISTAD_TEST_SNAPPER_COUNT:-2}
  [[ -f ${FRISTAD_DOCTOR_HOME:?}/.snapshot-created ]] && count=2
  printf "ID,Type,Pre,Post,Description,Timestamp,User\n"
  for ((i = 1; i <= count; i++)); do printf "%s,single,,,,,\n" "$i"; done
'
write_stub df '
  printf "Filesystem 1K-blocks Used Available Use%% Mounted on\n"
  printf "/dev/root 20971520 1024 %s 1%% /\n" "${FRISTAD_TEST_DISK_KB:-20971520}"
'
write_stub gum '
  printf "gum %s\n" "$*" >>"$FRISTAD_TEST_LOG"
  [[ ${FRISTAD_TEST_GUM_CONFIRM:-1} == 1 ]]
'
write_stub fristad-update-keyring '
  printf "update-keyring %s\n" "$*" >>"$FRISTAD_TEST_LOG"
  : >"${FRISTAD_DOCTOR_HOME:?}/.keyring-refreshed"
'
write_stub fristad-flatpak-ensure-flathub '
  printf "ensure-flathub\n" >>"$FRISTAD_TEST_LOG"
  : >"${FRISTAD_DOCTOR_HOME:?}/.flathub-ready"
'
write_stub fristad-snapshot '
  printf "snapshot %s\n" "$*" >>"$FRISTAD_TEST_LOG"
  [[ $1 == create ]] && : >"${FRISTAD_DOCTOR_HOME:?}/.snapshot-created"
'

doctor_env=(
  "FRISTAD_DOCTOR_HOME=$fixture/home"
  "FRISTAD_DOCTOR_CONFIG=$fixture/home/.config/fristad"
  "FRISTAD_DOCTOR_USER_CONFIG=$fixture/home/.config"
  "FRISTAD_DOCTOR_SHIPPED_CONFIG=$fixture/config"
  "FRISTAD_DOCTOR_PACMAN_CONF=$fixture/pacman.conf"
  "FRISTAD_DOCTOR_PACMAN_DB=$fixture/pacman/local"
  "FRISTAD_DOCTOR_PACMAN_LOCK=$fixture/db.lck"
  "FRISTAD_DOCTOR_GEMS_URL=https://gems.example.invalid/gems/arch/stable"
  "FRISTAD_DOCTOR_DISK_PATH=/"
  "FRISTAD_DOCTOR_SNAPPER_CONF=$fixture/snapper-config"
  "FRISTAD_DOCTOR_PARU_CACHE=$fixture/paru-cache"
  "FRISTAD_TEST_LOG=$log"
  "PATH=$bin:$ROOT/bin:$PATH"
)
run_doctor() {
  local -a overrides=()
  while (( $# > 0 )) && [[ $1 == FRISTAD_TEST_*=* ]]; do
    overrides+=("$1")
    shift
  done
  env "${doctor_env[@]}" "${overrides[@]}" "$doctor" "$@"
}

list=$(run_doctor --list)
for check in pacman-db pacman-locks gems-repo gems-key flatpak-remotes \
  paru-state config-symlinks config-drift failed-units snapshots disk-space; do
  [[ $list == *"$check"* ]] || fail "--list describes $check"
done
pass "--list describes every check"

# Healthy baseline: every check is ok, and the plain report says so in words.
status=0
plain=$(run_doctor >"$tmp/plain" 2>&1) || status=$?
(( status == 0 )) || fail "healthy doctor exits 0" "$plain"
grep -q 'ok    pacman-db' "$tmp/plain" || fail "healthy report marks pacman-db ok" "$(cat "$tmp/plain")"
grep -q 'No failed systemd units' "$tmp/plain" || fail "healthy report explains failed units" "$(cat "$tmp/plain")"
grep -q '11 ok, 0 warning(s), 0 failure(s), 0 skipped' "$tmp/plain" ||
  fail "healthy report summarizes counts" "$plain"
pass "healthy doctor prints plain ok lines and summary"

# Broken fixture: failures in every layer, plus warnings and a broken symlink.
printf '999999\n' >"$fixture/db.lck"
ln -s "$fixture/does-not-exist" "$fixture/home/.config/fristad/orphan"
printf 'custom\n' >"$fixture/home/.config/hypr/hyprland.conf"
: >"$log"

status=0
json=$(run_doctor \
  FRISTAD_TEST_PACMAN_FAIL=1 \
  FRISTAD_TEST_GEMS_REACHABLE=0 \
  FRISTAD_TEST_GEMS_KEY_TRUSTED=0 \
  FRISTAD_TEST_FLATPAK_REMOTES= \
  FRISTAD_TEST_PARU_FAIL=1 \
  FRISTAD_TEST_FAILED_UNITS="broken.service loaded failed failed Broken" \
  FRISTAD_TEST_SNAPPER_COUNT=0 \
  FRISTAD_TEST_DISK_KB=1048576 --json >"$tmp/broken.json" 2>"$tmp/broken.err") || status=$?
(( status == 2 )) || fail "broken doctor exits 2" "$json $tmp/broken.err"
jq -e '.version == 1 and .exit_code == 2 and (.counts.fail >= 7) and (.counts.warn >= 2)' "$tmp/broken.json" >/dev/null ||
  fail "broken doctor emits valid machine-readable JSON" "$(cat "$tmp/broken.json")"
jq -e '
  [.checks[] | select(.status == "fail") | .id] as $f |
  (["pacman-db", "gems-repo", "gems-key", "config-symlinks", "failed-units", "disk-space"] | all(. as $id | $f | index($id))) and
  ([.checks[] | select(.id == "pacman-locks" and .status == "warn")] | length == 1) and
  ([.checks[] | select(.id == "config-drift" and .status == "warn")] | length == 1) and
  ([.checks[] | select(.id == "snapshots" and .status == "warn")] | length == 1) and
  all(.checks[]; (.detail | length) > 10)
' "$tmp/broken.json" >/dev/null ||
  fail "broken doctor classifies each fixture state with a plain explanation" "$(cat "$tmp/broken.json")"
pass "broken doctor reports ok/warn/fail with explanations and exit 2"

# Selected checks only.
run_doctor --json disk-space pacman-db >"$tmp/selected.json"
jq -e '.checks | length == 2 and ([.[].id] == ["pacman-db", "disk-space"])' "$tmp/selected.json" >/dev/null ||
  fail "doctor supports selecting individual checks" "$(cat "$tmp/selected.json")"
pass "doctor supports selecting individual checks"

# --fix --yes applies every safe fix and the confirmed destructive fix.
status=0
run_doctor \
  FRISTAD_TEST_GEMS_KEY_TRUSTED=0 \
  FRISTAD_TEST_FLATPAK_REMOTES= \
  FRISTAD_TEST_SNAPPER_COUNT=0 --fix --yes --json >"$tmp/fixed.json" 2>"$tmp/fixed.err" || status=$?
(( status == 1 )) || fail "fixable doctor drops to warning-only exit 1" "$(cat "$tmp/fixed.json") $(cat "$tmp/fixed.err")"
jq -e '.fixes_pending | length == 0' "$tmp/fixed.json" >/dev/null ||
  fail "fix --yes leaves no pending fixes" "$(cat "$tmp/fixed.json") $(cat "$tmp/fixed.err") log=$(cat "$log")"
jq -e '
  [.checks[] | select(.id == "pacman-locks" or .id == "gems-key" or .id == "flatpak-remotes" or .id == "config-symlinks" or .id == "snapshots") | .status] | all(. == "ok" or . == "warn")
' "$tmp/fixed.json" >/dev/null ||
  fail "fix --yes resolves the fixable checks" "$(cat "$tmp/fixed.json")"
[[ ! -e $fixture/db.lck ]] || fail "fix --yes removes a stale pacman lock"
[[ ! -L $fixture/home/.config/fristad/orphan ]] || fail "fix --yes removes confirmed broken symlinks"
grep -q 'update-keyring --local' "$log" || fail "fix refreshes the Gems keyring" "$(cat "$log")"
grep -q 'ensure-flathub' "$log" || fail "fix ensures Flathub" "$(cat "$tmp/fixed.json") log=$(cat "$log")"
grep -q 'snapshot create' "$log" || fail "fix creates the first Snapper snapshot" "$(cat "$log")"
if grep -q 'gum confirm' "$log"; then
  fail "--yes does not prompt for confirmation" "$(cat "$log")"
fi
pass "fix --yes applies safe fixes without prompting"

# Without --yes and without a TTY, a destructive fix is reported as pending.
ln -s "$fixture/does-not-exist" "$fixture/home/.config/fristad/orphan"
: >"$log"
status=0
run_doctor --fix --json >"$tmp/pending.json" 2>"$tmp/pending.err" || status=$?
(( status == 2 )) || fail "declined destructive fix still reports failure" "$(cat "$tmp/pending.json")"
jq -e '.fixes_pending | any(. | contains("Confirm"))' "$tmp/pending.json" >/dev/null ||
  fail "destructive fix without confirmation stays pending" "$(cat "$tmp/pending.json")"
[[ -L $fixture/home/.config/fristad/orphan ]] || fail "broken symlink survives declined confirmation"
status=0
run_doctor --fix >"$tmp/declined.out" 2>"$tmp/declined.err" || status=$?
(( status == 2 )) || fail "declined destructive fix still reports failure in plain mode" "$(cat "$tmp/declined.out")"
grep -q 'Needs confirmation: Confirm to apply fix for config-symlinks' "$tmp/declined.out" ||
  fail "plain report asks for confirmation" "$(cat "$tmp/declined.out")"
pass "destructive fix requires confirmation or --yes"

# An unavailable keyring is a skip with a plain explanation, not a false failure.
rm -f "$fixture/home/.config/fristad/orphan"
run_doctor FRISTAD_TEST_GPG_UNAVAILABLE=1 gems-key --json >"$tmp/skip.json"
jq -e '.checks[0].status == "skip" and (.checks[0].detail | contains("sudo")) and .exit_code == 0' "$tmp/skip.json" >/dev/null ||
  fail "inaccessible keyring is reported as skip" "$(cat "$tmp/skip.json")"
pass "inaccessible keyring is reported as skip"

# Usage errors.
status=0
run_doctor --bogus >/dev/null 2>&1 || status=$?
(( status == 3 )) || fail "unknown option exits 3"
status=0
run_doctor no-such-check >/dev/null 2>&1 || status=$?
(( status == 3 )) || fail "unknown check exits 3"
pass "usage errors exit 3"
