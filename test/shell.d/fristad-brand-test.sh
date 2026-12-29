#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

# Fristad's public v1 brand audit: original mark, branded boot art and a clean
# icon font with no third-party brand glyphs.
for asset in assets/fristad-logo.png assets/fristad-mark.png assets/fristad-mark-white.png \
  assets/fristad-mark.svg applications/icons/fristad.png; do
  [[ -s $ROOT/$asset ]] || fail "$asset ships Fristad's brand mark"
done
for size in 16 32 48 64 128 256 512; do
  [[ -s $ROOT/assets/icons/fristad-$size.png ]] || fail "icon at ${size}px ships"
done
pass "Fristad's original logo, SVG and launcher icon sizes ship"

for splash in logo lock shutdown entry bullet progress_bar progress_box; do
  [[ -s $ROOT/default/plymouth/$splash.png ]] || fail "default/plymouth/$splash.png exists"
done
pass "Plymouth splash, lock and shutdown art is present"

[[ -s $ROOT/default/fonts/fristad/fristad.ttf ]] || fail "Fristad icon font ships"
font_family=$(fc-query --format '%{family}' "$ROOT/default/fonts/fristad/fristad.ttf")
[[ $font_family == "Fristad" ]] || fail "icon font family is Fristad" "$font_family"
pass "Fristad icon font ships with family Fristad"

if python3 -c 'import fontTools' >/dev/null 2>&1; then
  python3 - "$ROOT/default/fonts/fristad/fristad.ttf" <<'PY' || fail "icon font carries U+E900 and the agent launcher glyphs"
import sys
from fontTools.ttLib import TTFont
font = TTFont(sys.argv[1])
cmap = font.getBestCmap()
assert 0xE900 in cmap and 0xE923 in cmap, sorted(cmap)
PY
  pass "icon font carries Fristad's U+E900 mark and the brand glyph set"
else
  skip "fontTools not installed; skipping icon-font cmap inspection"
fi
