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

## Consequences

One delivery mechanism to test; updates and rollback are image
rebases. Existing mutable installs have no in-place conversion —
reinstall from bootc media or rebase an existing bootc system.
Snapshot pushes cannot delete files, so removed mutable entry points
are stubbed in place until a real git deletion lands; the stubs refuse
rather than half-work. Gems keeps whatever non-Fristad roles it has,
but Fristad image builds no longer depend on it.
