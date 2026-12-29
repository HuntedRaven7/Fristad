#!/bin/bash

# Fixture-driven detection and application tests for x86_64 hardware profiles.

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

dmi_root="$work/dmi/sys/class/dmi/id"
pci_root="$work/pci"
power_root="$work/power"
state_file="$work/state/current"

profile_env() {
  FRISTAD_DMI_ROOT="$dmi_root" \
  FRISTAD_PCI_DEVICES_PATH="$pci_root" \
  FRISTAD_POWER_SUPPLY_PATH="$power_root" \
  FRISTAD_PROFILE_STATE_FILE="$state_file" \
  "$@"
}

reset_fixture() {
  rm -rf "$dmi_root" "$pci_root" "$power_root"
  mkdir -p "$dmi_root" "$pci_root" "$power_root"
}

set_dmi() {
  local field value
  reset_fixture
  for field in sys_vendor product_name product_family; do
    value="${1:-}"
    shift || true
    [[ -n $value ]] && printf '%s\n' "$value" >"$dmi_root/$field"
  done
}

add_pci_device() {
  local slot="$1" vendor="$2" device="$3" class="$4"
  local dir="$pci_root/$slot"
  mkdir -p "$dir"
  printf '%s\n' "$vendor" >"$dir/vendor"
  printf '%s\n' "$device" >"$dir/device"
  printf '%s\n' "$class" >"$dir/class"
}

add_battery() {
  local dir="$power_root/BAT0"
  mkdir -p "$dir"
  printf '1\n' >"$dir/present"
  printf 'Battery\n' >"$dir/type"
  printf 'System\n' >"$dir/scope"
}

registry="$ROOT/install/hardware/profiles/registry.json"
[[ -f $registry ]] || fail "hardware profile registry exists"

# Every registry profile has a fixture DMI/hardware identity and an expected id.
declare -a fixtures=(
  'framework-laptop-16|Framework|Laptop 16|Laptop'
  'asus-rog|ASUSTeK COMPUTER INC.|GZ302EA|ROG'
  'asus-expertbook-b9406|ASUSTeK COMPUTER INC.|ExpertBook B9406|ExpertBook'
  'asus-zenbook-ux5406aa|ASUSTeK COMPUTER INC.|Zenbook UX5406AA|Zenbook'
  'dell-xps|Dell Inc.|XPS 16 9640|XPS'
  'hp-zbook-ultra-g3a|HP|ZBook Ultra G3a 16|ZBook'
  'lenovo-yoga-pro7|LENOVO|Yoga Pro 7 14IAH10|Yoga'
  'razer|Razer|Blade 16|Razer'
  'microsoft-surface|Microsoft Corporation|Surface Laptop 3|Surface'
  'thinkpad|LENOVO|ThinkPad T14s Gen 5|ThinkPad'
)

listed=$(profile_env "$ROOT/bin/fristad-hw-profile" --list)
[[ $listed == "$(jq -r '.profiles[].id' "$registry")" ]] ||
  fail "profile listing follows registry order" "$listed"
pass "profile listing follows registry order"

for fixture in "${fixtures[@]}"; do
  IFS='|' read -r expected vendor product family <<<"$fixture"
  set_dmi "$vendor" "$product" "$family"
  detected=$(profile_env "$ROOT/bin/fristad-hw-profile" --detect)
  [[ $detected == "$expected" ]] ||
    fail "detects $expected from DMI fixture" "expected: $expected, got: $detected"
  pass "detects $expected from DMI fixture"
done

# NVIDIA hybrid-graphics laptop: two display controllers and a system battery.
set_dmi "Dell Inc." "Precision 5680" "Precision"
add_pci_device 0000:00:02.0 0x8086 0x3ea0 0x030000
add_pci_device 0000:01:00.0 0x10de 0x2790 0x030200
add_battery
detected=$(profile_env "$ROOT/bin/fristad-hw-profile")
[[ $detected == "nvidia-laptop" ]] ||
  fail "detects nvidia-laptop for a hybrid NVIDIA GPU with a battery" "$detected"
pass "detects nvidia-laptop for a hybrid NVIDIA GPU with a battery"

