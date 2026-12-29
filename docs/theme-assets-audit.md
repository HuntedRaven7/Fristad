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

## Other bundled raster assets (still to audit before public v1)

- `default/plymouth/*.png` — boot splash, lock, entry, progress bar, shutdown
  icon and bullet; imported from upstream with no per-file license note.
- `icons/*/preview.png` — previews for the bundled icon sets; no per-file
  license note.
- `applications/icons/*.png` — third-party brand artwork imported from
  upstream; not verified here.

These are outside the theme wallpaper composite but remain part of the public
v1 asset audit and should be replaced or documented with their licenses.
