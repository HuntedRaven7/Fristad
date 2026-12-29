echo "Enable Panel Self Refresh on the ASUS Zenbook A14 (UX3407NA)"

# See install/hardware/asus/fix-asus-zenbook-a14-ux3407na-boot.sh. Adds
# msm.psr_enabled=1 to the zenbook-a14-ux3407na boot drop-in and rebuilds the
# boot image once per machine.
rebuild_marker="${FRISTAD_LIMINE_REBUILD_MARKER:-/var/lib/fristad/migrations/1797807424}"

if ! fristad-hw-aarch64-qualcomm || ! fristad-hw-match-device-tree asus,zenbook-a14-ux3407na; then
  exit 0
fi

[[ ! -e $rebuild_marker ]] || exit 0

sudo env PATH="$PATH" FRISTAD_PATH="$FRISTAD_PATH" bash -euo pipefail -c '
  source "$FRISTAD_PATH/install/hardware/asus/fix-asus-zenbook-a14-ux3407na-boot.sh"
'

if ! sudo fristad-boot-rebuild; then
  echo "A boot image was not rebuilt. Fix the error above, then run fristad-migrate again before rebooting." >&2
  exit 1
fi

fristad-state set reboot-required
sudo install -Dm644 /dev/null "$rebuild_marker"
