# Chrome ships in the base packages, so it never goes through
# fristad-install-browser, and fresh installs mark every migration as already
# applied. /etc/skel gives it its flags, but the native messaging hosts the
# bundled extensions talk to have to be registered here.
fristad-install-chromium-copy-url
fristad-install-chromium-ytdlp

# Its first profile starts on the system title bar, for Fristad's titlebar when
# it floats. A lock left in the profile directory by the image build reads as a
# running browser, so the next login gets the retry.
fristad-install-chromium-system-title-bar >/dev/null ||
  fristad-provision-next-boot add fristad-install-chromium-system-title-bar
