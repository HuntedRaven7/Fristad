#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

# Fristad ships no upstream Omarchy wallpaper, intro or loop art. Every theme
# carries Fristad-generated backgrounds, credits, and a Fristad preview.
mapfile -t themes < <(find "$ROOT/themes" -mindepth 1 -maxdepth 1 -type d -name '*' ! -name wallpapers | sort)
(( ${#themes[@]} == 24 )) || fail "all 24 upstream theme palettes are bundled" "got ${#themes[@]}"

for theme in "${themes[@]}"; do
  name=${theme##*/}
  bg="$theme/backgrounds"
  [[ -d $bg ]] || fail "$name ships a backgrounds directory"
  compgen -G "$bg/fristad-*.png" >/dev/null ||
    fail "$name ships original generated backgrounds"
  [[ -s $bg/CREDITS.md ]] || fail "$name credits its wallpapers"
  [[ -s $theme/preview.png ]] || fail "$name ships a regenerated preview"
  # No upstream Omarchy background stills, intros or loops.
  ! find "$bg" -type f \( -iname '*totoro*' -o -iname '*severance*' -o -iname '*fury*' -o -iname '*starbase*' -o -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' \) -print -quit |
    grep -q . || fail "$name ships no upstream art or videos"
done
pass "every theme ships original backgrounds, credits and a Fristad preview"

# Vendored third-party stills must be pinned in CREDITS and covered by a
# license text in themes/wallpapers/LICENSES/.
licenses="$ROOT/themes/wallpapers/LICENSES"
[[ -s $licenses/rose-pine-CC0.txt && -s $licenses/tokyo-night-MIT.txt && -s $licenses/catppuccin-MIT.txt ]] ||
  fail "vendored wallpaper licenses are included"
for still in "$ROOT"/themes/*/backgrounds/*-cc0-*.png "$ROOT"/themes/*/backgrounds/*-mit-*.png; do
  [[ -f $still ]] || continue
  name=${still##*/}
  theme_dir=$(dirname "$still")
  grep -Fq "$name" "$theme_dir/CREDITS.md" ||
    fail "$name is credited in its theme's CREDITS.md"
done
pass "vendored stills are credited and their licenses are bundled"
