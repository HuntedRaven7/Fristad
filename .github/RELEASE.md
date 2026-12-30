# Fristad release checklist

One maintainer plus agents: core CI gates every PR, Gems builds and signs packages, a disposable VM proves update and rollback, and only then do exact tested artifacts reach stable. The upstream baseline is `omacom/omarchy` v4.6.3 (import commit `891f976`); upstream changes arrive through the weekly drift issue and are cherry-picked by hand, never synced wholesale.

## Repo and CI contract

| Piece | Where | Trigger |
| --- | --- | --- |
| CLI metadata lint, CLI suite, non-compositor shell shards, source-tree grep gates | `.github/workflows/test.yml` | Every PR and push to `main` |
| Local Fristad VM boot smoke (replaces upstream QEMU shards) | `.github/workflows/vm-smoke.yml` | Manual dispatch or `workflow_call` from a release run |
| Weekly upstream drift digest | `.github/workflows/upstream-drift.yml` | Mondays 06:23 UTC, plus manual dispatch |
| Theme preview drift check and completion sync | `.github/workflows/preview-check.yml` | Every PR and push to `main` |
| Migration fixture harness | `.github/workflows/migration-tests.yml` | Every PR and push to `main` |
| Release checklist: changelog draft and one release issue per CalVer version, gates read from runs on the release commit | `.github/workflows/release-checklist.yml` (`.github/scripts/release.py`) | Manual dispatch with `version` (and optional `sha`, `since`, `advisory`) |
| Gems mirror health: both channels answer, are fresh (stable 45 days, testing 14 days) and verify; stale or broken opens one alert issue | `.github/workflows/mirror-health.yml` | Daily 05:41 UTC, plus manual dispatch |
| Acceptance VM: install, update, rollback, desktop screenshot (published to the `readme-screenshot` branch); a failed nightly opens one issue, the next green run closes it | `.github/workflows/acceptance-vm.yml` | Nightly 04:17 UTC, manual dispatch, or `workflow_call` before stable |
| Visual-evidence nudge | `.github/workflows/visual-evidence.yml` | PRs touching visible surfaces (advisory, not a gate) |

Core CI runs the CLI and non-compositor shell suites inside a stock Arch Linux container (`ghcr.io/archlinux/archlinux:latest`) via `.github/scripts/arch-ci-run.sh`. It installs only public Arch packages from Arch's own mirror; it never pulls an upstream VM image or uses an upstream endpoint. Compositor and graphical acceptance tests need a real desktop session and belong to the local VM smoke once an x86_64 Fristad image exists (#8).

The repository variable `FRISTAD_GREP_ENFORCE=1` is enabled, so the full-tree source gates run in strict mode on every PR (`.github/` is always strictly gated). Exceptions to the gates are explicit: either a line marker `# fristad:allow=<gate-id> <reason>` or an entry with a reason in `.github/grep-gates/allowlist.txt`. Nominative upstream names (such as `omarchy-pkgs` in provenance notes) belong in that allowlist, never as commands or paths in shipped code.

## 1. Monthly cadence and freeze

