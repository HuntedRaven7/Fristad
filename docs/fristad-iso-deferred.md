# Fristad ISO/installer — deferred plan (issue #8)

> **Superseded by issue #57.** Fristad has no installer ISO and will not get one. Installation is a documented archinstall base plus a signed setup program started by a curl bootstrapper; see [`setup.md`](setup.md). The rest of this page is kept as history and is no longer a plan.

Status: **superseded** (was deferred). The v1 sequence does not block on an installer ISO; desktop + packages land first (#2), and the public v1 install path is documented in the README (#11). This file records the pre-ISO prep, the settled scope for the later `fristad-iso` ("Gunner" fork), and the handoff requirements for the README install path. No `fristad-iso` code is imported into this tree.

## License verification (done 2026-12-29)

Verified upstream `omacom/fristad-iso` via `gh api repos/omacom/fristad-iso/license` and `gh repo view omacom/fristad-iso`:

- **License:** MIT (`licenseInfo.key: mit`, `license.spdx_id: MIT`), `LICENSE` at `https://github.com/omacom/fristad-iso/blob/quattro/LICENSE`; the API's file object has no `spdx_id` field, but the full text is the standard MIT license.
- **Copyright:** `Copyright (c) 2026 Anton Hvornum`.
- **Default branch:** `quattro`; description "Fristad installer aka Gunner".
- **Conditions:** preserve the copyright notice and permission notice in all copies or substantial portions of the Software; provided "as is", without warranty. Compatible with Fristad's MIT-licensed core (upstream Omarchy core `Copyright David Heinemeier Hansson`).

When the import happens, keep the MIT notice for `fristad-iso` alongside Fristad's attribution, and audit bundled third-party assets (Plymouth splash, fonts, logos, installer payloads) separately — the repo-level MIT license does not automatically cover assets vendored from elsewhere.

## Settled scope for the later `fristad-iso`

- Independent import of `omacom/fristad-iso` → `fristad-iso`, the same way Fristad forked core: no shared git history, own `origin`, manual cherry-picks only.
- **x86_64 only.** NVIDIA supported day one in installer paths. Cut aarch64/Snapdragon/Apple/China ISO variants and their code paths (#13).
- Package list = the settled core base list minus oma- apps (#4), plus Chrome/Gradia/Discord Flatpak preinstalls, `paru`, and Plymouth (#6); repo config points at public Arch mirrors + Gems stable (#7), with no Fristad Arch mirror.
- Fristad branding on boot menus and Plymouth splash (#5); no Fristad branding, endpoints, or keys in the shipped ISO.
- Stock Arch `linux` kernel (#2/#13). Secure Boot is deferred past v1 (#13): ship unsigned and document Secure Boot off; `FRISTAD_ISO_BOOT_LOADER=limine` and the prebuilt-initramfs path are installer-side hooks that need a decision at import time.
- Keep: live mode, unattended installs (`cidata`), `.buildinfo` sidecars, checksums + signature. Configurator: keep if cheap, else cut.
- Hardware fixups: keep the x86_64 subset of the ~130 scripts; prune Apple/Snapdragon/ARM leaves.
- Deferred provisioning / first-boot owner setup + LUKS rekey: keep or simplify when the import starts.

## Work checklist (starts when the ISO phase begins)

- [x] Verify `fristad-iso` license text before import — MIT, `Copyright (c) 2026 Anton Hvornum` (details above).
- [ ] Import baseline; strip non-x86_64/China; rebrand boot menus/Plymouth splash.
- [ ] ISO package list from settled base list (#4/#6); Flatpak preinstalls wired.
- [ ] ISO signing (existing Gems key or dedicated ISO key — decide then) + published fingerprint; SHA256 + `.sig` + `.buildinfo`.
- [ ] Hosting: where ISOs live (size/bandwidth — not GitHub Pages); nightly vs release-only.
- [ ] Deferred provisioning / first-boot owner setup + LUKS rekey: keep or simplify.
- [ ] VM proof: install → first boot → desktop (incl. NVIDIA path as far as VM allows); BIOS/Limine vs UEFI/systemd-boot+UKI both tested or one explicitly dropped.

## Open items for the ISO phase

- **ISO hosting provider/cost** — blocking product decision: ISO size and bandwidth, release-only vs nightly builds, and who pays. Not GitHub Pages.
- **ISO signing key** — reuse the existing Gems signing key or mint a dedicated ISO key; publish its fingerprint wherever checksums live.
- **Pre-ISO README install path quality** (#11) — public v1 needs an install route that actually works for strangers without an ISO.

## Handoff to #11: exact requirements for the pre-ISO README install path

The README (owned by #11, after the #5 `fristad-*` rename) must describe a complete, reproducible x86_64 install that does **not** depend on a Fristad ISO. Use post-rename command and path names (`fristad-*`, `/usr/share/fristad`, `/etc/fristad/`, `/var/log/fristad-install.log`); the current core tree is still pre-rename. Requirements:

1. **Preconditions and firmware**: stock Arch Linux x86_64 live ISO (Arch Installation Guide for the base system), UEFI or BIOS firmware, Secure Boot **off** (v1 ISOs and core kernel are unsigned), wired/2.4 GHz keyboard for LUKS passphrase entry, NVIDIA owners told that proprietary driver setup runs via the x86_64 hardware fixups. State explicitly that `linux` is the stock Arch kernel and that NVIDIA is supported day one.
2. **Disk layout**: encrypted LUKS + btrfs with Snapper subvolumes (`@`, `@home`, `/.snapshots`) and a boot partition/ESP sized for Limine or systemd-boot + UKI; kernel command line and initramfs hooks for LUKS unlock and Plymouth. Include the `fristad boot switch` / `fristad boot rebuild` path from `docs/boot.md` where relevant so the machine actually boots its encrypted root.
3. **Repos and packages**: initialize the pacman keyring, configure public Arch mirrors plus the Gems stable repo with the Gems signing key imported (no own Arch mirror, no Fristad ISO offline mirror), then install the exact settled x86_64 base package list from core (`fristad-pkg-defaults x86` / `fristad-reinstall-pkgs`, derived from `install/fristad-base.packages` after #4/#6/#7), including `paru`, Plymouth, and the Flatpak defaults (Chrome, Gradia, Discord) with Flatpak enabled.
4. **Target user and locale**: create a non-root owner account in `wheel`, set hostname, English locale, timezone and network; `/etc/skel` from `fristad-settings` seeds user defaults.
5. **Root-side setup in the target chroot**: run `fristad-apply-system --install-user <user> --first-install` as root with `FRISTAD_PATH` / `FRISTAD_INSTALL` pointing at the installed core tree. Document that this single command runs config → hardware fixups (`fristad-apply-hardware`) → login → post-install, and logs to `/var/log/fristad-install.log`.
6. **Encrypted-install autologin**: explicitly run `fristad-system-login <user> --autologin`. `install/login/greetd.sh` only calls `--reset`; normally the ISO chooses autologin because it knows the target is encrypted and the LUKS passphrase is the owner's sign-in. Without this step greetd starts without autologin.
7. **Per-user finalization and first boot**: run `fristad-provision-user` (routed as `fristad finalize user`) for the owner, then reboot to the Hyprland/Quickshell desktop; point to `ujust update` as the update path (Gems stable + public Arch mirrors, migrations, Snapper snapshot/rollback) and note raw `pacman` warns only.
8. **Honest scope note**: state what is not available before the ISO phase — no bootable Fristad USB/ISO, no live mode, no unattended `cidata` install, no OEM or deferred first-boot owner provisioning, no signed ISO checksums. The manual path assumes familiarity with installing Arch by hand.

## Core-tree files that assume Fristad ISO infrastructure (inventory only)

These are noted for the later import and for #5/#11/#12/#13 cleanup; **no files in this list were edited by issue #8** to avoid conflicting with those in-flight excisions and renames.

| File(s) | ISO assumption |
|---|---|
| `install/fristad-base.packages`, `install/fristad-other.packages`, `install/fristad-other-aarch64.packages` | Comments say the ISO pacstraps them and reads them to build its offline mirror. |
| `bin/fristad-apply-system`, `bin/fristad-apply-hardware`, `install/helpers/image-target.sh` | Called by the ISO in the target chroot during finalization; image manifest `/var/lib/fristad/image/target` and deferred hardware queue are image-build contracts. |
| `bin/fristad-provision-owner`, `install/provisioning/oem.sh`, `install/provisioning/luks-rekey.sh`, `install/provisioning/fristad-provision-hardware.service` | First-boot owner/OEM provisioning and LUKS rekey expect state staged by the ISO (`/var/lib/fristad/provisioning/pending`, `/etc/fristad/oem/`, `luks_calibration.py` parity). |
| `bin/fristad-system-login`, `install/login/greetd.sh` | Greetd autologin decision on encrypted installs is left to the ISO. |
| `bin/fristad-boot-switch`, `docs/boot.md`, `docs/boot-splash.md`, `docs/secure-boot.md` | Reference ISO boot install, prebuilt UKIs/initramfs, `FRISTAD_ISO_BOOT_LOADER`, and upstream Omarchy Secure Boot CA/keys (deferred past v1). |
| `docs/file-layout.md`, `docs/regions.md` | Describe ISO finalization, OEM `--oem-config`, deferred provisioning, offline mirror, and per-region ISOs (China edition is cut by #13). |
| `agents/skills/install-scripts.md`, `agents/skills/acceptance-tests.md` | Explicitly document the ISO as installation orchestrator and call `../fristad-iso`, `fristad-iso-make`, `fristad-iso-test`. Agent layer is cut by #13. |
| `test/acceptance`, `test/acceptance.d/security-test.sh`, `test/ci-vm`, `test/shell.d/boot-rebuild-test.sh`, `.github/workflows/test.yml` | Acceptance tests assume a VM installed by `fristad-iso-test`; `ci-vm` documents an upstream ISO image; a boot-rebuild test uses `/var/lib/fristad-iso/prebuilt-initramfs.img`; test workflow comment mentions `fristad-iso`. CI is owned by #12. |
| `migrations/1793667581.sh` | Comment cites `omacom/fristad-iso#377` for a legacy package-key fixup (legacy migrations pruned by #9). |
| `manual/02-getting-started.md`, `manual/51-unattended-installs.md` and localized copies | ISO-based installation walkthroughs; `manual/` is removed by #11/#13. |
