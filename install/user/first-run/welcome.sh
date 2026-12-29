# Picking a theme is step one of the first-boot wizard, so opening the wizard
# replaces the old "Try a different theme" invitation on first login.
bash "$FRISTAD_PATH/install/user/first-run/first-boot-wizard.sh"

# The catalog entry holds a real newline, not a literal \n: the card renders the
# body as it arrives, and elides past three lines.
fristad-notification-send -u critical -g  "$(fristad-i18n firstRun.keybindingsTitle)" \
  "$(fristad-i18n firstRun.keybindingsBody)" \
  --exec fristad-menu-keybindings
