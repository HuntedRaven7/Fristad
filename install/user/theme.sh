# Setup user theme folder and seed the default only when no theme exists yet.
mkdir -p ~/.config/fristad/themes

# A theme made for this computer comes first, then the one the region names (docs/regions.md).
default_theme=$(fristad-theme-default)

if [[ ! -s $HOME/.local/state/fristad/current/theme.name ]]; then
  # iso-chroot and provision-owner both run without a live session to notify.
  if [[ ${FRISTAD_SETUP_CONTEXT:-runtime} != "runtime" ]]; then
    FRISTAD_THEME_HEADLESS=1 fristad-theme-set "$default_theme"
    rm -f ~/.config/google-chrome/SingletonLock ~/.config/chromium/SingletonLock # otherwise archiso owns the browser singleton
  else
    fristad-theme-set "$default_theme"
  fi
fi
fristad-theme-set-pi --activate
fristad-theme-set-fcitx5 --activate
# A headless theme set skips the retints, so the seeded config would keep its
# default icon theme until the first switch.
fristad-theme-set-qt

mkdir -p ~/.config/btop/themes
ln -snf "$HOME/.local/state/fristad/current/theme/btop.theme" ~/.config/btop/themes/current.theme
