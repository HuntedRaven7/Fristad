# NVMe link speed on the ASUS Zenbook A16 UX3607OA (Snapdragon X2 Elite).
#
# At PCIe Gen4 the link to the SSD corrupts under whole-machine load until the
# drive drops off the bus and the laptop resets. Gen3 holds under the same load
# and costs nothing measurable, since disk encryption caps throughput well below it.

if fristad-hw-aarch64-qualcomm && fristad-hw-match "UX3607OA"; then
  install -Dm644 "$FRISTAD_PATH/default/systemd/system/fristad-zenbook-a16-nvme-gen3.service" \
    /etc/systemd/system/fristad-zenbook-a16-nvme-gen3.service
  systemctl enable fristad-zenbook-a16-nvme-gen3.service

  # An image's first boot runs this after the boot's start jobs are queued, so
  # cap the link now rather than waiting for a second boot.
  if [[ ${FRISTAD_IMAGE_DEFERRED_HARDWARE:-} == "1" ]]; then
    systemctl start --no-block fristad-zenbook-a16-nvme-gen3.service || true
  fi
fi
