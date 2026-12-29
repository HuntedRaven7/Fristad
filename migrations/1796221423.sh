echo "Give the HP OmniBook Ultra 14 working speakers and microphones"

# See install/hardware/hp/fix-hp-omnibook-ultra-14-speakers.sh. Migrations run
# once per user, so a later user finds the package installed and leaves the
# machine as it is.
if ! fristad-hw-aarch64-qualcomm || ! fristad-hw-match-device-tree hp,omnibook-ultra-kg0xxx || fristad-pkg-present hp-omnibook-ultra-14-audio; then
  exit 0
fi

fristad-pkg-add hp-omnibook-ultra-14-audio
fristad-state set reboot-required
