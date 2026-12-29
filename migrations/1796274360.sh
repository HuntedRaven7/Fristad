echo "Include Adreno X2 AQE microcode in the Snapdragon X2 initramfs"

# See install/hardware/qualcomm/glymur-display.sh. The boot image picks the
# firmware up the next time it is rebuilt, which every kernel update does; the
# early-boot -ENOENT error is harmless until then because gen80100_aqe.fw loads
# once rootfs mounts, so this does not rebuild the boot image now.
if ! fristad-hw-aarch64-qualcomm || ! fristad-hw-match-device-tree qcom,glymur qcom,mahua qcom,kalambo; then
  exit 0
fi

# Another user's run already updated it.
if grep -Fq "qcom/gen80100_aqe.fw" /etc/mkinitcpio.conf.d/qualcomm-glymur-display.conf 2>/dev/null; then
  exit 0
fi

sudo env PATH="$PATH" FRISTAD_PATH="$FRISTAD_PATH" bash -euo pipefail -c '
  source "$FRISTAD_PATH/install/hardware/qualcomm/glymur-display.sh"
'
