#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

setup_gaming="$ROOT/bin/fristad-setup-gaming"
tmp=$(mktemp -d)
cleanup() { rm -rf "$tmp"; }
trap cleanup EXIT

bin="$tmp/bin"
pci="$tmp/pci"
udev="$tmp/udev"
calls="$tmp/calls.log"
mkdir -p "$bin" "$pci" "$udev"

write_stub() {
  printf '#!/bin/bash\n%s\n' "$2" >"$bin/$1"
  chmod +x "$bin/$1"
}

write_stub fristad-hw-x86 '[[ ${FRISTAD_GAMING_X86:-1} == 1 ]]'
write_stub fristad-pkg-present '
  printf "pkg-present %s\n" "$*" >>"$FRISTAD_GAMING_CALLS"
  for pkg in "$@"; do
    case "$pkg" in
      steam|mangohud|gamemode) [[ ${FRISTAD_GAMING_STEAM_OK:-1} == 1 ]] || exit 1 ;;
      mesa) [[ ${FRISTAD_GAMING_MESA:-1} == 1 ]] || exit 1 ;;
      nvidia-utils|nvidia-580xx-utils) [[ ${FRISTAD_GAMING_NVIDIA:-1} == 1 ]] || exit 1 ;;
    esac
  done
'
write_stub fristad-install-gaming-steam 'printf "install-steam\n" >>"$FRISTAD_GAMING_CALLS"'
write_stub fristad-install-gaming-tools 'printf "install-tools\n" >>"$FRISTAD_GAMING_CALLS"'
write_stub fristad-install-gaming-xbox-controllers 'printf "install-controllers\n" >>"$FRISTAD_GAMING_CALLS"'
write_stub gum '
  printf "gum-confirm\n" >>"$FRISTAD_GAMING_CALLS"
  [[ ${FRISTAD_GAMING_CONFIRM_CONTROLLERS:-0} == 1 ]]
'

make_pci_device() {
  local name="$1" vendor="$2" class="$3"
  mkdir -p "$pci/$name"
  printf '%s\n' "$vendor" >"$pci/$name/vendor"
  printf '%s\n' "$class" >"$pci/$name/class"
}

cat >"$tmp/multilib.conf" <<'EOF'
[multilib]
Include = /etc/pacman.d/mirrorlist
EOF
cat >"$tmp/no-multilib.conf" <<'EOF'
# [multilib]
# Include = /etc/pacman.d/mirrorlist
EOF