Stable releases use **CalVer `YYYY.MM`** (for example `2027.01`), one per calendar month. Fristad does not reuse upstream version numbers and does not hold back a release waiting for a `1.0` milestone. The `testing` channel is **continuous**: every green PR builds and signs into Gems `testing`, so testing has no version freeze and no tag. Default cadence proposal (open question in #42): freeze on the 20th of the month, promote on the first Monday of the following month, so there is a week to finish the VM proof.

- Open the monthly release issue from the `main` head during the freeze window, and record the exact commit SHA, upstream baseline `v4.6.3`, and any cherry-picked drift issues for provenance.
- Stamp the CalVer version in the image and package metadata (`fristad-version`, the Gems `fristad` release, and the image/ISO manifest when one exists in #8) so `fristad-debug` (#29) can report it. Version stamping must be a single source of truth per release commit; do not stamp a different version in `testing`.
- Run core CI (`test/cli`, `test/shell --group=noncomp` shards, CLI metadata lint, grep gates in strict mode), the theme preview check, and the migration fixture harness.
- Confirm no upstream endpoints, `fristad-*` commands or paths, upstream signing keys, or dropped app/plugin/catalog references remain (`python3 .github/scripts/grep-gates.py --mode=strict`).
- Complete the asset/trademark audit and confirm MIT attribution is intact (#5, #13).
- Generate the changelog from merged PRs and commits between the previous stable tag and the frozen commit, grouped by Added / Changed / Fixed / Security, with the contributor list and any migration or manual-action notes. Attach it to the release issue for review before tagging.

### Promotion criteria: testing → stable

Only artifacts that have passed all of the following may be promoted unchanged to `stable`:

1. Core CI green on the frozen commit, including grep gates, preview drift check, and migration fixture harness.
2. Acceptance/graphical suite (`test/acceptance.d/`, #36) green in the disposable VM against the exact artifacts built for `testing`, on both clean install and update-from-previous-stable paths.
3. VM update and rollback proof in section 3, with commands and output attached to the release issue.
4. No unresolved known regression introduced by the frozen commit; any deferred failure is written in the release notes with its issue link.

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

### Automation

`release-checklist.yml` does the bookkeeping for sections 1 to 4; people still do the judgement calls and the Gems promotion.

- Dispatch it with the CalVer version on the frozen commit. `python3 .github/scripts/release.py validate` rejects anything that is not `YYYY.MM` or `YYYY.MM.N`, and the shape picks the lane.
- The changelog has two parts. **Highlights** are for users: `Release-note: <sentence>` trailers in commit messages are used verbatim; without any, `feat`/`add` commits stand in, and Security items are always listed. **All changes** is the full non-merge commit list grouped Security / Added / Changed / Fixed, followed by new migrations, upstream cherry-picks (commits naming an upstream SHA or `drift #N`) and contributors.
- The release issue (one per version, found by a hidden marker) lists each required workflow with its result on that exact commit. A newer green run clears an older red one. Manual rows keep their ticks when the workflow re-runs. The verdict says "ready" only when every required automated gate is green.
- Monthly lane gates: `test.yml`, `lint.yml`, `preview-check.yml`, `migration-tests.yml`, `vm-smoke.yml`, `acceptance-vm.yml`.

## 4. Promote stable and publish notes

- Promote the exact tested artifacts from Gems `testing` to `stable` (copy/sign the repository database, no rebuild); verify the published checksums match the tested files byte for byte.
- Tag the frozen commit and create a GitHub release. Include: version and commit SHA, upstream baseline provenance and cherry-picked drift issue numbers, Gems `stable` repository setup, signing key fingerprint, checksums and verification commands, update/rollback proof summary, known issues, and contributors.
- The Arch side uses public mirrors, so there is nothing to promote there; raw `pacman` warns only and `ujust update` remains the documented update path. No manual refresh or site publication is part of a release (#11).

## 4a. Security fast lane

Arch security advisories bypass the monthly freeze. Arch ships rolling security fixes into `[core]`/`[extra]` quickly, and Fristad's own packages or pinned configs can need a matching fix before the next monthly `YYYY.MM` tag.

- **Monitoring**: watch Arch security advisories (ASA) for packages in the default install list and for Fristad packages built in Gems (#6), plus private vulnerability reports under [`.github/SECURITY.md`](SECURITY.md). The weekly drift digest is not the security channel — advisories are triaged as they arrive.
- **Threshold proposal (open question in #42)**: any Arch security advisory affecting a shipped package triggers an expedited assessment; critical advisories (remote code execution, privilege escalation, or active exploitation) and confirmed Fristad vulnerabilities trigger an immediate fast-lane release. Lower-severity advisories ride the next monthly release unless they need a Fristad-side config or package change to take effect.
- **Automation**: dispatch `release-checklist.yml` with a `YYYY.MM.N` version and the `advisory` input. The security lane requires only core CI (`test.yml`) and the VM boot smoke (`vm-smoke.yml`); the monthly checklist, freeze and acceptance run are skipped, and the changelog opens with a security banner and the advisory reference.
- **Process**: build the fix once into Gems `testing`, run core CI, the relevant acceptance checks, and a minimal VM update + rollback proof, then promote those exact tested artifacts to `stable` and tag an out-of-band `YYYY.MM.N` CalVer patch release (for example `2027.01.1`) from the fast-lane commit. Do not wait for the monthly freeze window or bundle unrelated changes into the fast lane.
- **User notification**: the update path (#9) surfaces the security release through `ujust update` and the `fristad-update-available` check; the release notes mark it `Security` with the ASA/CVE reference, affected packages, and the fixed version. Publish a GitHub Security Advisory for confirmed Fristad vulnerabilities with credit to the reporter where consented.
- **Rollback**: keep the pre-update Snapper snapshot from the fast-lane update; if the fix regresses, roll back the snapshot and ship the corrected package through the same fast lane.

## 5. After release

- Close the release issue, close any stale `upstream-drift` issue triaged into this release, and confirm the next weekly drift run opens a fresh digest.

## Settled decisions (2026-12-29)

- ~~Versioning: own `0.x` → `1.0` numbering; never reuse upstream Omarchy version numbers.~~ Superseded later on 2026-12-29 by issue #42; kept here to record the original decision honestly.
- ~~Release cadence: when-ready — tag once the release checklist and test gates are green.~~ Superseded by the monthly CalVer cadence below.
- **Versioning and cadence (#42)**: monthly CalVer stable releases (`YYYY.MM`, e.g. `2027.01`); `testing` is continuous; never reuse upstream version numbers. Security fast lane: Arch security advisories fast-tracked to `stable` outside the monthly cadence as `YYYY.MM.N` patch releases.

## Open blockers (awaiting a decision)

- Day-of-month freeze/promotion window and the fast-lane advisory threshold proposed in sections 1 and 4a (open questions in #42).
- DCO/sign-off and maintainer-only areas for PRs (open questions in #43; see `CONTRIBUTING.md`).

- Acceptance/graphical tests: kept for VM-only release checks (core CI stays non-compositor tests).
- CI runner capacity: how many concurrent Arch container shards and VM boot smoke jobs the repository can afford.

## Deferred to other issues

- Gems package build/signing workflows and stable promotion automation live in the Gems repository (#6); this checklist defines the contract and key custody rules.
- Renovate/pinned-component drift checks for Gems and pinned tool versions are tracked with the Gems factory (#6).
- ISO and installer image builds arrive with the deferred Gunner fork (#8).
