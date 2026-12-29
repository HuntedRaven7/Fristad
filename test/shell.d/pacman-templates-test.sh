#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"
require_command python3
require_command pacman-conf

# Fristad's channels live only in Gems; both use the same public Arch mirrors.

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export FRISTAD_PATH="$ROOT"
source "$ROOT/install/helpers/pacman.sh"

channels="stable testing"
templates=$(fristad_pacman_templates)
[[ $templates == "$ROOT/default/pacman" ]] || fail "templates live in default/pacman"
[[ $(fristad_pacman_default_channel) == stable ]] || fail "installs default to stable"
pass "one template directory and stable as the default channel"

# pacman reads each channel config with the shared mirrorlist standing in for
# /etc/pacman.d/mirrorlist.
repos() {
  local channel=$1
  sed "s|/etc/pacman.d/mirrorlist|$templates/mirrorlist|" "$templates/pacman-$channel.conf" >"$work/pacman.conf"
  pacman-conf --config "$work/pacman.conf" --repo-list | tr '\n' ' '
}
for channel in $channels; do
  [[ -f $templates/pacman-$channel.conf ]] || fail "$channel has a pacman.conf"
  [[ $(repos "$channel") == "gems core extra multilib " ]] || fail "$channel: repository order" "$(repos "$channel")"
  server=$(sed -n '/^\[gems\]/,/^\[/s/^Server = //p' "$templates/pacman-$channel.conf")
  [[ $server == "https://edward.tarxz.zip/gems/arch/$channel" ]] ||
    fail "$channel: Gems repository" "$server"
done
pass "stable and testing point [gems] at their Gems channel, followed by Arch repositories"

mirrorlist=$(grep -E '^[[:space:]]*Server[[:space:]]*=' "$templates/mirrorlist")
[[ -n $mirrorlist ]] || fail "the shared mirrorlist has public Arch servers"
! grep -q 'mirror\.fristad\.org\|pkgs\.fristad\.org\|mirror\.fristad\.cn' "$templates"/mirrorlist "$templates"/pacman-*.conf ||
  fail "no upstream mirror or package host in the templates"
while IFS= read -r server; do
  [[ $server == 'Server = https://'*'/$repo/os/$arch' ]] || fail "Arch mirror uses the public layout: $server"
done <<<"$mirrorlist"
! grep -q '\$repo/os/\$arch\|mirror\.pkgbuild\.com\|rackspace\.com' "$templates/pacman-stable.conf" "$templates/pacman-testing.conf" ||
  fail "pacman.conf templates have no hardcoded Arch mirrors"
pass "the shared mirrorlist names public Arch mirrors only, with no upstream mirror hosts"

# fristad-version-channel names each channel from its [gems] server.
sed "s|/etc/pacman.conf|$work/pacman.conf|g" "$ROOT/bin/fristad-version-channel" >"$work/version-channel"
for channel in $channels; do
  cp "$templates/pacman-$channel.conf" "$work/pacman.conf"
  said=$(bash "$work/version-channel")
  [[ $said == "$channel" ]] || fail "fristad-version-channel names $channel" "$said"
done
printf '[gems]\n# Server = https://edward.tarxz.zip/gems/arch/stable\nServer = https://edward.tarxz.zip/gems/arch/testing\n' >"$work/pacman.conf"
[[ $(bash "$work/version-channel") == "testing" ]] || fail "fristad-version-channel ignores commented-out servers"
printf '[gems]\nServer = https://edward.tarxz.zip/gems/arch\n' >"$work/pacman.conf"
[[ $(bash "$work/version-channel") == "stable" ]] || fail "fristad-version-channel names the /gems/arch stable alias" "$(bash "$work/version-channel")"
pass "fristad-version-channel detects the Gems channel, its stable alias, and ignores commented-out servers"

# ── install finalization ─────────────────────────────────────────────────────

finalize_bin=$work/finalize-bin
mkdir -p "$finalize_bin"
for command in fristad-pkg-add pacman-key; do
  printf '#!/bin/bash\nexit 0\n' >"$finalize_bin/$command"