gaming_env=(
  "FRISTAD_GAMING_PCI_PATH=$pci"
  "FRISTAD_GAMING_UDEV_DIRS=$udev"
  "FRISTAD_GAMING_CALLS=$calls"
  "PATH=$bin:$ROOT/bin:$PATH"
)
run_gaming() {
  local -a overrides=()
  while (( $# > 0 )) && [[ $1 == FRISTAD_GAMING_*=* ]]; do
    overrides+=("$1")
    shift
  done
  env "FRISTAD_GAMING_PACMAN_CONF=${FRISTAD_GAMING_PACMAN_CONF:-$tmp/multilib.conf}" \
    "${gaming_env[@]}" "${overrides[@]}" "$setup_gaming" "$@"
}

# Non-x86 machines cannot use Arch multilib.
status=0
output=$(run_gaming FRISTAD_GAMING_X86=0 2>&1) || status=$?
(( status == 1 )) || fail "non-x86 setup exits 1" "$output"
[[ $output == *"requires an x86_64 system"* ]] || fail "non-x86 setup explains the requirement" "$output"
[[ ! -e $calls ]] || fail "non-x86 setup installs nothing" "$(cat "$calls")"
pass "non-x86 setup fails clearly without installing"

# Multilib must be enabled for Steam and 32-bit libraries.
status=0
output=$(FRISTAD_GAMING_PACMAN_CONF="$tmp/no-multilib.conf" run_gaming 2>&1) || status=$?
(( status == 1 )) || fail "disabled multilib exits 1" "$output"
[[ $output == *"multilib repository is not enabled"* ]] || fail "disabled multilib explains the problem" "$output"
[[ ! -e $calls ]] || fail "disabled multilib installs nothing" "$(cat "$calls")"
pass "disabled multilib fails clearly without installing"

# No supported GPU.
status=0
output=$(run_gaming 2>&1) || status=$?
(( status == 1 )) || fail "missing GPU exits 1" "$output"
[[ $output == *"no NVIDIA, AMD or Intel graphics card"* ]] || fail "missing GPU explains the problem" "$output"
pass "missing GPU fails clearly without installing"

# NVIDIA GPU without its kernel driver.
make_pci_device 0000:01:00.0 0x10de 0x0300
status=0
output=$(run_gaming FRISTAD_GAMING_NVIDIA=0 2>&1) || status=$?
(( status == 1 )) || fail "NVIDIA GPU without driver exits 1" "$output"
[[ $output == *"no NVIDIA driver is installed"* ]] || fail "NVIDIA driver check names the failure" "$output"
[[ $output == *"nvidia-utils"* ]] || fail "NVIDIA driver check names the package" "$output"
pass "NVIDIA driver check fails with clear guidance"

# AMD GPU without Mesa (NVIDIA device removed first).
rm -rf "$pci"/*
make_pci_device 0000:02:00.0 0x1002 0x0300
status=0
output=$(run_gaming FRISTAD_GAMING_MESA=0 2>&1) || status=$?
(( status == 1 )) || fail "AMD GPU without Mesa exits 1" "$output"
[[ $output == *"mesa"* ]] || fail "AMD driver check names Mesa" "$output"
pass "AMD driver check fails with clear guidance"

# Happy path: Intel GPU, Mesa present, controller udev rules present.
rm -rf "$pci"/*
: >"$calls"
make_pci_device 0000:00:02.0 0x8086 0x0300
printf '# udev rules for Xbox controllers\n' >"$udev/95-xpadneo.rules"
output=$(run_gaming)
grep -qx 'install-steam' "$calls" || fail "happy path installs Steam through the internal" "$(cat "$calls")"
grep -qx 'install-tools' "$calls" || fail "happy path installs MangoHud/GameMode through the internal" "$(cat "$calls")"
if grep -q 'install-controllers' "$calls"; then
  fail "happy path does not reinstall present controller rules" "$(cat "$calls")"
fi
[[ $output == *"fristad-remove-gaming-steam"* && $output == *"fristad-remove-gaming-tools"* ]] ||
  fail "happy path documents the undo path" "$output"
if [[ $output == *"flatpak"* ]]; then
  fail "gaming setup never suggests Flatpak Steam" "$output"
fi
pass "happy path delegates installs and documents undo"

# Controller udev rules missing, --yes installs controller support.
rm -f "$udev/95-xpadneo.rules"
: >"$calls"
output=$(run_gaming --yes)
grep -qx 'install-controllers' "$calls" || fail "--yes installs missing controller support" "$(cat "$calls")"
[[ $output == *"fristad-pkg-drop xpadneo"* ]] || fail "undo path covers controller packages" "$output"
pass "missing controller rules can be installed with --yes"

# Controller support declined: still installs the core gaming stack, prints guidance.
: >"$calls"
output=$(run_gaming)
grep -qx 'install-steam' "$calls" && grep -qx 'install-tools' "$calls" ||
  fail "declined controller support still installs the core stack" "$(cat "$calls")"
if grep -q 'install-controllers' "$calls"; then
  fail "declined controller support does not install controllers" "$(cat "$calls")"
fi
[[ $output == *"fristad-install-gaming-xbox-controllers"* ]] ||
  fail "declined controller support prints later-run guidance" "$output"
pass "declined controller support prints guidance"
