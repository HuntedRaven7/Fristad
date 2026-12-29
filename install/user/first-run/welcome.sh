# Toasts stack newest-on-top, so the theme invitation goes first to sit below
# the keybindings one.
fristad-notification-send -u critical -g 󰸌 "$(fristad-i18n firstRun.themeTitle)" \
  "$(fristad-i18n firstRun.themeBody)" \
  --exec fristad-shell shell summon fristad.image-picker '{"source":"themes"}'

# The catalog entry holds a real newline, not a literal \n: the card renders the
# body as it arrives, and elides past three lines.
fristad-notification-send -u critical -g  "$(fristad-i18n firstRun.keybindingsTitle)" \
  "$(fristad-i18n firstRun.keybindingsBody)" \
  --exec fristad-menu-keybindings
