# Bootc testing and evidence

Fristad's bootc images are only as trustworthy as the evidence behind each published digest, so this slice defines what evidence means before CI starts producing it: green criteria per variant, a desktop contract, budgets with regression detection, ratchets that only shrink, and the test layers that guard the tooling itself.
The patterns are adapted from tunaOS (green criteria, desktop contract, seven-stage installer e2e, soak ring, ratchets), scaled down to Fristad's four variants, with the decisions recorded in the bootc goals and tunaOS decision logs: full e2e, unit tests warn+issue, property tests everywhere feasible, fuzz plus golden, budgets tracked with regression alerts, green criteria plus a 7-day soak plus a manual override for stable, and ratchets blocking on increase.

## The variant matrix

The matrix is the Dakota-style 2x2: `fristad`, `fristad-nvidia`, `fristad-gaming`, and `fristad-nvidia-gaming`, each published to the `stable` and `testing` channels.
Gaming variants use the CachyOS kernel and the gaming stack (GameMode kept); the others use stock Arch `linux`.
`images/variants.json` is the single source the monorepo slice owns, and `test/bootc/validate-variants.py` validates it: exactly four cells, names matching their NVIDIA/gaming cell, kernel matching the gaming axis, channels exactly stable and testing, and bare image repositories with no tag or digest baked in.
Until that file lands the validator skips gracefully, because this slice must not block on a sibling slice; CI for any change touching `images/` must pass `--require`, so a missing matrix can never look like a passing one.
That skip is a scaffolding convenience only, and it is the one place skipping is tolerated: everywhere in the evidence machinery, skipped is not green.

## Green criteria: green means it works, not that it built

`images/green-criteria.json` defines green per variant, and `test/bootc/check-green.py` evaluates evidence against it.
Every criterion must pass on the exact digest being published or promoted, with evidence bound to that digest and inside its freshness SLA; a result for a different digest, a stale result, a missing result, a failed result, and a skipped result are all not green, and the checker names which one happened so a red board explains itself.
The criteria are build-and-lint (including no silently omitted packages), boot, desktop contract, install, upgrade, rollback, rebase, vulnerability scan, and budgets.
Freshness SLAs differ by how fast the evidence rots: the vulnerability scan goes stale in 48 hours because the database moves, boot and desktop evidence lasts a week, and the expensive lifecycle stages (install, upgrade, rollback, rebase) get ten days so a digest can complete its soak without its install evidence expiring underneath it.
Evidence is one JSON file per variant and channel, produced by CI, with one result per criterion carrying status, digest, finish time, and run URL; duplicate results cannot override an earlier failure, because appending a pass after a fail is exactly how evidence boards learn to lie.

Promotion follows the soak ring: `testing` publishes a digest the day it goes green, and `stable` promotes that same digest — never a rebuild — after it has soaked in testing for 7 days with its criteria still fresh.
A manual override workflow can waive the soak for something like a security fix, and the override must record who approved it, why, and the workflow run; it can never waive a criterion, digest binding, freshness, or skipped-is-not-green.
If a criterion cannot run — the scanner is down, the VM host is unavailable — the honest state is not green, and the fix is to run it, not to override it.

## The seven-stage e2e, adapted to the setup TUI

Fristad has no ISO or graphical installer, so the tunaOS seven-stage installer test maps onto the setup TUI and the bootc lifecycle: (1) live/setup boot, (2) TUI pages walked end to end, (3) install to disk in bootc mode with LUKS, (4) recovery-key and TPM2 unlock (LUKS recommended, TPM2/recovery key optional), (5) first-boot setup, (6) desktop contract plus `bootc status` on the installed system, and (7) upgrade to the next digest, rollback to the previous deployment, and rebase between variants with `bootc switch`.
Stages 6 and 7 are what feed the boot, desktop-contract, upgrade, rollback, and rebase criteria; stages 1–5 feed install.
Each stage captures a screenshot and its serial log, and a person or agent actually reads the screenshots — an e2e that only asserts exit codes will happily pass a desktop nobody can use.
This slice ships the contract checker and the evidence evaluation; the VM harness that drives the stages is CI work in the build/publish slice, and until it lands these criteria honestly report missing evidence rather than pretending.

## Boot tests with bcvk and the desktop contract

The per-variant boot gate boots the exact published digest in a VM with bcvk and asserts markers on the serial console, which is stronger than "the container starts" and cheaper than the full seven stages, so it can run for every variant on every build.
`test/bootc/desktop-contract.sh` is the assertion: a session that starts is not a desktop, so the contract checks the compositor session, the Quickshell shell/bar, xdg-desktop-portal with the Hyprland backend, the secret service/keyring, the file manager, and gvfs — the pieces whose absence users experience as "the desktop is broken" while every unit reports success.
It runs in three modes: `--build-root DIR` against an image rootfs at build time, plain runtime mode inside a live session (additionally probing the portal and secret-service D-Bus names when a session bus is reachable), and `--serial-log FILE` host-side, asserting the guest emitted `FRISTAD_DESKTOP_CONTRACT_OK` as its last verdict marker.
Every check prints its own marker line and failures are named in the verdict, so a serial log alone is enough to diagnose which part of the contract broke.

