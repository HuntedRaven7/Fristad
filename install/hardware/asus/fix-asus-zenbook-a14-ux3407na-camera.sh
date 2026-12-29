# Front camera support for the ASUS Zenbook A14 X2 (UX3407NA, Snapdragon X2 Elite / Glymur).
#
# Installs asus-zenbook-a14-ux3407na-support for the system plumbing (v4l2loopback
# module config, dma_heap and IR emitter udev rules, and WirePlumber rules hiding
# raw CAMSS and IR nodes). The webcam relay and image tunings run in userland via
# fristad-camera-tuning (started at first-run).

if fristad-hw-aarch64-qualcomm && fristad-hw-match-device-tree asus,zenbook-a14-ux3407na; then
  if [[ ${FRISTAD_IMAGE_DEFERRED_HARDWARE:-} == "1" ]]; then
    fristad-pkg-add asus-zenbook-a14-ux3407na-support

    # An image's first boot runs this after boot loaded modules and finishes
    # without rebooting, so load v4l2loopback now for fristad-camera-tuning.
    if fristad-pkg-present asus-zenbook-a14-ux3407na-support; then
      sudo modprobe v4l2loopback || true
      sudo udevadm control --reload-rules || true
      sudo udevadm trigger --subsystem-match=dma_heap || true
    fi
  else
    FRISTAD_PKG_DEFER=1 fristad-pkg-add asus-zenbook-a14-ux3407na-support
  fi
fi
