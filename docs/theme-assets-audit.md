# Theme and desktop asset license audit

For the public v1 asset/trademark audit. The repository code is MIT-licensed
(see `LICENSE`), but the imported image and video assets have no per-file
license or attribution in this checkout.

## Wallpapers, backgrounds, intros, loops

No still wallpapers, looping videos, or intro videos ship in this repository.
Upstream Omarchy ships them in three separate packages —
`omarchy-themes-backgrounds`, `omarchy-themes-intros`, and
`omarchy-themes-loops` — into `/usr/share/omarchy/themes/<name>/backgrounds/`.
Their individual asset licenses are not documented here, so those packages are
not in `install/fristad-base.packages`. All 24 upstream theme palettes are
bundled; the theme engine still works without wallpaper assets:
`fristad-theme-bg-generate` draws a gradient background with the mark in the
theme's `accent` color for any theme that has no backgrounds.

**Settled (2026-12-29):** carry the full Omarchy theme set, no wallpapers or
background/intro/loop asset packages.

## Theme previews

Every bundled theme in `themes/` carries a `preview.png` (2560x1440 PNG) from
the upstream theme directories, including the 24 restored themes. None of these
files contain embedded author, copyright, or license metadata, so they have no
per-asset license record.

**Uncertain / to verify before public release:** `themes/*/preview.png` (24
files). Either regenerate them locally from each theme's `colors.toml` with our
own tooling, or verify their licenses.

## Other bundled raster assets

- `default/plymouth/*.png` — boot splash, lock, entry, progress bar, shutdown
  icon and bullet; imported from upstream with no per-file license note.
- `icons/*/preview.png` — previews for the bundled icon sets; no per-file
  license note.
- `applications/icons/*.png` and `default/games/vibes/checkmate/scenes/*.webp`
  — third-party brand/game artwork imported from upstream; not verified here.

These are outside the theme engine but part of the same public v1 audit and
should be replaced or documented with their licenses before release.
