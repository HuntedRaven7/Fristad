# Scoreboards and receipts

Two small, offline, stdlib-only tools answer "how far behind are we" (#86) and "what did that update do, and can I put my config back" (#87). Both read and write plain JSON, print human text by default, and take `--format json` (or `--json`) for machines. Neither touches the network, and neither is wired into CI or `ujust update` yet; the integration points are listed at the end so that wiring is a deliberate follow-up, not a hidden side effect of this slice.

## Scoreboard: parity and freshness (#86)

`scripts/scoreboard.py` compares a candidate manifest against a reference manifest. A manifest is JSON — `{"name": ..., "generated_at": ..., "packages": {"hyprland": "0.52.0"}}`, a list of `{"name", "version", "released_at"}` objects, or a bare name-to-version map — or plain text lines of `name version` / `name=version`. Duplicate entry names and versionless entries are bad input (exit 2), never last-one-wins.

Parity is `matched at the reference version / reference entries`, as a percentage. Coverage (present at any version) is reported alongside it, and missing, version-mismatched, and extra entries are each named with their versions, so a score below 100% explains itself instead of just failing. An empty reference is 100% only against an empty candidate.

Freshness is days behind: the gap between the two manifests' `generated_at` timestamps, and, where both sides carry per-entry dates (`released_at`, `updated_at`, or `date`), the per-entry lag. The headline `days_behind` is the worst of that evidence, because a freshly generated manifest can still pin old packages; `candidate_age_days` (against `--now`, defaulting to the current time) says how old the candidate itself is. A candidate newer than the reference is 0 days behind, never negative, and with no comparable timestamps freshness is `null` (unknown), not 0.

```bash
python3 scripts/scoreboard.py parity reference.json candidate.json
python3 scripts/scoreboard.py freshness reference.json candidate.json --json
python3 scripts/scoreboard.py reference.json candidate.json --min-parity 95 --max-days-behind 7
```

Exit codes are 0 within thresholds, 1 when `--min-parity` or `--max-days-behind` is breached (unknown freshness breaches a `--max-days-behind` gate), and 2 for bad input. That makes the same command usable as a CI gate and as a report: run it without thresholds to publish the board, with thresholds to enforce it.

## Update receipts (#87)

`scripts/receipt.py create` writes one JSON receipt per update run: schema version, a content-derived `id`, creation time, variant, channel, result (`success`, `failure`, `rolled-back`, or `partial`), image digests before and after (`sha256:<64 hex>`, validated), the snapshot taken, start/finish timing with duration, an optional note, and — when `--packages-before` and `--packages-after` manifests are given — the added, removed, and changed packages between them. The write is atomic and refuses to overwrite an existing receipt unless `--force` is passed, so a receipt on disk is the receipt that run produced.

```bash
python3 scripts/receipt.py create --output ~/.local/state/fristad/receipts/latest.json --variant fristad --channel stable --digest-before sha256:... --digest-after sha256:... --snapshot 42
python3 scripts/receipt.py show ~/.local/state/fristad/receipts/latest.json
python3 scripts/receipt.py validate ~/.local/state/fristad/receipts/latest.json
```

## Config drift scan and revert (#87)

Shipped defaults live in `config/` and are copied to `~/.config`; drift is what the user changed since. `drift-scan` compares the two trees by content hash and classifies every file as unchanged, modified, missing (shipped but absent), or extra (user-only). Drift is expected — local customizations are the point of a mutable system — so the scan reports and exits 1 when drift exists, without treating it as damage. This is the detailed companion to the `config-drift` count in `fristad doctor` (see `docs/doctor.md`).

`drift-revert` restores modified and missing files from the defaults. It is a **dry run by default**: it prints exactly what would be restored and writes nothing until `--apply` is passed. An applied revert backs up every replaced file first (to `--backup-dir`, or a timestamped `.fristad-config-backup-*` directory beside the config root), never deletes extra user files, and can be narrowed to named files with repeated `--path` flags. Selected paths must be plain relative paths, and a symlink at the destination or in a parent directory under the config root is refused rather than followed, so a whole-tree revert cannot write outside the config tree; that is deliberately stricter than `fristad-refresh-config`, which follows symlinks to keep symlink-managed dotfiles working for one known file.

```bash
ujust scan-config-drift
ujust revert-config-drift            # dry run: prints the plan, writes nothing
ujust revert-config-drift --apply    # restores, with backups
python3 scripts/receipt.py drift-revert --defaults config --config ~/.config --path hypr/hyprland.lua --apply
```

Exit codes are 0 for success or no drift, 1 for drift found (`drift-scan` only), and 2 for bad input or a refused operation.

## ujust surface

`ujust.d/receipts.just` exposes verb-first recipes over the two scripts, following the `bootc.just` precedent of calling a script under `scripts/` directly: `show-parity-scoreboard`, `show-freshness-scoreboard`, `create-update-receipt`, `show-update-receipt`, `scan-config-drift`, and `revert-config-drift`. The drift recipes default to the shipped `config/` tree and `~/.config`, both overridable; the revert recipe forwards arguments, so the dry-run default holds unless the user passes `--apply`.

## Not yet wired

This slice ships the tools, tests, and recipes only. Still to do, as separate reviewed changes: publishing a parity/freshness scoreboard from CI (which reference and candidate manifests, and where the board lives), having `ujust update` write a receipt on every run (and where receipts accumulate), and deciding whether scoreboard thresholds gate promotion or only warn, in line with the freshness posture in ADR-0007. Until then, both tools are run explicitly with the manifests and paths above.
