# Theme and desktop asset license audit

For the public v1 asset/trademark audit. Fristad's code is MIT-licensed (see
`LICENSE`), and shipped visual assets are tracked in
`themes/wallpapers/CREDITS.md` and each theme's `backgrounds/CREDITS.md`.

## Wallpapers, backgrounds, intros, loops

**Settled (2026-12-29): zero upstream Omarchy art, no videos.** None of
`omarchy-themes-backgrounds`, `omarchy-themes-intros` or `omarchy-themes-loops`
is vendored, and no intro/loop videos ship. All 24 upstream theme palettes
remain, each with three original procedural stills generated solely from its
`colors.toml` by `scripts/generate-theme-wallpapers.py` (MIT, Fristad).

A small curated set of clean-license procedural stills supplements three
themes, pinned to exact commits with license texts under
`themes/wallpapers/LICENSES/`:

| Theme | Source | License | Files |
|---|---|---|---|
| rose-pine | `rose-pine/wallpapers` `generative/` | CC0 1.0 | `shape.png`, `maze.png` |
| tokyo-night | `tokyo-night/wallpapers` `night/abstract/`, `storm/minimal/` | MIT | `lockscreen_00_2560x1440.png`, `stripes_00_2560x1440.png` |
| catppuccin | `zhichaoh/catppuccin-wallpapers` `gradients/` | MIT | `blue_bkg5.png`, `magenta_blue.png` |

Anime, manga, Minecraft, OS-logo and photography folders were excluded.
Unlicensed collections (e.g. `bjarneo/pristine`) and MIT-over-scraped-art
collections were rejected.

## Theme previews

All 24 `themes/*/preview.png` files are regenerated from Fristad's palette and
name by `scripts/generate-theme-wallpapers.py`, replacing upstream's Omarchy
screenshots (which showed `omarchy-theme-set` output, omarchy paths and the
upstream username). Regenerate them after any palette change.

## Brand, Plymouth and icon-font assets (resolved)

- `assets/fristad-logo.png`, `assets/fristad-mark.png`, `assets/fristad-mark-white.png`,
  `assets/fristad-mark.svg` and `assets/icons/fristad-*.png`: Ewdard's original
  pixel-art Fristad mark (purple `#8C42FB`, blue `#2F9FFB`), bundled under MIT.
- `default/plymouth/*.png`: all boot, lock, entry, progress and shutdown images
  regenerated from the Fristad mark; no upstream splash art remains.
- `default/fonts/fristad/fristad.ttf`: family renamed to `Fristad`, `U+E900`
  replaced by Fristad's pixel-art mark, and the upstream brand glyph range
  (`U+E901`–`U+E923`) retained so restored AI/agent launcher icons render.
  Per-glyph provenance is documented in `default/fonts/fristad/README.md`;
  those brand marks belong to their respective owners.

## Remaining third-party artwork

- `icons/*/preview.png` — icon-set preview images; no per-file license note.
- `applications/icons/*.png` — nominative brand icons for third-party apps the
  user may install (not Fristad brand assets), imported from upstream.

These are outside Fristad's own branding; verify or replace them before a
public v1 release if redistribution of those previews/icons is desired.
