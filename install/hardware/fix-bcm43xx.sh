# Install Wi-Fi drivers for Broadcom chips found in some x86 laptops:
# - BCM4360 (14e4:43a0)
# - BCM4331 (14e4:4331)

if fristad-hw-pci 14e4:43a0 14e4:4331; then
  echo "BCM4360 / BCM4331 detected"
  FRISTAD_PKG_DEFER=1 fristad-pkg-add broadcom-wl-dkms
fi
