#!/bin/bash

# Add Flathub and FlatPark on first boot, then install Fristad's Flatpak apps.
# Chrome is the default browser, Gradia the screenshot editor, and Discord the
# chat app (all from Flathub); the ArtCraft Launcher comes from FlatPark.
# ArtCraft is alpha-stage, so the launcher is installed without the optional
# host-execution override and the suite's apps are installed on demand.

set -euo pipefail

fristad-flatpak-ensure-flatpark

for app in com.google.Chrome be.alexandervanhee.gradia com.discordapp.Discord org.localsend.localsend_app; do
  if ! flatpak info "$app" >/dev/null 2>&1; then
    flatpak install --user -y --noninteractive flathub "$app"
  fi
done

if ! flatpak info ai.storyteller.artcraft-launcher >/dev/null 2>&1; then
  flatpak install --user -y --noninteractive flatpark ai.storyteller.artcraft-launcher
fi

fristad-notification-send -g 󰸌 "ArtCraft Launcher is ready" \
  "The ArtCraft creative suite is alpha-stage; install individual apps from its launcher (or 'fristad install artcraft --all')." \
  --exec flatpak run ai.storyteller.artcraft-launcher
