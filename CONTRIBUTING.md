# Contributing to Fristad

Fristad is a personal Arch Linux desktop project made public. Contributions are welcome: bug reports, hardware fixes, packaging fixes, docs, tests, and small features. Start with [Discussions](https://github.com/HuntedRaven7/Fristad/discussions) for questions and ideas, and open an issue before starting a large change so the scope is agreed first.

Security vulnerabilities are never filed as public issues; use [private GitHub security advisories](https://github.com/HuntedRaven7/Fristad/security/advisories/new) as described in [`.github/SECURITY.md`](.github/SECURITY.md).

## Repository shape

- `bin/` holds the `fristad-*` commands and the `bin/fristad` router; command metadata is parsed from `# fristad:summary=` headers.
- `shell/` is the Quickshell desktop, `default/` and `config/` are shipped configs, `migrations/` are one-time per-user repairs, `install/` holds setup and hardware fixups, `themes/` holds palettes, wallpapers, and previews, and `ujust.d/` holds recipe definitions.
- `docs/` and `agents/skills/` are contributor references, not end-user documentation. There is no manual or website for v1.
- Fristad releases monthly CalVer stable versions (`YYYY.MM`) with a continuous Gems `testing` channel and an Arch security-advisory fast lane; see [`.github/RELEASE.md`](.github/RELEASE.md) and [`docs/versioning.md`](docs/versioning.md).

## Development setup

Work directly from a checkout on an x86_64 Arch machine (or in a stock Arch container for CLI and non-compositor tests). Point `FRISTAD_PATH` at your checkout and put its `bin/` first on `PATH`:

```bash
export FRISTAD_PATH="$PWD"
export PATH="$FRISTAD_PATH/bin:$PATH"
```

Never hard-code `/usr/share/fristad` or derive the root from `HOME` in new runtime code; use `$FRISTAD_PATH`. Copy default configs to `~/.config` with `fristad-refresh-config <relative-path>` instead of editing them in place.

Run the checks relevant to your change before opening a PR:

```bash
bin/fristad commands --check                              # command metadata and route lint
bash test/cli                                             # CLI router, metadata, and theme pipeline
bash test/shell.d/<area>-test.sh                          # focused shell test
./test/all                                                # CLI + non-compositor shell suites
python3 .github/scripts/grep-gates.py --mode=strict       # no upstream endpoints, names, or dropped refs
python3 scripts/generate-completions.py --check           # generated shell completions in sync
python3 scripts/migration-test.py                         # migration fixtures and idempotency
```

If you add or change a command, update `scripts/generate-completions.py` if needed and commit the regenerated `completions/fristad.{bash,zsh,fish}`. If you change a palette, run `python3 scripts/generate-theme-wallpapers.py --preview-only` and commit the regenerated previews; `.github/workflows/preview-check.yml` fails on preview drift. Visible shell changes need a visual check in a running session; follow [`agents/skills/visual-verification.md`](agents/skills/visual-verification.md).

## Cherry-picking upstream changes and the rename script

Upstream commits arrive through the weekly drift digest (`.github/workflows/upstream-drift.yml`) and are cherry-picked by hand, never synced wholesale. Fristad's baseline is an independent hardfork of upstream v4.6.3 with no shared git history, and the upstream version numbers are never reused.

1. Stage the upstream commit in a **scratch copy**, never directly in your Fristad checkout.
2. Preview the rebrand on the staging copy: `scripts/rename-omarchy-to-fristad.sh --dry-run <staging-dir>`, then run it without `--dry-run` (use `--rename-only` to skip the endpoint sweep when you only need the path/content rename).
3. Review the endpoint sweep by hand. Retiring upstream service endpoints, upload helpers, signing keys, and geo-lookup fallbacks needs real code changes, not text substitution; keep the Fristad tree free of upstream endpoints and names.
4. Apply the staged result as a small, atomic cherry-pick in Fristad, with provenance (upstream commit SHA and drift issue number) in the commit message or PR description.
5. Run `python3 .github/scripts/grep-gates.py --mode=strict`. Gates are enforced on every PR; an exception needs a single-line `# fristad:allow=<gate-id> <reason>` marker or a reasoned entry in `.github/grep-gates/allowlist.txt`, never a broad exemption.

## Assets and credits

Fristad ships no upstream wallpaper, intro, loop art, or branded preview, and no AI-generated third-party art. Bundled theme wallpapers are either original procedural art generated from `colors.toml` by `scripts/generate-theme-wallpapers.py` (MIT) or a small curated set of explicitly licensed third-party procedural stills pinned to exact upstream commits.

When adding or changing any visual asset:

- State its origin, license, and (for third-party work) exact source commit in the PR description.
- Update `themes/wallpapers/CREDITS.md` and the affected theme's `backgrounds/CREDITS.md` so every third-party file has a recorded credit.
- Regenerate affected `preview.png` files with `python3 scripts/generate-theme-wallpapers.py --preview-only` (or `--theme <name>`) and include them in the same commit.
- Keep MIT attribution in `LICENSE` and `NOTICE` intact.

## Migrations

One-time repair scripts in `migrations/` are strictly ordered, idempotent, and run as the user by `fristad-migrate`. See [`docs/migrations.md`](docs/migrations.md) for the authoring rules and `bin/fristad-dev-add-migration` for timestamped creation.

Every new migration needs a fixture home directory under `test/migrations/fixtures/` plus assertions in `test/migrations/manifest.json`. The harness (`scripts/migration-test.py`) runs the full migration chain against fixture state, asserts the resulting config state, proves idempotency by running twice, and fails when a migration has no fixture. Include the fixture and assertion in the same commit as the migration.

## Decision log

Decisions that shape Fristad are recorded in `docs/fristad-decisions.md` (scope cuts and settled product decisions) and `.github/RELEASE.md` (release and channel decisions). To record a decision:

- Link the authoritative issue and the date it was settled, and state the decision in one or two plain sentences.
- Record why alternatives were rejected when that context is not obvious from the issue.
- If a later decision supersedes an earlier one, strike through the old line with a note pointing at the new decision instead of erasing it, so the history stays honest.
- Leave genuinely open questions in their issues (or the "Open questions" section of the release checklist) until they are settled; do not write a proposal as a settled decision.

## Pull requests

One coherent change per PR, with a plain-language description of what changed and why, the tests you ran with what you saw, and before/after screenshots when anything on screen changes. Fill in the PR template, including the theme/asset credits and migration note when config state changes.

Code of conduct: be respectful, assume good faith, give actionable feedback, and keep discussions on the technical work; harassment, personal attacks, and disclosure of private information are not accepted. A standalone Contributor Covenant code of conduct is pending a maintainer decision. DCO sign-off is not required at present, and PRs are open across the tree while the maintainer reviews changes to the shell bar and themes closely (both open questions in #43).
