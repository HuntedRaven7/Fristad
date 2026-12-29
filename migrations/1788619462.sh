echo "Hand Hermes Desktop the Fristad theme as a skin"

# Only the app Fristad installed under Install > AI follows the theme by itself.
# A Hermes the user set up some other way keeps whatever skin they chose.
fristad-pkg-present hermes-desktop || exit 0

# The same hand-over a fresh install does. A Hermes that is not ready or refuses
# the write is reported and done with there; only Fristad's own failures return.
fristad-theme-set-hermes --activate
