echo "Theme the Fcitx candidate window with the current Fristad theme"

# Activation selects the theme; the refresh then renders it, since the current
# theme was staged before its template existed.
fristad-theme-set-fcitx5 --activate
fristad-theme-refresh
