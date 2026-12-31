# Fristad bootc images

Fristad ships two tracks from the same sources
([ADR-0001](adr/0001-dual-track-mutable-and-bootc.md)): the mutable Arch
install, and atomic bootc images. This page is the user-facing overview
of the image track. Status note: the image pipeline is being built in
the open; until the first publish is announced, treat image names below
as the contract, not as downloadable releases.

## Variants

Desktop 2x2 matrix ([ADR-0003](adr/0003-gaming-matrix-cachyos.md)) plus
the server pair (#84, [server.md](server.md)), each with `:stable` and
`:testing` channels:

| Image | Kernel | Notes |
|---|---|---|
| `ghcr.io/huntedraven7/fristad` | stock Arch `linux` | base desktop |
| `ghcr.io/huntedraven7/fristad-nvidia` | stock Arch `linux` | NVIDIA driver stack |
| `ghcr.io/huntedraven7/fristad-gaming` | CachyOS | Steam/gamescope stack, GameMode kept |
| `ghcr.io/huntedraven7/fristad-nvidia-gaming` | CachyOS | gaming + NVIDIA |
| `ghcr.io/huntedraven7/fristad-server` | stock Arch `linux` | headless server: key-only sshd, rootful Docker, fail2ban |
| `ghcr.io/huntedraven7/fristad-server-nvidia` | stock Arch `linux` | server + NVIDIA container toolkit |

Every variant consumes the common layer
([common-layer.md](common-layer.md), #58): the image build copies
`ghcr.io/huntedraven7/common:<channel>` — channel-matched, `:testing`
images from `common:testing`, `:stable` images from `common:stable` —
into the image after packages install, so configs, defaults, skel,
ujust recipes and Brewfiles come from the same tree the mutable track
ships. Common is a scratch layer copied at build time; it never runs
on a user machine. `common:testing` is published from `main`;
`common:stable` is promoted by CalVer tag from a tested digest and
may not exist yet, in which case CI builds common locally from
`common/Containerfile` at the same commit rather than substituting
the other channel's layer. The server variants (#84) consume
common the same way; see [server.md](server.md).

Images use composefs from the start
([ADR-0002](adr/0002-composefs-from-start.md)), are signed with cosign
keyless and ship SBOM + provenance
([ADR-0004](adr/0004-cosign-keyless-bluefin-actions.md)), and reach
`:stable` only after green criteria plus a 7-day soak in `:testing`,
with a manual override for urgent fixes
([ADR-0005](adr/0005-green-soak-manual-promotion.md)).

## Build method

The image build follows [tartaria-dev/tartaria](https://github.com/tartaria-dev/tartaria)
as the primary Arch bootc example — numbered build stages
(`build_files/scripts/00-setup.sh` pacman config, sysimage
relocation and keyring; `10-install-packages.sh` package lists as
config; `20-bootc-layout.sh` composefs rootfs), a `system_files/`
overlay, Flatpak preinstalls and uupd — cleanly reimplemented for
Fristad, since Tartaria is GPL-3.0. Differences: packages come from
Gems (signed, Renovate-managed) instead of AUR builds in-image, the
config tree arrives via the common layer, and there is no sealed /
Secure Boot flavor yet. Stage 00 imports and locally signs the
pinned Gems key before the first sync; without it the signed
`gems.db` cannot be verified in a fresh base image.

## CI gate

The `bootc build` workflow builds every variant on the testing channel (stable comes from promotion, never from a CI build) and the build plus `bootc container lint` step is always blocking: a variant that does not build fails its job, whether or not publishing is switched on. `FRISTAD_BOOTC_PUBLISH` gates only the push/sign steps. The Trivy scan step remains non-blocking until Trivy-on-Arch coverage is proven. A workflow change removing the old `continue-on-error` build masking is staged in `.github/workflows-pending/` until it is moved over `.github/workflows/bootc-build.yml` by someone with workflows permission; until then the active workflow can still report green on a failed build.

## Installing

Two offered paths, neither forced:

1. **Setup TUI, bootc mode** — the installer lays down the chosen image
   variant/channel directly.
2. **Rebase** — an existing bootc system switches to a Fristad image
   with `bootc switch ghcr.io/huntedraven7/fristad:stable` (or
   `ujust bootc-switch fristad stable` once on Fristad), then reboots.
   Switching variant/channel later is the same command; rollback is
   `bootc rollback` / the previous deployment at the boot menu.

Disk encryption: LUKS is recommended. TPM2 auto-unlock with a recovery
key is an option at install time — keep the recovery key somewhere safe;
TPM2 unlock is convenience, not a substitute for it. (Arch TPM2 support
in this stack is still being verified; see Blocked.)

Offline install is a goal: the install media should carry the image so
a machine with no network can install and update later. Until that
lands, bootc install/rebase needs network access to GHCR.

## Updating

- `ujust update-all` — updates everything via
  [uupd](https://github.com/ublue-os/uupd) when present (system image,
  Flatpaks, brew, …); falls back to `bootc upgrade` + Flatpak on image
  systems, and to the mutable-track `fristad-update` otherwise.
- `ujust bootc-status` — current deployment, image, and rollback target.
- `ujust check-image-badge` — whether a newer image is published for
  your variant/channel. The menu shows a badge when one is ready
  ([ADR-0007](adr/0007-freshness-never-fall-behind.md)); checking sends
  nothing about you ([privacy.md](privacy.md)).

There is no settings app ([ADR-0006](adr/0006-no-settings-app-ujust-menu.md)):
`ujust` recipes and the menu are the interface.

## Hardware matrix

Planned coverage, verified per variant before `:stable` promotion:
generic x86_64 UEFI (base), NVIDIA discrete GPUs (`-nvidia` variants),
gaming handhelds/desktops (`-gaming`, CachyOS kernel). arm64 and
Apple Silicon stay on the mutable track until the image stack is proven
on x86_64. A variant that fails its boot test does not promote, even if
the others pass.

## Package gaps

Verified against the live Gems and Arch databases (2026-12-30):
Gems currently publishes only `fristad`, `fristad-keyring`,
`fristad-settings` and `paru`, so `bootc`, `bootupd`, `uupd` and
`voxtype` — PKGBUILDs exist in Gems `arch/` — must be built and
published to both channels before any variant image can complete;
that is a Gems-side publish step, not a list change. The gaming
kernel comes from the upstream `[cachyos]` repository (added by
stage 00 for gaming variants only, after the Arch repositories so
it only supplies `linux-cachyos` and headers). AUR-only and
fristad-only names in the mutable base list (disktree-bin,
playwright-cli, qtengine,
tzupdate, asdcontrol, fantasi, flowtunes,
fristad-hyprland-titlebars, fristad-local-ai, hyprland-preview-share-picker, superwhisper-bin, plus gaming's
vkbasalt/lib32-vkbasalt) need Gems recipes. LocalSend and Heroic
(gaming) are Flatpak preinstalls instead; ufw-docker is replaced by
nftables rules (`/etc/nftables.d/fristad-docker.nft`); the
owe is replaced by awww from Arch; herdr, pi and cliamp come from the brew preinstall Brewfile; the
Omarchy-style screensaver ships in `system_files/` as
`fristad-screensaver` to be baked in; until
then `10-install-packages.sh` filters them out of bootc builds so
the image builds without them, and several conflict with earlier
drop decisions in `docs/package-factory.md`, so re-adding them is
Edward's call. Arch renames applied for bootc: `noto-fonts-cjk`,
`ttf-jetbrains-mono-nerd`, stock `power-profiles-daemon`.

## Blocked / not yet true

- **First GHCR publish + cosign identity**: needs the deliberate publish
  decision; until then no image above is pullable and soak/promotion
  cannot start. (`common:testing` is already published from `main`;
  `common:stable` still awaits its first CalVer promotion, so stable
  image builds currently consume a locally built common — see above.)
- **Trivy vulnerability gate**: pending an empirical Trivy-on-Arch test;
  Arch security tracker is the fallback.
- **TPM2 unlock on Arch bootc**: gap to verify end-to-end before it is
  offered as more than an option.
- **Offline install media** and the **website status tab** (image
  catalogue/status data) are not built yet.
- **`fristad-settings` `/etc` overrides** (Gems#36): `etc/nsswitch.conf`
  and `etc/security/faillock.conf` in this repo are sources for the
  etc-overrides mechanism (see
  [file-layout.md](file-layout.md#why-etc-overrides-exists)) — the
  package must ship them under `/usr/share/fristad/etc-overrides/` and
  copy them into `/etc` from its scriptlet, because `/etc/nsswitch.conf`
  is owned by `filesystem` and `/etc/security/faillock.conf` by `pam`.
  Installing them directly to `/etc` via pacman conflicts. The fix is
  packaging-side (Gems `fristad-settings` PKGBUILD); the sources stay
  where they are and now carry a header saying so. Test note: a clean
  `pacman -S fristad-settings` in a chroot with `filesystem`+`pam`
  installed must succeed with no file conflicts, and the two files must
  land in `/etc` via the scriptlet.
