# ADR-0002: composefs from the start, bootcrew method

- Status: accepted
- Date: 2026-12-29

## Context

bootc on Arch is not a distribution-supported path. The bootcrew project demonstrates a working method (pacman sysimage relocation, dracut bootc module, composefs prepare-root, rootfs symlinks). Retrofitting composefs after shipping plain overlay deployments would change the on-disk format under users.

## Decision

Adopt composefs from the first bootc image, following the bootcrew method, as a clean reimplementation. No sealed/Secure Boot flavor initially.

## Consequences

Atomic, verifiable deployments from the start; early images carry the risk of a young stack, so boot/upgrade/rollback/rebase e2e tests gate promotion (ADR-0005). Secure Boot sealing is deferred, not promised.