## Budgets: size, boot time, update delta

`test/bootc/budgets.py` compares a variant digest's measurements against the previous published digest: image size, boot time (parsed from `systemd-analyze time`), and update delta (bytes in layers the previous digest does not already have, which is what chunkah rechunking exists to keep small).
A metric regresses when growth exceeds both a relative allowance and an absolute floor — size max(2%, 50 MiB), boot max(10%, 2 s), delta max(5%, 25 MiB) as starting thresholds to tune with real data — so small images are not failed by noise and large ones cannot grow by a "small percentage" that is really hundreds of megabytes.
An unmeasured metric is an error, not a pass.
A regression fails the budgets criterion, and per the warn+issue posture below CI files or updates one deduped regression issue with the report, so growth is a decision someone makes rather than drift nobody notices.

## Warn+issue, and the ratchet exception

Unit tests and lint in Fristad are warn+issue: a failure does not block the merge, it files or updates one deduped issue so the debt is visible and owned.
`python3 -m unittest discover -s test/bootc -p 'test_*.py'` is the bootc unit suite and follows that posture in CI.
The one blocking exception is the ratchet: `images/ratchets.json` budgets skipped tests, to-do/fix-me markers, discarded errors, ShellCheck warnings, and lint warnings for this slice, and `test/bootc/check-ratchets.py` blocks when a count exceeds its budget or when a budget itself is raised against the baseline version — budgets only shrink.
When a count drops below its budget, the checker warns (or fails with `--require-tighten`) until the budget is lowered in the same change, so improvements are banked instead of becoming headroom for the next regression.
A metric with no supplied count is reported as uncounted, never as zero: an absent counter must not look like a clean one, the same honesty rule as skipped-is-not-green.

## Property, fuzz, and golden tests

The evidence tooling parses CI-produced files and decides promotion, so it gets the full test treatment rather than example tests alone.
Property tests (`test/bootc/test_property.py`) assert invariants over generated inputs: package lists parse clean exactly when they have no duplicates and preserve order, the variant matrix is valid exactly when all four 2x2 cells are present once and correctly named, the generated CI matrix is order-independent and covers every variant/channel cell once, and budget comparison is monotone in growth.
They use hypothesis when it is installed and fall back to seeded stdlib random generation otherwise, so the suite runs anywhere with no installs and every run is deterministic.
Fuzz tests (`test/bootc/test_fuzz.py`) feed mutated and random JSON and text to every parser and assert the contract that bad input raises `ValueError` — which the CLIs turn into a clean exit 2 — never an unexpected crash, and that fuzzed evidence never evaluates green.
The golden test (`test/bootc/test_golden.py`) pins the generated CI matrix in `test/bootc/golden/ci-matrix.json`, so a generator change shows up as a reviewed diff to the golden file instead of a surprise in CI; updating it is a deliberate regeneration explained in the PR body.

## Commands

- `python3 test/bootc/validate-variants.py [--require] [--emit-matrix]` — validate `images/variants.json` or print the generated CI matrix.
- `python3 test/bootc/check-green.py EVIDENCE.json [--channel stable|testing] [--json]` — exit 0 only when the evidence is green for its digest.
- `python3 test/bootc/check-ratchets.py --scan [--baseline OLD-ratchets.json] [--counts COUNTS.json] [--shellcheck-json FILE]` — exit 1 when a count or budget grows.
- `python3 test/bootc/budgets.py --current CUR.json --baseline BASE.json` — exit 1 on a budget regression; `--parse-boot`, `--inspect`, and `--delta` produce the individual measurements.
- `bash test/bootc/desktop-contract.sh [--build-root DIR | --serial-log FILE]` — the desktop contract, runtime by default.
- `python3 -m unittest discover -s test/bootc -p 'test_*.py'` — the whole unit/property/fuzz/golden suite, stdlib only.

## What is not wired yet

This slice is the evidence definitions and checkers, not the machinery that produces evidence: the bcvk boot gate, the seven-stage VM harness, the scanner run, budget measurement in CI, the warn+issue filing, the soak/promotion workflow with its manual override, and the status board that renders per-variant, per-criterion evidence all belong to the CI and operations slices.
Until those land, every criterion honestly evaluates as missing evidence for every variant — which is the correct, if unflattering, starting state, and exactly what the green criteria exist to make visible.
Hardware coverage beyond VMs (the hardware matrix) is likewise an operations concern; VM-green is necessary, not sufficient, for claiming a variant works on real NVIDIA or gaming hardware.
