echo "Give Snapdragon power profiles a CPU frequency floor for bursty work"

# See bin/fristad-powerprofiles-floor. Another user's run has already enabled
# the service, so it is only started.
if ! fristad-hw-aarch64-qualcomm; then
  exit 0
fi

if [[ ! -e /etc/systemd/system/fristad-powerprofiles-floor.service ]]; then
  sudo env PATH="$PATH" FRISTAD_PATH="$FRISTAD_PATH" bash -euo pipefail -c '
    source "$FRISTAD_PATH/install/hardware/qualcomm/powerprofiles-floor.sh"
  '
fi

sudo systemctl start fristad-powerprofiles-floor.service
