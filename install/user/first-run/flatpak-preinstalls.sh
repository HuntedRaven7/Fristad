#!/bin/bash

# Add Flathub and install Fristad's preinstalled Flatpak applications on first boot.
# Chrome is the default browser, Gradia the screenshot editor, and Discord the chat app.

set -euo pipefail

fristad-flatpak-ensure-flathub

for app in com.google.Chrome be.alexandervanhee.gradia com.discordapp.Discord; do
  if ! flatpak info "$app" >/dev/null 2>&1; then
    flatpak install --user -y --noninteractive flathub "$app"
  fi
done
