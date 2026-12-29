# Fristad brand assets — placeholder / plan

Issue #5 tracks the rename and the v1-blocking asset/trademark audit. The
mechanical rename is complete; the visual identity itself is **not designed
yet** and needs the user's decision before final assets can be created.

## Open decision

- **Logo and icon**: no Fristad mark exists. A placeholder plan only: choose a
  mark, an icon-font glyph for private-use codepoint `U+E900` (currently drawn
  by the inherited `default/fonts/fristad/fristad.ttf`, whose binary glyph and
  family name still come from upstream), and a small monochrome icon for
  desktop entries and boot art.

## Asset inventory to replace (v1-blocking)

| Asset | Current placeholder | Needed |
|---|---|---|
| Logo / icon | none | Fristad mark, SVG + PNG at launcher sizes |
| Icon font | inherited `default/fonts/fristad/fristad.ttf` | redesign or replace glyph-by-glyph; upstream "Fristad" glyph and unlicensed third-party brand marks must go |
| Plymouth splash / greeter | inherited themes | Fristad-branded splash and lock/greeter art |
| Wallpapers / backgrounds | inherited `themes/*/backgrounds/` | Fristad-owned or freely licensed wallpapers; retro themes cut under #13 |
| Web-app icons | inherited `icons/*/` and `applications/icons/` | audit third-party brand marks and drop trademarked launchers (#4) |
| os-release / boot | already renamed to `Fristad`, `ID=fristad`, UKI `fristad`, NVRAM entry "Fristad Boot" | match final logo/art |

Until the Fristad icon font is installed with family `fristad`,
`bin/fristad-theme-bg-generate` resolves a font via `fc-match` so generated
fallback backgrounds still render on a dev checkout.
