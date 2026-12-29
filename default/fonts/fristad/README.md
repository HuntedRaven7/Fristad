# Fristad icon font

`fristad.ttf` is Fristad's own icon font, built by
[`scripts/build-fristad-icon-font.py`](../../scripts/build-fristad-icon-font.py)
from [`assets/fristad-mark.svg`](../../assets/fristad-mark.svg) using fontTools.

| Codepoint | Glyph | Source |
|---|---|---|
| `U+E900` | Fristad mark | Ewdard's pixel-art Fristad logo (`assets/fristad-logo.png`), 16×12 crisp-edged pixel grid in `#8C42FB` and `#2F9FFB` |

The inherited upstream font contained dozens of third-party brand glyphs with
no per-glyph license records. Those glyphs are removed for the public v1
asset/trademark audit; only Fristad's own mark ships here.

To rebuild after changing `assets/fristad-mark.svg`:

```sh
pip install fonttools
python3 scripts/build-fristad-icon-font.py
```
