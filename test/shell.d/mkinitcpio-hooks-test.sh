#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

etc="$test_tmp/etc"
omarchy_hooks="base udev keyboard autodetect omarchy-splash microcode modconf kms keymap consolefont block encrypt filesystems fsck omarchy-snapshot-overlay omarchy-restore"

# The kernel being built, as modinfo answers for it.
cat >"$test_tmp/modinfo" <<'SH'
#!/bin/bash
[[ $1 == -k && $2 == "$KERNELVERSION" && $3 == -F && $4 == filename ]] || exit 1
if [[ " ${KERNEL_MODULES-thunderbolt} " == *" $5 "* ]]; then
  printf '/usr/lib/modules/%s/kernel/%s.ko.zst\n' "$KERNELVERSION" "$5"
elif [[ " ${KERNEL_BUILTINS-} " == *" $5 "* ]]; then
  printf '(builtin)\n'
else
  exit 1
fi
SH
chmod +x "$test_tmp/modinfo"

# The system's tools, less the boot splash's runtime, which the baseline checks
# for before naming omarchy-splash, and less an installed Omarchy's commands.
mkdir -p "$test_tmp/tools" "$test_tmp/fixture/bin"
ln -s /usr/bin/* "$test_tmp/tools/"
rm -f "$test_tmp/tools/sway" "$test_tmp/tools/seatd-launch" "$test_tmp/tools/quickshell" "$test_tmp"/tools/omarchy-*
cp "$test_tmp/modinfo" "$test_tmp/fixture/bin/"
for command in sway seatd-launch quickshell; do
  printf '#!/bin/bash\n' >"$test_tmp/fixture/bin/$command"
  chmod +x "$test_tmp/fixture/bin/$command"
done

new_etc() {
  rm -rf "$etc"
  mkdir -p "$etc/mkinitcpio.conf.d"
  cat >"$etc/mkinitcpio.conf" <<'CONF'
MODULES=()
BINARIES=()
FILES=()
HOOKS=(base systemd autodetect microcode modconf kms keyboard sd-vconsole block filesystems fsck)
CONF
  cp "$ROOT"/etc/mkinitcpio.conf.d/*.conf "$etc/mkinitcpio.conf.d/"
}

drop_in() {
  cat >"$etc/mkinitcpio.conf.d/$1"
}

vconsole="$test_tmp/vconsole.conf"
mount_events="$test_tmp/20-mount-events.conf"
cp "$ROOT/etc/systemd/system.conf.d/20-mount-events.conf" "$mount_events"
compose() {
  local config="$test_tmp/buildconfig" conf
  local -a conf_files=()
  mapfile -d '' conf_files < <(LC_ALL=C.UTF-8 find "$etc/mkinitcpio.conf.d" -maxdepth 1 -xtype f -name '*.conf' -print0 |
    sed -z 's/.*\///' | LC_ALL=C.UTF-8 sort -zVu)
  cat -- "$etc/mkinitcpio.conf" >"$config"
  for conf in "${conf_files[@]}"; do
    cat -- "$etc/mkinitcpio.conf.d/$conf" >>"$config"
  done
  sed -i -e "s|/etc/vconsole.conf|$vconsole|g" \
    -e "s|/etc/systemd/system.conf.d/20-mount-events.conf|$mount_events|g" "$config"

  KERNELVERSION=6.99.0-test PATH="$test_tmp/fixture/bin:$ROOT/bin:$test_tmp/tools" "$BASH" -c '
    . "$1" || exit 1
    printf "HOOKS=%s\nMODULES=%s\nFILES=%s\n" "${HOOKS[*]}" "${MODULES[*]}" "${FILES[*]}"
  ' -- "$config"
}

assert_composed() {
  local description="$1" hooks="$2" modules="$3" files="$4"
  local expected actual
  expected=$(printf 'HOOKS=%s\nMODULES=%s\nFILES=%s\n' "$hooks" "$modules" "$files")
  actual=$(compose) || fail "$description" "the drop-ins do not source cleanly"
  [[ $actual == "$expected" ]] ||
    fail "$description" "expected:"$'\n'"$expected"$'\n'"actual:"$'\n'"$actual"
  pass "$description"
}

assert_hooks() {
  local description="$1" expected="$2" actual
  actual=$(compose) || fail "$description" "the drop-ins do not source cleanly"
  actual=$(sed -n 's/^HOOKS=//p' <<<"$actual")
  [[ $actual == "$expected" ]] ||
    fail "$description" "expected: $expected"$'\n'"actual:   $actual"
  pass "$description"
}

new_etc
assert_hooks "x86 starts from the Omarchy baseline" "$omarchy_hooks"
assert_hooks "without the detector the Omarchy baseline stays" "$omarchy_hooks"
rm "$test_tmp/fixture/bin/seatd-launch"
assert_hooks "without the splash's runtime yet, Plymouth draws the prompt" "${omarchy_hooks/omarchy-splash/plymouth}"
cp "$test_tmp/fixture/bin/sway" "$test_tmp/fixture/bin/seatd-launch"

# Drop-ins keep their own hook and module additions.
drop_in 50-example.conf <<<'HOOKS+=(example-late)'
assert_hooks "a platform fragment's hooks survive" "$omarchy_hooks example-late"
rm "$etc/mkinitcpio.conf.d/50-example.conf"

# A Latin layout reaches the image, a non-Latin layout stays out.
printf 'KEYMAP=us\nXKBLAYOUT=us\n' >"$vconsole"
assert_composed "a Latin layout includes vconsole.conf" "$omarchy_hooks" "thunderbolt" "$vconsole"
printf 'KEYMAP=ru\nXKBLAYOUT=ru\n' >"$vconsole"
assert_composed "a non-Latin layout leaves vconsole.conf out" "$omarchy_hooks" "thunderbolt" ""
: >"$vconsole"
