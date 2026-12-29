# Install Sound Open Firmware for Intel audio DSPs. The sof-audio-pci-intel-*
# driver family requires this firmware; without it PipeWire exposes only a
# Dummy Output sink.

if fristad-hw-intel-sof; then
  FRISTAD_PKG_DEFER=1 fristad-pkg-add sof-firmware
fi
