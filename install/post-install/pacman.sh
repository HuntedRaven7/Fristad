# Configure pacman after package installation completes. Offline target package
# installs use the live ISO's offline pacman.conf until this final restore,
# which copies the Gems channel's pacman.conf and the public Arch mirrorlist
# (install/helpers/pacman.sh, omarchy-apply-pacman). A Mac's image brings
# its keyrings, as the ISO does on x86; every other aarch64 platform installs
# Arch Linux ARM's before its repositories replace the offline ones, and trust
# every installed keyring before the first signed sync.
source "$OMARCHY_PATH/install/helpers/pacman.sh"
source "$OMARCHY_PATH/install/helpers/pacman-keyring.sh"
source "$OMARCHY_PATH/install/helpers/image-target.sh"
platform=$(omarchy-hw-platform)
templates=$(omarchy_pacman_templates "$platform")
alarm_keyring=0
if [[ $platform == aarch64* && $platform != "aarch64-apple" ]]; then
  alarm_keyring=1
fi

if (( alarm_keyring )); then
  omarchy-pkg-add archlinuxarm-keyring
fi

# An install built for a channel with no template (or none) gets stable.
channel=${OMARCHY_MIRROR:-}
[[ -n $channel && -f $templates/pacman-$channel.conf ]] || channel=$(omarchy_pacman_default_channel)
"$OMARCHY_PATH/bin/omarchy-apply-pacman" "$channel"

# An image build leaves the keyring to each machine's first boot, so no two
# share a master key (install/helpers/image-target.sh). An install's keyring
# was started at the beginning of system setup (config/pacman-keyring.sh) and
# lands here, or is made here when it wasn't.
if (( alarm_keyring )); then
  if omarchy_image_init && omarchy_image_manifest_present; then
    install -m 0644 /dev/null "$omarchy_image_keyring_request"
  else
    omarchy_pacman_keyring_finish
  fi
fi

# Wait for CUPS to own the file, the way omarchy-settings does, so pacman does
# not turn the override into a .pacnew during ISO package installation.
if [[ -f $OMARCHY_PATH/etc-overrides/cups-cups-files.conf && -f /etc/cups/cups-files.conf ]]; then
  install -m 0640 -o root -g cups "$OMARCHY_PATH/etc-overrides/cups-cups-files.conf" /etc/cups/cups-files.conf
  rm -f /etc/cups/cups-files.conf.pacnew
fi
