echo "Enable Panel Self Refresh on the Anduril BlueChip"

# See install/hardware/anduril/fix-anduril-bluechip-boot.sh. Adds
# msm.psr_enabled=1 to the bluechip boot drop-in and rebuilds the boot image
# once per machine.
rebuild_marker="${FRISTAD_LIMINE_REBUILD_MARKER:-/var/lib/fristad/migrations/1795789868}"

if ! fristad-hw-aarch64-qualcomm || ! fristad-hw-match-device-tree anduril,bluechip; then
  exit 0
fi

sudo env PATH="$PATH" FRISTAD_PATH="$FRISTAD_PATH" bash -euo pipefail -c '
  source "$FRISTAD_PATH/install/hardware/anduril/fix-anduril-bluechip-boot.sh"
'

if [[ ! -e $rebuild_marker ]]; then
  if ! sudo fristad-boot-rebuild; then
    echo "A boot image was not rebuilt. Fix the error above, then run fristad-migrate again before rebooting." >&2
    exit 1
  fi

  sudo install -Dm644 /dev/null "$rebuild_marker"
  fristad-state set reboot-required
fi
