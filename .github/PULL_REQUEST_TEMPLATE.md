<!-- One coherent change per PR. Lead with what changes and why, in plain terms. -->

## What changes

<!-- What was wrong or missing, and what this does about it. Link the issue (Closes #N or Refs #N). -->

## Verification

<!-- List the exact commands you ran and what you saw, not just "tests pass". State anything you could not check. -->

- [ ] `bin/fristad commands --check` (if commands or metadata changed)
- [ ] `./test/all` or focused `bash test/cli` / `bash test/shell.d/<area>-test.sh`
- [ ] `python3 .github/scripts/grep-gates.py --mode=strict`
- [ ] `python3 scripts/generate-completions.py --check` (if commands or ujust recipes changed)
- [ ] `python3 scripts/migration-test.py` (if migrations or fixtures changed)

## Screenshots

<!--
Show the change when it's visible: the shell, panels, menus, notifications, themes, configs, a newly installed app, or anything else on screen. CI flags PRs that touch the shell, configs, themes, or package lists when this section is empty.

- Before and after screenshots of the changed UI.
- A short recording when motion, timing, transitions, or interaction are part of the change.

Drag images and videos into this box so GitHub hosts them, or link to where they're hosted. Never commit PR-only screenshots or recordings to the repo.

If nothing on screen changes, one line is enough:
No visible change: <why, e.g. "refactors the battery service; the panel renders the same">
-->

## Theme and asset credits

<!-- If you added or changed any wallpaper, preview, icon, or other visual asset: state its origin, license, and source commit, and confirm CREDITS.md is updated and previews were regenerated with `python3 scripts/generate-theme-wallpapers.py --preview-only`. Otherwise: "No visual assets changed." -->

## Migration note

<!-- If config state or user-facing defaults changed: describe the one-time migration (if any), fixture home dir and assertions added under test/migrations/, and what existing users should do on `ujust update`. Otherwise: "No config state changes." -->

## Decision log

<!-- If this PR settles or supersedes a project decision, note the issue and whether docs/fristad-decisions.md or .github/RELEASE.md was updated. Otherwise: "No new decisions." -->
