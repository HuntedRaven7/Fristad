echo "Give the ASUS ProArt P16 (NVIDIA N1x) speakers ASUS's amplifier tuning"

# See install/hardware/asus/fix-asus-proart-p16-speakers.sh. The amplifiers load
# the new tuning at the next boot. A speaker tuning that waits for it, as the
# P14's does, can now be switched on.
if fristad-hw-aarch64-n1x && fristad-hw-match "H7607BA"; then
  # The ASUS package can be retired once linux-firmware-cirrus ships this tuning.
  if ! fristad-pkg-present asus-proart-p16-audio &&
    ! pacman -Qql linux-firmware-cirrus 2>/dev/null |
      grep -F '/usr/lib/firmware/cirrus/cs35l56-b0-dsp1-misc-10431484-' >/dev/null; then
    if ! pacman -Si asus-proart-p16-audio >/dev/null 2>&1; then
      echo "Waiting for asus-proart-p16-audio to ship before enabling speaker tuning"
      exit 75
    fi
    fristad-pkg-add asus-proart-p16-audio
    fristad-state set reboot-required
  fi

  if fristad-audio-tuning match >/dev/null 2>&1; then
    fristad-pkg-add lsp-plugins-lv2
    # A tuning that cannot apply yet must not stop the remaining migrations.
    fristad-audio-tuning on ||
      echo "Speaker tuning not applied yet. After rebooting, run: fristad audio tuning on"
  fi
fi
