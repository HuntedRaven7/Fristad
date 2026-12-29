echo "Switch Brave Origin from the beta to the stable release"

if fristad-pkg-present brave-origin-beta-bin; then
  default_browser=$(xdg-settings get default-web-browser 2>/dev/null || true)

  fristad-pkg-aur-add brave-origin-bin
  fristad-pkg-drop brave-origin-beta-bin

  mkdir -p ~/.config
  cp -f "$FRISTAD_PATH/config/chromium-flags.conf" ~/.config/brave-origin-flags.conf
  rm -f ~/.config/brave-origin-beta-flags.conf

  if [[ $default_browser == "brave-origin-beta.desktop" ]]; then
    fristad-default-browser brave-origin
  fi
fi
