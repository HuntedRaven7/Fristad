echo "Enable the ASUS Zenbook A14 (UX3407NA) front camera relay and tuning"

if ! fristad-hw-aarch64-qualcomm || ! fristad-hw-match-device-tree asus,zenbook-a14-ux3407na; then
  exit 0
fi

if fristad-pkg-missing asus-zenbook-a14-ux3407na-support; then
  if ! pacman -Si asus-zenbook-a14-ux3407na-support >/dev/null 2>&1; then
    echo "Waiting for asus-zenbook-a14-ux3407na-support to land in the repository"
    exit 75
  fi

  fristad-pkg-add asus-zenbook-a14-ux3407na-support
  sudo modprobe v4l2loopback || true
  sudo udevadm control --reload-rules || true
  sudo udevadm trigger --subsystem-match=dma_heap || true
  fristad-state set reboot-required
fi

camera_dt_node="/sys/firmware/devicetree/base/soc@0/cci@ac16000/i2c-bus@1/camera@36"
if [[ ! -e $camera_dt_node ]]; then
  echo "Waiting for the ASUS Zenbook A14 front camera device-tree node after reboot"
  fristad-state set reboot-required
  exit 75
fi

if ! fristad-camera-tuning on; then
  echo "Camera tuning not applied yet. After logging in, run: fristad camera tuning on" >&2
  exit 1
fi