done
chmod +x "$finalize_bin"/*
finalize_root=$work/finalize-root
mkdir -p "$finalize_root/bin" "$finalize_root/install/post-install" "$finalize_root/default"
cp -r "$ROOT/install/helpers" "$finalize_root/install/"
cp -r "$ROOT/default/pacman" "$finalize_root/default/"
cp "$ROOT/install/post-install/pacman.sh" "$work/finalize.sh"
target_etc='etc="${2:-/}/etc"'
grep -Fqx "  $target_etc" "$ROOT/bin/fristad-apply-pacman" || fail "fristad-apply-pacman still names its target etc"
sed "s|^  $target_etc\$|  etc=\"\${2:-$work}/etc\"|" "$ROOT/bin/fristad-apply-pacman" >"$finalize_root/bin/fristad-apply-pacman"
chmod +x "$finalize_root/bin/fristad-apply-pacman"

if (( EUID == 0 )); then
  skip "install finalization copies the channel template and shared mirrorlist (refuses to run as root)"
else
for channel in stable testing "" invalid; do
  expected=$channel
  [[ $expected == "stable" || $expected == "testing" ]] || expected=stable
  rm -rf "$work/etc"
  mkdir -p "$work/etc/pacman.d"
  printf 'offline\n' | tee "$work/etc/pacman.conf" >"$work/etc/pacman.d/mirrorlist"
  FRISTAD_PATH=$finalize_root FRISTAD_IMAGE_ROOT=$work FRISTAD_MIRROR=$channel FRISTAD_INSTALL="$work/install" PATH="$finalize_bin:$PATH" \
    bash -e -c 'source "$1"' bash "$work/finalize.sh" >/dev/null || fail "finalization on '$channel'"
  cmp -s "$work/etc/pacman.conf" "$templates/pacman-$expected.conf" || fail "'$channel': finalization copies the $expected template"
  cmp -s "$work/etc/pacman.d/mirrorlist" "$templates/mirrorlist" || fail "'$channel': finalization copies the shared mirrorlist"
  [[ $(<"$work/etc/pacman.conf.bak") == "offline" ]] || fail "'$channel': finalization backs up the previous config"
done
pass "install finalization copies the channel template and shared mirrorlist, falling back to stable"
fi

# ── refresh through the command, with every privileged step a stand-in ───────

rm -rf "$work"
source "$SHELL_TEST_DIR/fixtures/sudo-boundary-test.sh"
copy_boundary_file bin/fristad-refresh-pacman
copy_boundary_file bin/fristad-apply-pacman
cat >"$SUDO_TEST_ROOT/bin/fristad-channel-current" <<'STUB'
#!/bin/bash
[[ ${SUDO_TEST_CHANNEL_FAIL:-0} != "1" ]] || exit 1
echo "${SUDO_TEST_CHANNEL:-unknown}"
STUB
chmod +x "$SUDO_TEST_ROOT/bin/fristad-channel-current"

refresh() {
  "$SUDO_TEST_ROOT/bin/fristad-refresh-pacman" "$@" >"$boundary_tmp/output" 2>&1
}
events() {
  grep -vE '^sudo (-h|-k)$' "$SUDO_TEST_LOG" || true
}

for channel in stable testing ""; do
  reset_boundary
  SUDO_TEST_CHANNEL=$channel refresh || fail "refresh to '$channel'" "$(cat "$boundary_tmp/output")"
  expected=$channel
  [[ -n $expected ]] || expected=stable
  python3 - "$SUDO_TEST_LOG" "$SUDO_TEST_ROOT/default/pacman" "$expected" <<'PY'
import sys
events = open(sys.argv[1]).read().splitlines()
templates, channel = sys.argv[2:]
copies = [e for e in events if e.startswith('step:cp ')]
assert len(copies) == 6, events
rendered = copies[0].split()[-1].rsplit('/', 1)[0]
expected = [
  f'step:cp {templates}/pacman-{channel}.conf {rendered}/pacman.conf',
  f'step:cp {templates}/mirrorlist {rendered}/mirrorlist',
  'step:cp -f /etc/pacman.conf /etc/pacman.conf.bak',
  'step:cp -f /etc/pacman.d/mirrorlist /etc/pacman.d/mirrorlist.bak',
  f'step:cp -f {rendered}/pacman.conf /etc/pacman.conf',
  f'step:cp -f {rendered}/mirrorlist /etc/pacman.d/mirrorlist',
]
assert copies == expected, events
hook = events.index('step:fristad-hook pre-refresh-pacman')
upgrade = 'step:pacman -Syyuu --noconfirm'
assert events.index(expected[-1]) < hook < events.index(upgrade), events
PY
done
pass "refresh renders and copies the named channel, or stable when the current channel is unknown"

for channel in stable testing dev; do
  reset_boundary
  SUDO_TEST_CHANNEL=$channel refresh || fail "refresh preserves $channel" "$(cat "$boundary_tmp/output")"
  expected=$channel
  [[ $channel != "dev" ]] || expected=stable
  grep -F "step:cp $SUDO_TEST_ROOT/default/pacman/pacman-$expected.conf " "$SUDO_TEST_LOG" >/dev/null ||
    fail "$channel refresh uses $expected repositories" "$(events)"
done
pass "refresh with no channel preserves stable and testing, and falls back to stable for a dev checkout"

for channel in rc edge invalid; do
  reset_boundary
  if refresh "$channel"; then fail "upstream channel $channel is refused"; fi
  [[ -z $(events) ]] || fail "refused $channel changes nothing" "$(events)"
done
pass "upstream rc and edge channels and invalid names are refused"

reset_boundary
status=0
"$SUDO_TEST_ROOT/bin/fristad-refresh-pacman" stable extra >"$boundary_tmp/stdout" 2>"$boundary_tmp/stderr" || status=$?
(( status == 2 )) || fail "extra arguments exit with status 2" "status $status: $(cat "$boundary_tmp/stderr")"
grep -Fqx "Usage: fristad refresh pacman [stable|testing]" "$boundary_tmp/stderr" ||
  fail "extra arguments print usage on stderr" "$(cat "$boundary_tmp/stderr")"
[[ ! -s $SUDO_TEST_LOG ]] || fail "extra arguments run no privileged step" "$(cat "$SUDO_TEST_LOG")"
pass "extra arguments exit with usage and change nothing"
