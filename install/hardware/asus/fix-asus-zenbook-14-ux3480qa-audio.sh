# Speakers and microphones on the ASUS Zenbook 14 UX3480QA (Snapdragon X
# X1-26-100). alsa-ucm-conf has no profile for its sound card, so the package
# points the card at the ThinkPad T14s profile, as alsa-ucm-conf does for the
# Zenbook A14.

if fristad-hw-aarch64-qualcomm && fristad-hw-match "UX3480QA"; then
  FRISTAD_PKG_DEFER=1 fristad-pkg-add asus-zenbook-14-ux3480qa-audio
fi
