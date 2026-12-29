# Package factory handoff: Fristad core → Gems

This document is the core-side inventory and handoff for [issue #6](https://github.com/HuntedRaven7/Fristad/issues/6). It reflects the pre-rename Fristad v4.6.3 baseline (`891f976`); target package and repository names follow the settled Fristad decisions in #2 and #13. The Gems package factory itself lives in `HuntedRaven7/Gems` and is not modified here.

The machine-readable inventory is [`package-factory-inventory.csv`](package-factory-inventory.csv): one row per `(install/*.packages, package)` entry with its category, status, and source assignment.

## 1. Scope and method

Every entry in `install/*.packages` (9 files, 282 entries, 272 unique package names) was checked against the local Arch `core`/`extra`/`multilib` sync databases, the AUR RPC (`type=info`), and the upstream `pkgs.fristad.org` `fristad.db` snapshot from 2026-12-29. Categories are:

- **Arch repo** — exact package in `core`, `extra`, or `multilib`; comes from public Arch mirrors, no Gems build needed.
- **Arch repo (virtual)** — name provided by an Arch package (`nvim` → `extra/neovim`).
- **AUR** — exact AUR package; install through `paru`, or build a prebuilt recipe in Gems from the AUR PKGBUILD.
- **fristad-pkgs-only** — absent from Arch repos and AUR; built in `omacom/fristad-pkgs` (or `fristad-mac-pkgs` on Apple Silicon). These need a Gems PKGBUILD or a deliberate drop.
- **Flatpak** — designated Flathub preinstall replacing an upstream pacman package.

Entries excluded by settled decisions carry an explicit `status` in the CSV instead of an active source assignment: `dropped-oma (#4)`, `cut-agent-layer (#13)`, `cut-china-i18n (#13)`, `stock-linux (#6)`, `upstream-fristad-asset (#5/#10)`, and `cut-arm (#13)` for files that only apply to the cut ARM platforms.

### Summary

| Scope | Unique packages | Arch repo | AUR | fristad-pkgs-only | Flatpak |
| --- | ---: | ---: | ---: | ---: | ---: |
| All entries in `install/*.packages` | 272 | 178 | 27 | 66 | 1 |
| Active x86_64 set (minus oma- apps, agent layer, China/i18n, upstream Fristad assets, custom kernels, ARM-only lists) | 187 | 159 | 14 | 13 | 1 |

The active x86_64 set is smaller than a literal "base list minus oma- apps" because #13 cuts the agent layer and China edition, #6 drops `linux-fristad*` in favour of stock `linux`, and #5/#10 replace Fristad-branded theme/screensaver assets. Rows for all of these remain in the CSV with their exclusion reason.

### Per-list breakdown

| List file | Total entries | Active | Excluded (status reason) |
| --- | ---: | ---: | --- |
| `install/fristad-base.packages` | 181 | 149 | oma- apps (15), agent layer (7), upstream assets (6), China/i18n (2), `fristad-power-profiles-daemon` (ARM-only, 1), `yay` → `paru` (1) |
| `install/fristad-other.packages` | 46 | 38 | `linux-fristad*` (8) |
| `install/fristad-x86_64-only.packages` | 1 | 0 | `fristad-boot-secure` (dropped #4) |
| `install/fristad-aarch64.packages` | 3 | 0 | cut-arm (#13) |
| `install/fristad-aarch64-apple.packages` | 7 | 0 | cut-arm (#13) |
| `install/fristad-aarch64-gb10.packages` | 7 | 0 | cut-arm (#13); `linux-fristad-nvidia-open` also stock-linux (#6) |
| `install/fristad-aarch64-n1x.packages` | 7 | 0 | cut-arm (#13); `linux-fristad*` also stock-linux (#6) |
| `install/fristad-aarch64-qualcomm.packages` | 6 | 0 | cut-arm (#13); `linux-fristad-xpadneo` also stock-linux (#6) |
| `install/fristad-other-aarch64.packages` | 24 | 0 | cut-arm (#13) |

Note: `install/fristad-other.packages` is read by hardware setup scripts, not baked into the root image. Active entries in it are optional hardware packages whose source assignment still applies when their hardware predicate is true on x86_64. `install/fristad-other.packages` also holds `linux-fristad-nvidia-580xx` and `linux-fristad-nvidia-open` (both counted under `stock-linux (#6)`).

## 2. Active non-Arch packages and their source assignment

These 29 packages are the entire active x86_64 set that does **not** come straight from public Arch mirrors. `nvim` is listed for clarity although `extra/neovim` provides it. `yay` (replaced by `paru`) and `fristad-power-profiles-daemon` (ARM-only) are excluded from this table and marked accordingly in the CSV.

| Package | Category | Source assignment |
| --- | --- | --- |
| `google-chrome` | Flatpak | Flathub preinstall `com.google.Chrome` replaces the upstream pacman build (#4) |
| `nvim` | Arch repo (virtual) | public Arch mirrors (`extra/neovim` provides `nvim`) once `fristad-nvim` is dropped |
| `cliamp` | AUR | `paru` (AUR), or Gems prebuilt recipe adapted from AUR |
| `disktree-bin` | AUR | `paru` (AUR) or Gems prebuilt recipe |
| `facetimehd-dkms` | AUR | `paru` (AUR) or Gems prebuilt recipe (Intel T2 Macs) |
| `localsend` | AUR | `paru` (AUR) or Gems prebuilt recipe |
| `macbook12-spi-driver-dkms` | AUR | `paru` (AUR) or Gems prebuilt recipe (Intel Macs) |
| `mise-bin` | AUR | `paru` (AUR) or Gems prebuilt recipe (Arch `extra/mise` is the upstream-free alternative) |
| `nvidia-580xx-dkms` | AUR | `paru` (AUR) or Gems prebuilt recipe for legacy GSP-off GPUs; stock `linux` uses `-dkms`, never `linux-fristad-nvidia-580xx` |
| `nvidia-580xx-utils` | AUR | paired with `nvidia-580xx-dkms` |
| `qmk-hid` | AUR | `paru` (AUR) or Gems prebuilt recipe (Framework 16) |
| `qtengine` | AUR | `paru` (AUR) or Gems prebuilt recipe (Qt6 platform theme) |
| `tzupdate` | AUR | `paru` (AUR) or Gems prebuilt recipe |
| `ufw-docker` | AUR | `paru` (AUR) or Gems prebuilt recipe |
| `v4l2-relayd` | AUR | `paru` (AUR) or Gems prebuilt recipe |
| `vi` | AUR | `paru` (AUR) or Gems prebuilt recipe |
| `apple-bcm-firmware-fetcher` | fristad-pkgs-only | Gems: adapt PKGBUILD from `omacom/fristad-pkgs` (Intel Macs) |
| `apple-t2-audio-config` | fristad-pkgs-only | Gems: adapt PKGBUILD (Intel T2 Macs) |
| `asdcontrol` | fristad-pkgs-only | Gems: adapt PKGBUILD (Apple Studio Display brightness) |
| `ath12k-board-fallback` | fristad-pkgs-only | Gems: adapt PKGBUILD (Wi-Fi board file) |
| `dell-xps-touchpad-haptics` | fristad-pkgs-only | Gems: adapt PKGBUILD |
| `facetimehd-firmware-fetcher` | fristad-pkgs-only | Gems: adapt PKGBUILD (Intel Macs) |
| `hyprland-preview-share-picker` | fristad-pkgs-only | Gems: adapt PKGBUILD; coupled to patched Hyprland, see blocker §6 |
| `intel-ipu7-camera` | fristad-pkgs-only | Gems: adapt PKGBUILD |
| `intel-ipu7-drivers-dkms` | fristad-pkgs-only | Gems: adapt PKGBUILD; stock `linux`, never `linux-fristad-ipu7` |
| `openrazer-driver` | fristad-pkgs-only | Gems: adapt PKGBUILD; stock `linux` uses DKMS, never `linux-fristad-openrazer` |
| `t2fanrd` | fristad-pkgs-only | Gems: adapt PKGBUILD (Intel T2 Macs) |
| `ttf-jetbrains-mono-nerd-basic` | fristad-pkgs-only | Gems: adapt PKGBUILD (or Arch `ttf-jetbrains-mono-nerd` if it matches the theme) |
| `xpadneo` | fristad-pkgs-only | Gems: adapt PKGBUILD; stock `linux` uses DKMS, never `linux-fristad-xpadneo` |

Default source rule: Gems builds only what Arch's official repositories do not offer; no Arch `core`/`extra`/`multilib` package is rebuilt or shadowed in Gems. If an AUR PKGBUILD is small and upstream-active, install it through `paru`; if a non-Arch package is needed on first boot, in the ISO offline mirror, or on a signed-only setup, Gems builds and signs the database entry for it. Every Gems recipe must preserve upstream maintainer credit and per-package licensing, and use verified `sha256sums` (the Gems `arch/` convention) rather than `SKIP`.

### Upstream Arch overrides (resolved: stock Arch)

`pkgs.fristad.org` shadowed 9 Arch `extra` packages with different versions. Under the settled stock-Arch-only policy, all 9 resolve to public Arch mirrors; none of these patches or rebuilds are carried in Gems. The table is kept as provenance for the upstream baseline.

| Package | Arch `extra` | `pkgs.fristad.org` | Nature of override |
| --- | --- | --- | --- |
| `hyprland` | `0.57.2-2` | `0.57.2-12.1` | Patched compositor; carries the desktop's behavior |
| `quickshell` | `0.3.2-1` | `0.3.2.r7.g2b4501a-15` | Patched shell; carries Fristad's bar and panels |
| `wlroots0.20` | `0.20.2-1` | `0.20.2-1.2` | pkgrel bump, ABI rebuild against patched Hyprland |
| `greetd` | `0.10.3-2` | `0.10.3-2.1` | pkgrel bump |
| `intel-media-driver` | `26.3.5-1` | `26.3.5-1.1` | pkgrel bump |
| `kmscon` | `10.1.0-1` | `10.1.3-2` | Newer upstream + local changes |
| `intel-lpmd` | `0.1.0-4` | `0.1.1.r0.gb35a559-2` | Git snapshot |
| `nvidia-utils` | `620.73.04-1` | `620.85.02-2` | Newer NVIDIA release |
| `yt-dlp` | `2026.11.23-1` | `2026.12.12-1` | Newer upstream release |

## 3. Core package definitions for Gems

All three packages are built in Gems' `arch/<name>/PKGBUILD` with version pins in `sources.env`, built in Arch containers by `ci/build-arch.sh`, and published into the signed pacman database by `ci/publish-arch.sh`. The signed channels are `https://edward.tarxz.zip/gems/arch/stable` and `https://edward.tarxz.zip/gems/arch/testing` (#7); installs default to `stable`, and `testing` is dogfooded before artifacts are promoted unchanged to `stable`. Gems' existing `/gems/arch` repository stays as a stable alias, while Fristad's `pacman.conf` templates and channel detection name `/gems/arch/stable` and `/gems/arch/testing` explicitly.

**Settled (2026-12-29):** Gems builds only what Arch does not offer. Arch packages — including Hyprland, Quickshell and the stock `linux` kernel — come from public Arch mirrors; no upstream Fristad patch set is carried in Gems. The former "PENDING BLOCKER: stock Arch build vs Gems-patched build" rows in the inventory resolve to public Arch mirrors.

### `fristad`

- **Role**: core distribution package. Owns `/usr/share/fristad` (themes, defaults, menu, i18n-free English strings), `/usr/bin/fristad` CLI and shell entrypoints, and the bundled theme set and bar/shell components (post #5/#10 rename).
- **Source**: this repository's `bin/`, `shell/`, `themes/`, `default/`, `config/`, `etc/`, `icons/`, and `LICENSE` (MIT attribution preserved).
- **Depends**: `fristad-settings`, `fristad-keyring`, `archlinux-keyring`, plus the shell/compositor stack decided in §6.
- **Build**: `pkgver` follows the Fristad release tag; no upstream `fristad` endpoints, keys, branding, or agent layer.

### `fristad-settings`

- **Role**: system-owned configuration package that installs `/etc`, `/usr/lib/systemd`, initcpio hooks, PAM services, sudoers/polkit policy, Plymouth theme, and hardware fixups; counterpart to upstream `fristad-settings`.
- **Source**: `install/config/`, `install/post-install/`, `etc/`, `etc-overrides/` (where present), and `install/hardware/` fixup data (x86_64 subset per #13).
- **Depends**: `fristad-keyring`, `archlinux-keyring`; `fristad` depends on it so settings land before the desktop starts.
- **Build**: `pkgver` follows the Fristad release tag, matching `fristad`; scriptlets must be idempotent for `pacman -U` upgrades.

### `fristad-keyring`

- **Role**: ships and trusts the **existing Gems signing key**; no new key ceremony, no new fingerprint.
- **Key**: `652ACCB51DC2BF37158B7E350ECBDB17AEE9F8E7`, public armored key `https://edward.tarxz.zip/gems/repo.gpg.asc`.
- **Files**: install `/usr/share/pacman/keyrings/fristad.gpg` and `/usr/share/pacman/keyrings/fristad-trusted` (single line `<fingerprint>:4:`), plus a README documenting provenance and rotation.
- **Bootstrap**: `pacman-key --add` + `pacman-key --lsign-key 652ACCB51DC2BF37158B7E350ECBDB17AEE9F8E7`, as in `Gems/README.md` §Arch Linux; `SigLevel = Required DatabaseOptional` because `gems.db.tar.gz` is signed (`gems.db.sig`) while individual packages are unsigned (#7 edits `pacman.conf`).
- **Custody / backup / rotation (public v1)**: the private key stays in Gems CI secrets (`GEMS_GPG_KEY`, `GEMS_GPG_PASSPHRASE` in `ci/publish-arch.sh`), never in Fristad or in the public user site; an offline copy is held by the single owner outside GitHub. On rotation, add the new public key to `fristad-keyring` while the old key remains trusted for one release cycle, sign the database with both keys during the overlap, then remove the old key in a subsequent keyring release and document the cutoff in `fristad-keyring`'s README.
- **Do not reuse** upstream `fristad-keyring` or its WKD (`pkgs@fristad.org`, fingerprint `40DFB630FF42BCFFB047046CF0134EE680CAC571` in `bin/fristad-update-keyring`).

## 4. Build and install decisions handoff

### Stock `linux` and NVIDIA day one

- Kernel: stock Arch `linux` from public Arch mirrors. No `linux-fristad`, `linux-fristad-headers`, `linux-fristad-dtbs`, `linux-fristad-nvidia-*`, `linux-fristad-ipu7`, `linux-fristad-openrazer`, `linux-fristad-v4l2loopback`, `linux-fristad-xpadneo`, `linux-t2`, or `systemd-stub-fristad` recipes in Gems.
- Boot chain: `install/hardware/nvidia.sh`, `bin/fristad-boot-switch`, `bin/fristad-boot-sync`, `etc/limine-entry-tool.d/fristad-defaults.conf`, and `etc/mkinitcpio.conf.d/fristad_compression.conf` currently name `linux-fristad` explicitly; core must repoint them at `linux` (or derive `pkgbase` dynamically) so stock `linux` boots without a custom kernel.
- NVIDIA x86_64 path: `nvidia` / `nvidia-open` / `nvidia-dkms`, `nvidia-utils`, `libva-nvidia-driver`, and `nvidia-container-toolkit` from Arch `extra`; GSP-off GPUs use `nvidia-580xx-dkms` + `nvidia-580xx-utils` (AUR, §2). Keep `install/hardware/nvidia.sh`'s `/etc/modprobe.d/nvidia.conf` (`options nvidia_drm modeset=1`), `/etc/mkinitcpio.conf.d/nvidia.conf` early KMS modules, `nvidia-powerd` gating, and `default/hypr/nvidia.lua` env vars. Replace `linux-fristad-nvidia-open` / `linux-fristad-nvidia-580xx` (prebuilt signed split modules for the custom kernel) with DKMS modules matched to stock `linux`, or Gems-built prebuilt modules pinned to each stock `linux` release if Secure Boot signing is added later (Secure Boot is deferred past v1).

### `paru` replaces `yay`

- `paru` is AUR-only (`2.2.1-1`, GPL-3.0-or-later); Gems must carry `arch/paru/PKGBUILD` adapted from the AUR recipe so it is available from the signed repo on first boot.
- Remove `yay` from `install/fristad-base.packages`, `bin/fristad-pkg-aur-add`, `bin/fristad-pkg-aur-install`, `bin/fristad-pkg-remove`, `bin/fristad-update-aur-pkgs`, `bin/fristad-upgrade-to-quattro`, `default/agents/skills/fristad/system.md`, and the affected tests listed in §5. Core rename (#5) and update flow (#9) own the command-level swap; Gems owns the `paru` package.

### Flatpak preinstalls

- Enable the Flathub remote in `install/first-boot` / post-install (owned by #4) and preinstall: `com.google.Chrome` (default browser), `be.alexandervanhee.gradia` (screenshots, replacing `omasnap`), and `com.discordapp.Discord` (chat).
- `install/fristad-base.packages` currently has `google-chrome` from `pkgs.fristad.org`; #4 removes that entry, and the update flow (#9) should cover Flatpak updates alongside `ujust update`.

## 5. Local packaging / pacman files needing repointing

Concrete checklist for Gems and the core PRs that own them. Rows for #7 and #13 have landed in core: `default/pacman/` now has `pacman-stable.conf` (`https://edward.tarxz.zip/gems/arch/stable`), `pacman-testing.conf` (`https://edward.tarxz.zip/gems/arch/testing`), and a single shared `mirrorlist` of public Arch mirrors; ARM and China pacman trees are cut.

| Path | What needs repointing | Owner |
| --- | --- | --- |
| `default/pacman/pacman-stable.conf`, `pacman-testing.conf` | Settled: `[gems]` on Gems stable/testing with `SigLevel = Required DatabaseOptional`, `/gems/arch` kept as Gems' stable alias | #7 (done) |
| `default/pacman/mirrorlist` | Settled: public Arch mirrors only, shared by both channels | #7 (done) |
| `default/pacman/aarch64/pacman-*.conf`, `mirrorlist-*`; `default/pacman/aarch64-apple/*` | ARM templates excised with the ARM cut | #7, #13 (done) |
| `default/regions/cn/pacman/**` | China prepends excised with the China cut | #13 (done) |
| `default/pacman/keys/68B3537F39A313B3E574D06777193F152BDBE6A6.asc` | Arch Linux ARM key only; add Gems public key `652ACCB5...` if bootstrap needs a local copy | #6/#7 |
| `bin/fristad-update-keyring` (lines 31, 177–201) | `fristad_key` and WKD `pkgs@fristad.org` → `652ACCB51DC2BF37158B7E350ECBDB17AEE9F8E7`, `fristad-keyring`, `repo.gpg.asc` | #5/#6 |
| `test/shell.d/update-keyring-test.sh` | Fixtures asserting `fristad-keyring` and `wkd pkgs@fristad.org` | #5/#6 |
| `bin/fristad-dev-pkg-test` (lines 31, 83, 125) | `FRISTAD_PKGBUILDS_DIR` / `~/Work/fristad/fristad-pkgs/pkgbuilds` → Gems `arch/` root; `FRISTAD_SRC` → `FRISTAD_SRC` | #5/#6 |
| `test/shell.d/base-test.sh` (lines 429–465) | `find_fristad_pkgs`, `FRISTAD_PKGS_PATH`/`FRISTAD_PKGS_ROOT`, `pkgbuilds/` candidate paths → Gems `arch/` | #5/#12 |
| `.github/workflows/test.yml` (lines 48–49) | Checks out `omacom/fristad-pkgs` into `src/fristad-pkgs`; point at `HuntedRaven7/Gems` or drop if tests no longer need PKGBUILDs | #12 |
| `test/ci-vm`, `test/shell.d/{config,install-language,pacman-templates,passwordless-grant-lifecycle,region-pacman,unowned-system-paths,update-hook-security}-test.sh` | `FRISTAD_PKGS`/`fristad-pkgs` assumptions | #5/#12 |
| `install/helpers/pacman.sh`, `install/helpers/pacman-keyring.sh`, `install/config/pacman-keyring.sh`, `install/post-install/pacman.sh` | Channel names (`stable`/`rc`/`edge` → `stable`/`testing`), `archlinuxarm-keyring` on ARM cut, `fristad-apply-pacman` call; keyring import for Gems key | #5/#7/#9 |
| `bin/fristad-refresh-pacman` (lines 9–16, 62–70), `bin/fristad-channel-set` (lines 115–127), `bin/fristad-channel-current`, `bin/fristad-reinstall-pkgs` | Channel list and `fristad`/`fristad-settings`/`-dev` ignore/swap pairs → `fristad`/`fristad-settings` and stable/testing | #5/#7/#9 |
| `bin/fristad-upgrade-to-quattro` (lines 323–331, 931) | Legacy `pkgs.fristad.org` URLs and `yay-bin-debug` (migration is pruned by #9) | #9 |
| `install/hardware/{asus/fix-asus-zenbook-14-ux3480qa-boot,hp/fix-hp-omnibook-5-sleep,intel/lpmd,qualcomm/oem-firmware}.sh` | Comments and checks referencing `fristad-pkgs` / `linux-fristad` | #5/#13 |
| `install/hardware/nvidia.sh`, `bin/fristad-boot-switch`, `bin/fristad-boot-sync`, `etc/limine-entry-tool.d/fristad-defaults.conf`, `etc/mkinitcpio.conf.d/fristad_compression.conf` | `linux-fristad*` → stock `linux` and DKMS NVIDIA driver packages | #5/#6 |
| `bin/fristad-install-gaming-xbox-controllers`, `bin/fristad-remove-gaming-xbox-controllers`, `bin/fristad-install-gaming-geforce-now` | `linux-fristad-xpadneo` prebuilt module logic → `xpadneo-dkms` on stock `linux`; `flatpak` is already used here | #5/#6 |
| `default/fristad/fristad-menu.jsonc`, `bin/fristad-pkg-aur-{add,install}`, `bin/fristad-pkg-remove`, `bin/fristad-update-aur-pkgs` | `yay` → `paru`; Chrome/Gradia/Discord Flatpak entries | #4/#5/#6 |
| `install/fristad-base.packages`, `install/fristad-other.packages`, `install/fristad-*.packages` | Apply the CSV status column: prune excluded entries, drop `yay`, add `paru`, repoint stock `linux`/NVIDIA packages | #4/#5/#6/#13 |
| `docs/{file-layout,testing,update-process,passwordless-sudo}.md` | `fristad-pkgs` and `pkgs.fristad.org` references in developer docs | #5/#12 |
| `Gems/ci/config.sh`, `Gems/ci/publish-arch.sh`, `Gems/arch/README.md` (external repo) | Add `GEMS_PACKAGES` entries and `arch/<name>/PKGBUILD` for core packages, `paru`, and the retained non-Arch packages in §2; publish signed `stable`/`testing` channels under `/gems/arch/` and keep `/gems/arch` as a stable alias | #6/#7 |

## 6. Settled policy and operational note

**Patched Hyprland and Quickshell → stock Arch builds.** Upstream `pkgs.fristad.org` built `hyprland 0.57.2-12.1` and `quickshell 0.3.2.r7.g2b4501a-15` instead of Arch `extra`'s `hyprland 0.57.2-2` and `quickshell 0.3.2-1`, plus ABI-linked rebuilds of `wlroots0.20`, `greetd`, `intel-media-driver`, `kmscon`, `intel-lpmd`, `nvidia-utils`, and `yt-dlp` (see §2). Fristad does not carry that forever-rebased patch set or its 7 companion rebuilds in Gems: all 9 come from public Arch mirrors, and `hyprland-preview-share-picker` is dropped if it requires a patched compositor.

Operational note (not a blocker for core-side work): Gems hosting bandwidth at public-distro scale. GitHub Pages is fine for a custom signed pacman repo, but watch egress as packages grow; `https://edward.tarxz.zip/gems/arch` currently hosts a small toolset and stays as the stable alias for `/gems/arch/stable`.
