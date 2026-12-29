# Fristad recipes — a curated user-facing catalogue over fristad-* internals.
# Run `ujust --list` to see the documented command surface.

import 'ujust.d/*.just'

# Backwards-compatible names for the pre-verb-first theme recipes
alias theme := pick-theme
alias theme-set := set-theme
alias theme-list := list-themes
alias theme-install := install-theme
alias theme-update := update-themes

# List available Fristad recipes
default:
  @just --list --unsorted

# Backwards-compatible aliases for snapshot recipes
alias snapshot-create := create-snapshot
alias snapshots := list-snapshots
alias snapshot-restore := restore-snapshot
