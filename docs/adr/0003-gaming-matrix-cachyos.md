# ADR-0003: Gaming variants: 2x2 matrix, CachyOS kernel

- Status: accepted
- Date: 2026-12-29

## Context

Gaming needs a different kernel and stack (Steam/gamescope, GameMode) than the desktop default, and NVIDIA needs its own image. Bolting these onto one image bloats every install; ad-hoc variant definitions drift.

## Decision

A 2x2 variant matrix driven by one matrix file: `fristad`, `fristad-nvidia`, `fristad-gaming`, `fristad-nvidia-gaming`, each `:stable`/`:testing`. Gaming variants use the CachyOS kernel and keep GameMode; other variants use stock Arch `linux`. Switch with `ujust bootc-switch <variant>`.

## Consequences

Four images to build and boot-test per channel. Kernel divergence is confined to gaming variants; a CachyOS problem never blocks the base image.