# Same GPU without a battery is a desktop / non-hybrid NVIDIA machine.
rm -rf "$power_root" && mkdir -p "$power_root"
detected=$(profile_env "$ROOT/bin/fristad-hw-profile")
[[ $detected == "nvidia-desktop" ]] ||
  fail "detects nvidia-desktop without a system battery" "$detected"
pass "detects nvidia-desktop without a system battery"

# One NVIDIA display controller only (no hybrid iGPU) is not a hybrid laptop.
set_dmi "Dell Inc." "Precision 5680" "Precision"
add_battery
add_pci_device 0000:01:00.0 0x10de 0x2790 0x030200
detected=$(profile_env "$ROOT/bin/fristad-hw-profile")
[[ $detected == "nvidia-desktop" ]] ||
  fail "requires multiple display controllers for nvidia-laptop" "$detected"
pass "requires multiple display controllers for nvidia-laptop"

# Unknown vendor and empty DMI fall through to generic.
set_dmi "Unknown Vendor" "Unknown Model" "Unknown"
detected=$(profile_env "$ROOT/bin/fristad-hw-profile")
[[ $detected == "generic" ]] || fail "unknown DMI falls back to generic" "$detected"
pass "unknown DMI falls back to generic"

reset_fixture
detected=$(profile_env "$ROOT/bin/fristad-hw-profile")
[[ $detected == "generic" ]] || fail "empty DMI falls back to generic" "$detected"
pass "empty DMI falls back to generic"

# A partial DMI tree (one file missing) must not abort detection.
set_dmi "Framework" "Laptop 16" "Laptop"
rm -f "$dmi_root/product_family"
detected=$(profile_env "$ROOT/bin/fristad-hw-profile")
[[ $detected == "framework-laptop-16" ]] ||
  fail "missing DMI files are treated as empty" "$detected"
pass "missing DMI files are treated as empty"

# Application: scratch registry + stub fixups for every path named in the
# registry, so --apply can be tested without touching the host.
scratch_hw="$work/scratch/hardware"
mkdir -p "$scratch_hw/profiles"
cp "$registry" "$scratch_hw/profiles/registry.json"
apply_log="$work/apply.log"
while IFS= read -r fixup; do
  mkdir -p "$(dirname -- "$scratch_hw/$fixup")"
  printf 'printf "%%s\\n" "%s" >>"%s"\n' "$fixup" "$apply_log" >"$scratch_hw/$fixup"
done < <(jq -r '[.profiles[].fixups[]] | unique[]' "$registry")

apply_env() {
  FRISTAD_DMI_ROOT="$dmi_root" \
  FRISTAD_PCI_DEVICES_PATH="$pci_root" \
  FRISTAD_POWER_SUPPLY_PATH="$power_root" \
  FRISTAD_PROFILE_REGISTRY="$scratch_hw/profiles/registry.json" \
  FRISTAD_PROFILE_STATE_FILE="$state_file" \
  PATH="$ROOT/bin:$PATH" \
  "$@"
}

set_dmi "Framework" "Laptop 16" "Laptop"
output=$(apply_env "$ROOT/bin/fristad-hw-profile" --apply)
got=$(sort "$apply_log")
want=$(printf '%s\n' \
  'profiles/framework-laptop-16/qmk-hid-package.sh' \
  'profiles/framework-laptop-16/qmk-hid-udev.sh' | sort)
[[ $got == "$want" ]] || fail "applies only the detected profile's fixups" "got: $got"
[[ $(<"$state_file") == "framework-laptop-16" ]] ||
  fail "records the applied profile id"
apply_env "$ROOT/bin/fristad-hw-profile" --check >/dev/null ||
  fail "--check passes when the applied profile is current"
pass "applies only the detected profile's fixups and records state"

: >"$apply_log"
apply_env "$ROOT/bin/fristad-hw-profile" --apply >/dev/null
[[ ! -s $apply_log ]] || fail "reapplying an unchanged profile does nothing"
apply_env "$ROOT/bin/fristad-hw-profile" --apply --force >/dev/null
[[ $(sort "$apply_log") == "$want" ]] ||
  fail "--force re-applies an unchanged profile"
pass "reapply is idempotent unless --force is given"

