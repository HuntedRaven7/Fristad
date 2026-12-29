echo "Give the HP OmniBook 3 working speakers and microphones"

# See install/hardware/hp/fix-hp-omnibook-3-speakers.sh. The sound card comes
# with linux-fristad-dtbs' OmniBook 3 tree, so it comes up from the next boot.
# Migrations run once per user, so a later user finds the package installed
# and leaves the machine as it is.
if ! fristad-hw-aarch64-qualcomm || ! fristad-hw-match "OmniBook 3 Laptop" || fristad-pkg-present hp-omnibook-3-audio; then
  exit 0
fi

fristad-pkg-add hp-omnibook-3-audio
fristad-state set reboot-required
