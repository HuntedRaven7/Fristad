# The Marvell Wi-Fi firmware is for x86 Surfaces only; Snapdragon Surfaces use Qualcomm Wi-Fi.
if fristad-hw-surface && fristad-hw-x86; then
  FRISTAD_PKG_DEFER=1 fristad-pkg-add linux-firmware-marvell
fi
