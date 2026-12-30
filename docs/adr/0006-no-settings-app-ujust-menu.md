# ADR-0006: No settings app: `ujust` + menu

- Status: accepted
- Date: 2026-12-29

## Context

A bespoke settings app is a large, permanent maintenance surface duplicating what terminal recipes and focused GUI tools already do, and it hides what the system actually changed.

## Decision

No settings app, ever. System actions live in `ujust` recipes (see `ujust.d/`, including `bootc.just`) and the menu, mixing terminal recipes with small purpose-built GUI apps where a GUI genuinely helps.

## Consequences

Every action is scriptable, inspectable, and documented by its recipe. Discoverability is the menu's and docs' job, not a settings tree's.
