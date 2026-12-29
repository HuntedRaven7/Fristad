echo "Add Terminal and Browser to the app launcher"

# Only these two, so apps the user removed from the launcher stay removed.
mkdir -p ~/.local/share/applications
cp "$FRISTAD_PATH/applications/fristad-terminal.desktop" "$FRISTAD_PATH/applications/fristad-browser.desktop" ~/.local/share/applications/
update-desktop-database ~/.local/share/applications
fristad-theme-set-icons || true
