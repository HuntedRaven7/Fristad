# ADR-0005: Stable promotion: green criteria + 7-day soak + manual override

- Status: accepted
- Date: 2026-12-29

## Context

`:testing` can move fast, but `:stable` is what users trust. Promoting on CI-green alone misses slow-burn breakage; a purely manual process stalls and falls behind (ADR-0007).

## Decision

An image reaches `:stable` only when the green criteria pass (boot/e2e tests, desktop contract, budgets/ratchets not regressing) **and** it has soaked 7 days in `:testing`. A manual promotion override workflow exists for urgent fixes and must state its reason. Tags for promoted digests are immutable; retention cleanup never deletes a digest `:stable` points at.

## Consequences

Stable lags testing by at least a week by design. Overrides are possible but visible. Soak only starts once images actually flow to `:testing`.
