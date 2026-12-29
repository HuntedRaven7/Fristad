# Fristad release checklist

One maintainer plus agents: core CI gates every PR, Gems builds and signs packages, a disposable VM proves update and rollback, and only then do exact tested artifacts reach stable. The upstream baseline is `omacom/fristad` v4.6.3 (import commit `891f976`); upstream changes arrive through the weekly drift issue and are cherry-picked by hand, never synced wholesale.

## Repo and CI contract

| Piece | Where | Trigger |
| --- | --- | --- |
| CLI metadata lint, CLI suite, non-compositor shell shards, source-tree grep gates | `.github/workflows/test.yml` | Every PR and push to `main` |
| Local Fristad VM boot smoke (replaces upstream QEMU shards) | `.github/workflows/vm-smoke.yml` | Manual dispatch or `workflow_call` from a release run |
| Weekly upstream drift digest | `.github/workflows/upstream-drift.yml` | Mondays 06:23 UTC, plus manual dispatch |
| Visual-evidence nudge | `.github/workflows/visual-evidence.yml` | PRs touching visible surfaces (advisory, not a gate) |

Core CI runs the CLI and non-compositor shell suites inside a stock Arch Linux container (`ghcr.io/archlinux/archlinux:latest`) via `.github/scripts/arch-ci-run.sh`. It installs only public Arch packages from Arch's own mirror; it never pulls an upstream VM image or uses an upstream endpoint. Compositor and graphical acceptance tests need a real desktop session and belong to the local VM smoke once an x86_64 Fristad image exists (#8).

Set the repository variable `FRISTAD_GREP_ENFORCE=1` as soon as the `fristad-*` rename (#5) lands. Until then, `.github/` is strictly gated on every PR while the full-tree job reports violations without blocking pre-rename branches. Exceptions to the gates are explicit: either a line marker `# fristad:allow=<gate-id> <reason>` or an entry with a reason in `.github/grep-gates/allowlist.txt`. Nominative upstream names (such as `fristad-pkgs` in provenance notes) belong in that allowlist, never as commands or paths in shipped code.

## 1. Freeze

- Pick the next `0.x` version (leading to `1.0`); do not use upstream version numbers.
- Branch from `main`, record the exact commit SHA, upstream baseline `v4.6.3`, and any cherry-picked drift issues in the release issue for provenance.
- Run core CI (`test/cli`, `test/shell --group=noncomp` shards, CLI metadata lint, grep gates in strict mode).
- Confirm no upstream endpoints, `fristad-*` commands or paths, upstream signing keys, or dropped app/plugin/catalog references remain (`python3 .github/scripts/grep-gates.py --mode=strict`).
- Complete the asset/trademark audit and confirm MIT attribution is intact (#5, #13).

## 2. Gems testing channel

Gems is the package factory (#6). It builds and signs `fristad`, `fristad-settings`, `fristad-keyring`, and the Fristad-specific packages; CI there builds automatically into `testing`, and signing uses the existing Gems signing key.

- Build from the frozen commit and upload to the Gems `testing` channel; do not rebuild the same artifact for `stable` later.
- Publish detached signatures and SHA-256/512 checksums alongside the repo database, and verify them on a clean machine with only `fristad-keyring` installed.
- Key custody: the private signing key never lives in this repository, in a PR, or in a workflow log. CI reads it from repository secrets (or signs offline with the key on an owner-controlled machine); record the public fingerprint in the release notes and in `fristad-keyring`. Rotation requires a new keyring package before any repository signature change.

## 3. VM update and rollback proof

On a disposable x86_64 VM with LUKS + btrfs + Snapper, starting from the previous stable release:

- Install from Gems `testing` and verify `ujust update` (#9) pulls signed Fristad packages from Gems plus Arch packages from public mirrors, runs migrations, and creates a Snapper snapshot before changes.
- Reboot and confirm the desktop, bar, bundled themes, Chrome/Gradia/Discord Flatpaks, paru, Plymouth, and NVIDIA support where applicable.
- Force a failed update (for example an intentionally conflicting package) and prove Snapper rollback boots the previous working snapshot.
- Attach the commands and output to the release issue. If no Fristad VM image exists yet, run the equivalent bare-metal or local-image proof and note the gap.
- Once an image is available, run `.github/workflows/vm-smoke.yml` with its URL and checksum to confirm boot, SSH, and CLI metadata in the published image.

## 4. Promote stable and publish notes

- Promote the exact tested artifacts from Gems `testing` to `stable` (copy/sign the repository database, no rebuild); verify the published checksums match the tested files byte for byte.
- Tag the frozen commit and create a GitHub release. Include: version and commit SHA, upstream baseline provenance and cherry-picked drift issue numbers, Gems `stable` repository setup, signing key fingerprint, checksums and verification commands, update/rollback proof summary, known issues, and contributors.
- The Arch side uses public mirrors, so there is nothing to promote there; raw `pacman` warns only and `ujust update` remains the documented update path. No manual refresh or site publication is part of a release (#11).

## 5. After release

- Close the release issue, close any stale `upstream-drift` issue triaged into this release, and confirm the next weekly drift run opens a fresh digest.

## Settled decisions (2026-12-29)

- Versioning: own `0.x` → `1.0` numbering; never reuse upstream Omarchy version numbers.
- Release cadence: when-ready — tag once the release checklist and test gates are green.

## Open blockers (awaiting a decision)

- Acceptance/graphical tests: kept for VM-only release checks (core CI stays non-compositor tests).
- CI runner capacity: how many concurrent Arch container shards and VM boot smoke jobs the repository can afford.

## Deferred to other issues

- Gems package build/signing workflows and stable promotion automation live in the Gems repository (#6); this checklist defines the contract and key custody rules.
- Renovate/pinned-component drift checks for Gems and pinned tool versions are tracked with the Gems factory (#6).
- ISO and installer image builds arrive with the deferred Gunner fork (#8).
