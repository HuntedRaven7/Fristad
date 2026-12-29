# Fristad

Fristad is an independent Arch Linux desktop distribution: a curated Hyprland and Quickshell desktop on top of mutable Arch Linux with pacman, signed Fristad packages, Snapper snapshots, and system migrations. It is a hardfork of [Omarchy](https://github.com/omacom/omarchy) v4.6.3 (`quattro`), imported as an independent baseline with no shared git history.

Fristad is a personal project made public. It is not affiliated with, endorsed by, or supported by Omacom or the Omarchy project.

## Attribution and license

The imported Omarchy code is MIT-licensed; see `LICENSE` (copyright David Heinemeier Hansson) and `NOTICE` for the fork attribution. Fristad preserves that copyright and license notice, and distributes its own changes under the same MIT terms. "Omarchy" is a trademark of its respective owners; the reference above is nominative attribution of the fork's origin, not a claim of affiliation.

The `docs/` and `agents/skills/` trees are contributor and architecture references, not end-user guides.

## Rebranding state

The mechanical rename (`omarchy-*` → `fristad-*`, `/usr/share/fristad`, `~/.config/fristad`, `FRISTAD_PATH`, upstream service endpoints removed) is tracked in issue #5. The Fristad logo/icon design and inherited asset replacement remain open; see [`docs/branding.md`](docs/branding.md). Replay the rename over upstream cherry-picks with `scripts/rename-omarchy-to-fristad.sh`.