# Hardware change: new DMI identity changes the detected profile.
set_dmi "ASUSTeK COMPUTER INC." "ExpertBook B9406" "ExpertBook"
if apply_env "$ROOT/bin/fristad-hw-profile" --check >/dev/null; then
  fail "--check detects a hardware profile change"
fi
: >"$apply_log"
output=$(apply_env "$ROOT/bin/fristad-hw-profile" --apply)
[[ $output == *"framework-laptop-16 -> asus-expertbook-b9406"* ]] ||
  fail "application reports the profile change" "$output"
got=$(sort "$apply_log")
want=$(printf '%s\n' \
  'profiles/asus-expertbook-b9406/fix-display.sh' \
  'profiles/asus-expertbook-b9406/fix-touchpad.sh' \
  'profiles/asus/fix-asus-ptl-display-backlight.sh' | sort)
[[ $got == "$want" ]] || fail "applies the new profile's fixups on hardware change" "got: $got"
[[ $(<"$state_file") == "asus-expertbook-b9406" ]] ||
  fail "updates the stored profile on hardware change"
pass "applies the new profile on hardware change"

# Hybrid NVIDIA laptop coverage through the same application path.
set_dmi "Dell Inc." "Precision 5680" "Precision"
add_pci_device 0000:00:02.0 0x8086 0x3ea0 0x030000
add_pci_device 0000:01:00.0 0x10de 0x2790 0x030200
add_battery
: >"$apply_log"
apply_env "$ROOT/bin/fristad-hw-profile" --apply >/dev/null
got=$(sort "$apply_log")
want=$(printf '%s\n' 'nvidia.sh' 'vulkan.sh' | sort)
[[ $got == "$want" ]] || fail "applies NVIDIA laptop driver fixups" "got: $got"
pass "applies NVIDIA laptop driver fixups"

# A missing fixup is an error, not a silently applied partial profile.
rm -f "$scratch_hw/vulkan.sh"
if apply_env "$ROOT/bin/fristad-hw-profile" --apply --force >"$work/missing.log" 2>&1; then
  fail "--apply fails when a profile fixup is missing"
fi
grep -q 'missing hardware profile fixup: vulkan.sh' "$work/missing.log" ||
  fail "--apply names the missing fixup"
pass "--apply fails when a profile fixup is missing"

# The install/first-boot entrypoint must route through the profile leaf, and
# image deferral must enumerate only run_logged lines under hardware/.
export FRISTAD_INSTALL="$ROOT/install"
source "$ROOT/install/helpers/image-target.sh"
steps=$(
  run_logged() {
    [[ $1 == "$FRISTAD_INSTALL"/hardware/*.sh && $1 != *..* ]] || return 1
    printf '%s\n' "${1#"$FRISTAD_INSTALL"/}"
  }
  source "$FRISTAD_INSTALL/hardware/all.sh"
)
grep -qx 'hardware/profile.sh' <<<"$steps" ||
  fail "all.sh queues the hardware profile leaf" "$steps"
if grep -qE 'hardware/(apple/|profiles/|asus/|framework/|hp/|lenovo/)' <<<"$steps"; then
  fail "all.sh queues no vendor-profile or dead-platform leaves" "$steps"
fi
pass "all.sh queues the profile leaf and no moved/dead leaves"

[[ ! -e $ROOT/install/hardware/apple ]] || fail "dead Apple hardware directory is gone"
if grep -rq 'hardware/apple' "$ROOT/install/hardware"; then
  fail "no hardware leaves reference the removed Apple directory"
fi
pass "dead Apple hardware fixups are gone"

# README's supported-hardware section is generated from the registry.
python3 "$ROOT/scripts/generate-supported-hardware.py" --check >/dev/null ||
  fail "README supported-hardware section matches the registry"
python3 - "$registry" "$ROOT/README.md" <<'PY'
import json
import sys
from pathlib import Path

registry = json.loads(Path(sys.argv[1]).read_text())
readme = Path(sys.argv[2]).read_text()
block = readme.split("<!-- BEGIN SUPPORTED HARDWARE -->", 1)[1].split("<!-- END SUPPORTED HARDWARE -->", 1)[0]
missing = [p["id"] for p in registry["profiles"] if f"`{p['id']}`" not in block]
sys.exit(1 if missing else 0)
PY
pass "README lists every profile from the registry"
