#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

# On x86_64 the two setup leaves and first run call the dispatcher, which has
# no registered platform entrypoints, so they are no-ops there.

hardware_leaf="$ROOT/install/hardware/platform-setup.sh"
user_leaf="$ROOT/install/user/platform-setup.sh"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

lifecycle=$tmp/lifecycle
mkdir -p "$lifecycle/usr/lib/fristad/mac" "$lifecycle/usr/lib/fristad/mac-boot"
for entry in mac/setup-system mac/setup-user mac-boot/setup-boot; do
  printf '#!/bin/bash\necho ran\n' >"$lifecycle/usr/lib/fristad/$entry"
  chmod 755 "$lifecycle/usr/lib/fristad/$entry"
done
chmod -R go-w "$lifecycle"

leaf() {
  local script=$1
  shift
  rm -f "$tmp/ran"
  env "$@" FRISTAD_LIFECYCLE_ROOT="$lifecycle" PATH="$ROOT/bin:$PATH" \
    bash -eE -c 'source "$1"' bash "$script" >"$tmp/output" 2>&1
}

leaf "$hardware_leaf" || fail "x86: the system setup leaf runs" "$(cat "$tmp/output")"
[[ ! -s $tmp/output ]] || fail "x86: the system setup leaf runs nothing and says nothing" "$(cat "$tmp/output")"
leaf "$hardware_leaf" FRISTAD_IMAGE_DEFERRED_HARDWARE=1 || fail "x86: the system setup leaf is a no-op on an image's first boot"
pass "x86: the system setup leaf is a no-op, even with stale platform entrypoints on disk"

leaf "$user_leaf" FRISTAD_IMAGE_ROOT="$tmp/booted" || fail "x86: the user setup leaf runs" "$(cat "$tmp/output")"
[[ ! -s $tmp/output ]] || fail "x86: the user setup leaf runs nothing and says nothing" "$(cat "$tmp/output")"
pass "x86: the user setup leaf is a no-op, even with stale platform entrypoints on disk"

first_bin=$tmp/first-bin
first_root=$tmp/fristad
mkdir -p "$first_bin" "$first_root/install/user/first-run" "$tmp/home"
cat >"$first_bin/fristad-done" <<'SH'
#!/bin/bash
case "$1:$2" in
  check:first-run-user) exit 1 ;;
  mark:first-run-user) touch "$FIRST_RUN_MARKER" ;;
esac
SH
for helper in fristad-provision-user fristad-hook-install fristad-theme-set-splash fristad-notification-wait; do
  printf '#!/bin/bash\nexit 0\n' >"$first_bin/$helper"
done
chmod +x "$first_bin"/*
for script in "$ROOT"/install/user/first-run/*.sh; do
  printf 'exit 0\n' >"$first_root/install/user/first-run/${script##*/}"
done

HOME="$tmp/home" FRISTAD_PATH="$first_root" FIRST_RUN_MARKER="$tmp/first-run-marker" \
  FRISTAD_LIFECYCLE_ROOT="$lifecycle" PATH="$first_bin:$ROOT/bin:$PATH" \
  bash "$ROOT/bin/fristad-provision-first-run" >"$tmp/output" 2>&1 || fail "x86: first run finishes" "$(cat "$tmp/output")"
[[ ! -e $tmp/lifecycle/ran && -e $tmp/first-run-marker ]] || fail "x86: first run runs no platform setup and completes"
pass "x86: first run runs no platform setup and completes"
