# Fristad v1 — Route A hardfork overview

Revision 1, 2026-12-29. This is the authoritative scope record for Fristad v1, matching [#2](https://github.com/HuntedRaven7/Fristad/issues/2) and the settled decisions in [#13](https://github.com/HuntedRaven7/Fristad/issues/13). The topical issues (#3–#12) hold implementation detail, per-subsystem checklists, and grep gates. Where a topical issue and this overview conflict on scope, this overview — and #13 for settled decisions — is authoritative.

## Goal

Turn Fristad, an independent import of Omarchy v4.6.3 (`quattro`) taken on 2026-12-29 at baseline commit `891f976`, into Edward's own public Arch distribution: mutable Arch + pacman, signed Fristad packages, migrations, Snapper rollback. It is the Omarchy model under Fristad's name, keys, and hosting, with a trimmed scope: ship a good set of what Omarchy provides, not their whole app suite. Desktop and packages first; ISO/installer later.

Route A is a true hardfork, not bootc (Fluorite/Debbie stay separate) and not a clean-room rewrite. Base stays pinned at v4.6.3; diverge and cherry-pick upstream manually via weekly drift detection (#12), with no automatic sync. Public distribution begins at v1, so the asset/trademark audit and signing rigor are v1-blocking (#5, #13). MIT attribution is preserved; no Omarchy branding, endpoints, or keys in the shipped tree.

## Settled decisions

All decisions below are settled 2026-12-29 and recorded authoritatively in [#13](https://github.com/HuntedRaven7/Fristad/issues/13) (full walk log in the local `workspace/fristad-hardfork/DECISIONS.md`).

| Decision | Settled position | Detail |
|---|---|---|
| Product name | **Fristad**; full `fristad-*` → `fristad-*` rename pre-v1 | #5 |
| Package factory | **Gems grows** into the factory; reuse existing Gems signing key; stable/testing channels | #6, #7 |
| Mirror | **None** — public Arch mirrors + Gems, kept separate | #7 |
| Kernel | **Stock Arch `linux`**; NVIDIA supported day one | #6 |
| First-party oma- apps | **Drop all, no exceptions**; upstream curated app set minus oma- apps | #4 |
| Default substitutions | Chrome Flatpak (browser), Gradia Flatpak (screenshots), Discord Flatpak (chat), Plymouth (splash) | #4, #6 |
| AUR helper | **paru** (not yay) | #6 |
| Update path | **`ujust update`**; ujust recipes wrap Fristad scripts; raw pacman warns only, never blocks | #9 |
| Plugin system | **None** — wanted features built into the bar/shell | #10 |
| Themes | **Bundled only**, no catalogs; retro themes cut from defaults | #10, #13 |
| Excised subsystems | Agent layer (local AI), China edition, ARM/Apple Silicon/Snapdragon, i18n (English only), geo/logs/speed/radio/ntp endpoints, try-fristad front-ends, aether theming GUI | #13 |
| Deferred past v1 | Secure Boot (own CA/shim), ISO/installer (Gunner fork) | #8, #13 |
| Kept from upstream | x86_64 hardware-fixup subset (~130 scripts), single-owner centre without breaking multi-user | #13 |
| Docs | **No manual** — README-level docs only | #11 |
| Upstream sync | Weekly drift-detection issue; manual cherry-pick | #12 |
| Distribution | **Public from v1** | #3, #5, #13 |

## Repo map (target)

| Repo | Role | Source |
|---|---|---|
| Fristad (this repo) | Core: CLI, shell, themes, defaults, migrations, ujust recipes | Forked already |
| Gems (existing) | Package factory: PKGBUILD CI, signed pacman repo, stable/testing channels | `fristad-pkgs` model, adapted (#6, #7) |
| fristad-iso (later) | Installer ISO ("Gunner" fork) | `fristad-iso`, deferred (#8) |
| huntedraven7.github.io | Gems hosting (`edward.tarxz.zip`) | Own |
| ~~fristad-mirror~~ | **Not built** — public Arch mirrors instead (#7) | — |
| ~~catalog repos~~ | **Not built** — no plugin/theme catalogs (#10) | — |
| ~~manual/site repo~~ | **Not built** — no manual (#11) | — |

The core repo contains `bin/` (`fristad-*` commands and `ujust` recipes), `shell/` (Quickshell), `themes/`, `config/`, `default/`, `install/`, `migrations/`, `etc/`, and `plans/`. See [#3](https://github.com/HuntedRaven7/Fristad/issues/3) for the full fork / don't-fork inventory of the omacom ecosystem.

## Phased sequence

1. Decisions locked (done 2026-12-29; the plan issue set rewritten to match).
2. Excisions: oma- apps, agent layer, China, ARM/Apple/Snapdragon, retro themes, i18n, plugin system, upstream endpoints (#4, #10, #13).
3. Full `fristad-*` rename pass + rebrand surface/endpoints + asset/trademark audit (#5).
4. Gems grows: core packages (`fristad`, `fristad-settings`, `fristad-keyring`), stable/testing channels, Flatpak preinstalls (Chrome, Gradia, Discord), paru swap, Plymouth (#6).
5. Repo/channel layout wired in core: public Arch mirrors + Gems (#7).
6. Update path: `ujust update`, ujust recipe surface, warn-only pacman guard, legacy migrations pruned, Snapper rollback proven (#9).
7. Weekly upstream drift-detection job (#12).
8. Public v1: README docs, release process, tag (#11, #12).
9. Later: fristad-iso (Gunner fork), Secure Boot (#8, #13), with patched Hyprland/Quickshell questions resolved in #6.

## Definition of v1

- [ ] Installs on x86_64 (incl. NVIDIA) to a working Hyprland/Quickshell desktop, LUKS + btrfs + greetd autologin (ISO proof comes with #8; v1 install path documented in README)
- [ ] `ujust update` pulls signed Fristad packages from Gems stable + Arch packages from public mirrors, runs migrations, Snapper snapshot + rollback proven
- [ ] No Fristad branding, no `fristad-*` commands/paths, no fristad.org endpoints, no upstream keys
- [ ] Bundled theme set works; bar features built in, no plugin loader
- [ ] Chrome/Gradia/Discord Flatpaks, paru, Plymouth all wired as defaults
- [ ] Asset/trademark audit passed; MIT attribution intact

## Existing documents in `plans/`

`plans/backup.md`, `plans/dots.md`, and `plans/server.md` are inherited upstream Omarchy design proposals, not v1 commitments: the backup panel, dots sync flow, and separate server edition assume infrastructure and a manual outside Fristad's settled scope. They are left untouched here; README-level docs only (#11).

## Related issues

| Issue | Topic |
|---|---|
| [#2](https://github.com/HuntedRaven7/Fristad/issues/2) | Route A hardfork overview — this document's issue |
| [#3](https://github.com/HuntedRaven7/Fristad/issues/3) | Fork / don't-fork inventory for the omacom ecosystem |
| [#4](https://github.com/HuntedRaven7/Fristad/issues/4) | First-party apps triage — drop all oma- apps, keep a good set |
| [#5](https://github.com/HuntedRaven7/Fristad/issues/5) | Rebrand — Fristad product name, full `fristad-*` rename, assets, trademark |
| [#6](https://github.com/HuntedRaven7/Fristad/issues/6) | Package factory — Gems grows, stock kernel, existing signing key |
| [#7](https://github.com/HuntedRaven7/Fristad/issues/7) | Channels & repo layout — public Arch mirrors + Gems stable/testing |
| [#8](https://github.com/HuntedRaven7/Fristad/issues/8) | ISO/installer — Gunner fork, deferred past desktop+packages |
| [#9](https://github.com/HuntedRaven7/Fristad/issues/9) | Update & migrations — `ujust update` path, warn-only pacman, prune legacy |
| [#10](https://github.com/HuntedRaven7/Fristad/issues/10) | Themes & shell — bundled themes only, no plugin system |
| [#11](https://github.com/HuntedRaven7/Fristad/issues/11) | Docs minimal — no manual, README only |
| [#12](https://github.com/HuntedRaven7/Fristad/issues/12) | CI, release process, weekly upstream drift detection |
| [#13](https://github.com/HuntedRaven7/Fristad/issues/13) | Scope cuts & settled decisions — record of the 2026-12-29 walk |

## Open questions

None from the decision walk. Remaining unknowns live in the topical issues: patched Hyprland/Quickshell (#6), versioning/cadence (#12), bar features to build in (#10), file manager/editor defaults (#4).

## References

- https://github.com/omacom/fristad (v4.6.3) · fristad-iso · fristad-pkgs
- Research report + decisions log: `workspace/fristad-hardfork/REPORT.md`, `DECISIONS.md` (local)
