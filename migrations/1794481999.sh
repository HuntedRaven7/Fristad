echo "Show the disk unlock prompt on the Lenovo IdeaCentre Mini 01Q8X10 (Snapdragon X Plus and Snapdragon X)"

# See install/hardware/lenovo/fix-lenovo-ideacentre-mini-boot.sh.
rebuild_marker="${FRISTAD_LIMINE_REBUILD_MARKER:-/var/lib/fristad/migrations/1794481999}"

if ! fristad-hw-aarch64-qualcomm || ! fristad-hw-match "IdeaCentre Mini 01Q8X10"; then
  exit 0
fi

sudo env PATH="$PATH" FRISTAD_PATH="$FRISTAD_PATH" bash -euo pipefail -c '
  source "$FRISTAD_PATH/install/hardware/lenovo/fix-lenovo-ideacentre-mini-boot.sh"
'

# A marker records the machine-wide rebuild: another user's run must not repeat
# it, while a missing marker still retries an interrupted rebuild.
if [[ ! -e $rebuild_marker ]]; then
  rebuild_log=$(mktemp)
  trap 'rm -f "$rebuild_log"' EXIT
  sudo limine-mkinitcpio 2>&1 | tee "$rebuild_log"

  # limine-mkinitcpio reports a kernel it could not rebuild and still exits 0.
  # That image lacks the display drivers, so the migration stays pending.
  if grep -q 'mkinitcpio failed for kernel' "$rebuild_log"; then
    echo "A boot image was not rebuilt. Fix the error above, then run fristad-migrate again before rebooting." >&2
    exit 1
  fi

  sudo install -Dm644 /dev/null "$rebuild_marker"
  fristad-state set reboot-required
fi
