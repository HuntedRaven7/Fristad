#!/usr/bin/env python3
"""Build a minimal Fristad-only icon font containing just Fristad's mark.

This is an optional minimal-font generator (U+E900 from
assets/fristad-mark.svg plus .notdef). The shipped default/fonts/fristad/fristad.ttf
retains the full upstream brand glyph set so AI/agent launcher icons render,
with U+E900 replaced by Fristad's mark and the family renamed to Fristad.

Requires fontTools (`pip install fonttools`), used only when regenerating the
asset, never at runtime.
"""

import re
from pathlib import Path
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

ROOT = Path(__file__).resolve().parent.parent
SVG = ROOT / "assets/fristad-mark.svg"
OUT = ROOT / "default/fonts/fristad/fristad.ttf"

UPM = 1000
CELL = 80
COLS, ROWS = 16, 12
FONT_NAME = "Fristad"
FAMILY = "Fristad"


def rects_from_svg():
    return [(int(x), int(y)) for x, y in re.findall(
        r'<rect x="(\d+)" y="(\d+)"', SVG.read_text(encoding="utf-8"))]


def build_glyph(rects):
    pen = TTGlyphPen(None)
    for col, row in rects:
        # TTF y increases upward; SVG row 0 is the top.
        x0 = col * CELL
        x1 = x0 + CELL
        y1 = (ROWS - row) * CELL
        y0 = y1 - CELL
        pen.moveTo((x0, y0))
        pen.lineTo((x1, y0))
        pen.lineTo((x1, y1))
        pen.lineTo((x0, y1))
        pen.closePath()
    return pen.glyph()


def main():
    rects = rects_from_svg()
    assert rects, f"no pixel rects found in {SVG}"
    ascender, descender = 1000, -200
    fb = FontBuilder(UPM, isTTF=True)
    fb.setupGlyphOrder([".notdef", "e900"])
    fb.setupCharacterMap({0xE900: "e900"})
    fb.setupGlyf({".notdef": TTGlyphPen(None).glyph(), "e900": build_glyph(rects)})
    fb.setupHorizontalMetrics({
        ".notdef": (COLS * CELL, 0),
        "e900": (COLS * CELL, 0),
    })
    fb.setupHorizontalHeader(ascent=ascender, descent=descender)
    fb.setupNameTable({
        "familyName": FAMILY,
        "styleName": "Regular",
        "uniqueFontIdentifier": "Fristad-Regular-1.0",
        "fullName": f"{FONT_NAME} Regular",
        "psName": "Fristad-Regular",
        "version": "Version 1.000",
    })
    fb.setupOS2(sTypoAscender=ascender, sTypoDescender=descender,
                usWinAscent=ascender, usWinDescent=abs(descender))
    fb.setupPost()
    fb.setupHead()
    OUT.parent.mkdir(parents=True, exist_ok=True)
    fb.save(OUT)
    print(f"wrote {OUT} with {len(rects)} mark pixels and glyph U+E900")


if __name__ == "__main__":
    main()
