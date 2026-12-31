# ADR-0008: Bootc-only; Arch packages move into Fristad as one packages layer

- Status: accepted (Edward, 2026-12-31)
- Supersedes: ADR-0001 (dual track)

## Context

ADR-0001 shipped a mutable Arch install plus bootc images from the
same sources, with Fristad-built Arch packages served from the Gems
pacman repository. Two delivery mechanisms meant two install paths,
two update stories and a hosted signed repo as a hard dependency of
every image build.

## Decision

Fristad is bootc-only. The mutable Arch install track is removed
entirely: no archinstall-base + pacman install, no `[gems]`/`[fristad]`
repository in the shipped `pacman.conf`, and the setup TUI is a bootc
installer/switcher only (it refuses on a non-bootc system instead of
falling back to a mutable install).

The Arch package recipes move from Gems `arch/` into this repo under
`packages/`. CI builds them once into a single scratch OCI layer,
`ghcr.io/huntedraven7/fristad-packages:<channel>` (Bluefin pattern),
whose `/repo` is a pacman repository. Image builds consume that
layer channel-matched via `COPY --from=packages` and register it as a
local file repo for the build only; the layer never ships and no
signing-key bootstrap is needed.

## Amendment (2026-12-31): one builder -> packages -> base -> finals DAG

The packages layer is no longer built by a standalone workflow. Following the projectbluefin Utah packages-consumption pattern, CI is a single DAG in the staged `.github/workflows-pending/bootc-build.yml`: `matrix` (from `images/variants.json`) -> `builder` (`builder/Containerfile`, the pinned Arch build environment, pushed as `ghcr.io/huntedraven7/fristad-builder`) -> `packages` (built in that builder via `BUILDER_IMAGE`, consumer-gated on the pacman db, `manifest.json`, and `bootc`/`bootupd`/`uupd`/`voxtype` being present in `/repo`) -> `base` (matrix: `fristad-base`/`linux` and `fristad-base-gaming`/`linux-cachyos` from `images/Containerfile --target base`) -> the final variant images (`fristad`, `fristad-nvidia`, the gaming pair, and the server pair), each consuming `PACKAGES_IMAGE_REF` and its kind's `BASE_IMAGE_REF`. Downstream jobs consume upstream images by digest from job outputs (per-kind digest artifacts for the base matrix), never by mutable tag; the standalone `packages-layer.yml` is a superseded stub.

Publishing remains off by default: pushes require `FRISTAD_BOOTC_PUBLISH=1` on `main` and write only `:testing` plus a dated tag, with `:stable` still promotion-only. PRs build the whole DAG and publish nothing; since separate runners cannot share unpublished local images, downstream jobs rebuild unpublished upstream stages locally in-job at the same commit instead of consuming a stale tag. Every build step is blocking — green means built.

## Consequences

One delivery mechanism to test; updates and rollback are image
rebases. Existing mutable installs have no in-place conversion —
reinstall from bootc media or rebase an existing bootc system.
Snapshot pushes cannot delete files, so removed mutable entry points
are stubbed in place until a real git deletion lands; the stubs refuse
rather than half-work. Gems keeps whatever non-Fristad roles it has,
but Fristad image builds no longer depend on it.
