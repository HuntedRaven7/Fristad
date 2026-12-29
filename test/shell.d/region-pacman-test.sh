#!/bin/bash

set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
export TARGET_ROOT="$scratch/target root"
mkdir -p "$TARGET_ROOT/etc/fristad"

# The platform is pinned, so no test reads the host's hardware: x86 unless a
# test says otherwise.
mkdir -p "$scratch/bin"
printf '#!/bin/bash\necho "${REGION_TEST_PLATFORM:-x86}"\n' > "$scratch/bin/fristad-hw-platform"
chmod +x "$scratch/bin/fristad-hw-platform"
export PATH="$scratch/bin:$PATH"
fixture_root() {
  mkdir -p "$1/install/helpers"
  cp "$ROOT/install/helpers/pacman.sh" "$1/install/helpers/"
}
export FRISTAD_PATH="$scratch/root"
fixture_root "$FRISTAD_PATH"
cp -a "$ROOT/default" "$FRISTAD_PATH/"

apply() { "$ROOT/bin/fristad-apply-pacman" "$1" "$TARGET_ROOT"; }

for channel in stable rc edge; do
  apply "$channel"
  cmp "$ROOT/default/pacman/pacman-$channel.conf" "$TARGET_ROOT/etc/pacman.conf"
  cmp "$ROOT/default/pacman/mirrorlist-$channel" "$TARGET_ROOT/etc/pacman.d/mirrorlist"
done
pass "missing region preserves all global channel templates byte for byte"

chmod 600 "$TARGET_ROOT/etc/pacman.conf"
apply stable
[[ $(stat -c %a "$TARGET_ROOT/etc/pacman.conf") == 600 ]] || fail "refresh keeps a customized pacman.conf mode"
chmod 644 "$TARGET_ROOT/etc/pacman.conf"
pass "refresh keeps existing config file modes"

# Unsupported and malformed regions fail before touching config. Fristad
# operates no China mirror (issues #7, #13), so the China profile is retired
# separately and no longer adds upstream mirror endpoints.
cp "$TARGET_ROOT/etc/pacman.conf" "$scratch/before.conf"
cp "$TARGET_ROOT/etc/pacman.d/mirrorlist" "$scratch/before.mirrors"
for region in CN chn zz '../cn' '$(touch NEVER_EXECUTE)'; do
  printf '%s\n' "$region" > "$TARGET_ROOT/etc/fristad/region"
  if apply stable > "$scratch/error" 2>&1; then
    fail "invalid region accepted: $region"
  fi
  cmp "$scratch/before.conf" "$TARGET_ROOT/etc/pacman.conf"
  cmp "$scratch/before.mirrors" "$TARGET_ROOT/etc/pacman.d/mirrorlist"
done
pass "unsupported and malformed regions fail before replacing either config"

printf 'global\n' > "$TARGET_ROOT/etc/fristad/region"
apply stable
cmp "$ROOT/default/pacman/pacman-stable.conf" "$TARGET_ROOT/etc/pacman.conf"
cmp "$ROOT/default/pacman/mirrorlist-stable" "$TARGET_ROOT/etc/pacman.d/mirrorlist"
pass "users can opt out of regional repository defaults"

# Refresh renders these files unprivileged and hands root plain copies; its
# privileged path is covered in the sudo-boundary sandbox, never on the host.
mkdir -p "$scratch/rendered"
"$ROOT/bin/fristad-apply-pacman" --render rc "$scratch/rendered" "$TARGET_ROOT"
rg -qxF '# Server = <gems-repo>/rc/$arch  # TODO(#7): wire Gems package repository' "$scratch/rendered/pacman.conf"
[[ $(<"$scratch/rendered/mirrorlist") == 'Server = https://geo.mirror.pkgbuild.com/$repo/os/$arch' ]] ||
  fail "render uses public Arch mirrors"
cmp "$scratch/before.conf" "$TARGET_ROOT/etc/pacman.conf"
pass "render builds the channel files without touching the target"

if "$ROOT/bin/fristad-apply-pacman" --render dev "$scratch/rendered" "$TARGET_ROOT" > "$scratch/error" 2>&1; then
  fail "render accepts a nonexistent dev pacman template"
fi
pass "render rejects channels without pacman templates"

# The installer derives the region from the chosen timezone, so every profile
# needs a mapping, and no timezone may select two regions.
python3 - <<'PY'
import os
from pathlib import Path

zoneinfo = Path("/usr/share/zoneinfo")
owners = {}
for profile in sorted((Path(os.environ["ROOT"]) / "default/regions").iterdir()):
    lines = (profile / "timezones").read_text().splitlines()
    # First-boot setup matches whole lines, so a padded entry would never match.
    assert all(line == line.strip() for line in lines), profile
    for line in lines:
        if not line or line.startswith("#"):
            continue
        assert (zoneinfo / line).is_file(), (profile, line)
        owners.setdefault(line, []).append(profile.name)
assert all(len(v) == 1 for v in owners.values()), [k for k, v in owners.items() if len(v) > 1]
PY
pass "region timezones map to one profile each"
