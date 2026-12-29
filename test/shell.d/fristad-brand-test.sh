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
! [[ -e $ROOT/default/fonts/fristad/hermes.svg || -e $ROOT/default/fonts/fristad/ladybird.svg ]] ||
  fail "upstream third-party glyph traces are removed"
if python3 -c 'import fontTools' >/dev/null 2>&1; then
  python3 - "$ROOT/default/fonts/fristad/fristad.ttf" <<'PY' || fail "icon font contains only Fristad's own U+E900 glyph"
import sys
from fontTools.ttLib import TTFont
font = TTFont(sys.argv[1])
cmap = font.getBestCmap()
assert set(cmap) == {0xE900}, cmap
assert set(font.getGlyphOrder()) == {'.notdef', 'e900'}, font.getGlyphOrder()
PY
  pass "icon font contains only the Fristad mark at U+E900"
else
  skip "fontTools not installed; skipping icon-font cmap inspection"
fi
