# ADR-0007: Freshness: never fall behind upstream

- Status: accepted
- Date: 2026-12-29

## Context

Fristad tracks fast-moving upstreams (Omarchy, Hyprland, Quickshell, Arch, CachyOS). Falling behind compounds: cherry-picks get harder, security fixes wait, and the fork drifts into its own unmaintainable distro.

## Decision

Track drift continuously and rank cherry-picks; Renovate bumps Actions, container bases, and Go modules (plugins and similar stay built-in or latest, not pinned); Gems auto-rebuilds on Arch updates with stale alerts; docs are generated from source with drift warn+issue. Users get `ujust update-all` (via uupd where present) and a menu badge when a new stable/testing image is ready.

## Consequences

Constant small updates instead of rare big ones. Automation opens issues/PRs rather than silently rotting; a human still ranks and merges.
