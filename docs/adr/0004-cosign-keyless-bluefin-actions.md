# ADR-0004: Cosign keyless signing, Bluefin actions pinned by SHA

- Status: accepted
- Date: 2026-12-29

## Context

Published images are the update channel for bootc installs, so provenance matters: users must be able to verify an image came from this repo's CI. Maintaining a long-lived signing key is a liability for a small project. Bluefin's image actions already solve build/push/rechunk/sign/cleanup.

## Decision

Adopt the usable Bluefin actions, pinned by commit SHA with Renovate bumps (automerge when CI is green). Sign images with cosign keyless (OIDC, this repo's workflow identity) and publish SBOM + provenance alongside. Vulnerability scanning gates only after Trivy-on-Arch is empirically tested, with the Arch security tracker as fallback.

## Consequences

No signing key to leak or rotate; verification trusts GitHub OIDC identity for the named workflow. SHA pinning makes action updates explicit and reviewable via Renovate. First publish still needs a deliberate go decision.
