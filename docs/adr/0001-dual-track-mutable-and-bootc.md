# ADR-0001: Dual track: mutable Arch v1 + bootc images from the same sources

- Status: superseded by ADR-0008 (bootc-only, 2026-12-31)
- Date: 2026-12-29

## Context

Fristad is a hard fork of Omarchy on mutable Arch + pacman. bootc gives atomic, image-based updates and rollback, but betting v1 solely on an unproven Arch bootc stack would delay a usable release and strand existing installs.

## Decision

Ship both tracks from day one, built from the same sources in this monorepo: the mutable Arch install (v1) and CI-built bootc images (`ghcr.io/huntedraven7/fristad`, `:stable`/`:testing`, plus variants). The setup TUI offers a bootc install mode, and existing systems can rebase onto an image; neither is forced.

## Consequences

One source of truth for packages and configs, two delivery mechanisms to test. Anything that only works on one track must say so in docs. The mutable track is not a legacy afterthought and the bootc track is not a fork.
