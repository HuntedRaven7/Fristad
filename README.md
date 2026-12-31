# Fristad

![Fristad](assets/fristad-logo.png)

Fristad is an independent Arch Linux desktop distribution: a curated Hyprland and Quickshell desktop shipped as atomic bootc images (bootc-only, ADR-0008): no mutable install track, updates and rollback are image rebases. It is a hardfork of [Omarchy](https://github.com/omacom/omarchy) v4.6.3 (`quattro`), imported as an independent baseline with no shared git history.

Fristad is a personal project made public. It is not affiliated with, endorsed by, or supported by Omacom or the Omarchy project.

## Identity

Fristad's mark is Ewdard's original pixel-art arch over a winding river, purple `#8C42FB` to blue `#2F9FFB` on black. It appears in the launcher icons, the Plymouth boot splash, the greetd login screen, and the generated theme previews. See [`docs/branding.md`](docs/branding.md) for the full asset list and palette.

![Fristad default theme: Tokyo Night preview with the Fristad mark](themes/tokyo-night/preview.png)

The nightly acceptance VM run publishes a screenshot of the real desktop in Tokyo Night to the [`readme-screenshot`](https://github.com/HuntedRaven7/Fristad/tree/readme-screenshot) branch: [latest desktop screenshot](https://raw.githubusercontent.com/HuntedRaven7/Fristad/readme-screenshot/desktop.png). It appears once a Fristad VM image is configured for CI (#8).

Fresh installs start on **Tokyo Night** (the bundled default in `default/regions/global/theme`, resolved by `fristad-theme-default`). The boot splash and greetd login screen take their background, foreground, accent and error colors from the active theme's splash palette (`/var/lib/fristad/login/colors`, with Tokyo Night's values on first boot before the first theme set), and draw Fristad's pixel F emblem and FRISTAD wordmark in that accent.

![Fristad boot and login wordmark](default/plymouth/logo.png)

## What Fristad ships

- **x86_64 only**, UEFI boot, and the stock Arch `linux` kernel (no custom kernel builds).
- **Hyprland + Quickshell desktop** with bundled themes, bar features built into the shell, and an English-only interface. There is no plugin system, no theme or plugin catalog, and no first-party Omarchy utility apps.
- **Bootc-only Arch images** (`ghcr.io/huntedraven7/fristad` + variants, `:stable`/`:testing`), with Fristad-built Arch packages from the single `fristad-packages` layer built from `packages/` in this repo, `just`/`ujust` recipes, and deployment rollback.
- **NVIDIA supported day one** through Arch's NVIDIA driver packages and x86_64 hardware fixups, enabled during system setup when a compatible GPU is detected.
- **Flatpak defaults**: Google Chrome (default browser), Gradia (screenshots), and Discord (chat), with the Flathub remote configured. `paru` is the AUR helper.
- **No manual and no website.** README-level documentation lives here; `docs/` and `agents/skills/` are contributor and architecture references, not end-user guides.

## Attribution and license

The imported Omarchy code is MIT-licensed; see `LICENSE` (copyright David Heinemeier Hansson). Fristad preserves that copyright and license notice, and distributes its own changes under the same MIT terms. "Omarchy" is a trademark of its respective owners; the reference above is nominative attribution of the fork's origin, not a claim of affiliation.

## Requirements and limitations

- x86_64 UEFI machine with an internet connection.
- Secure Boot must be disabled: Fristad v1 ships unsigned boot components, and Secure Boot support is deferred past v1.
- Fresh install only. There is no in-place conversion of an existing Omarchy installation; reinstall Fristad instead.
- An existing bootc system to rebase from, or bootc install media; there is no mutable Arch install.

## Supported hardware

<!-- BEGIN SUPPORTED HARDWARE -->
Fristad supports x86_64 machines. Detection reads DMI identifiers and PCI/battery capabilities from the running machine via `fristad hw profile` (or `FRISTAD_DMI_ROOT` for testing), and applies the matching profile's fixups via `fristad-apply-hardware` during install, on an image's first boot, and after a hardware change (`sudo fristad apply hardware --defer-provisioning`). Generic hardware leaves (NVIDIA/AMD/Intel drivers, Bluetooth, zram, boot setup) run on every machine.

**Tier-1** profiles have dedicated fixups and fixture detection/application tests. **Best-effort** profiles are recognized and receive shared or generic fixups, but have not had their model-specific behaviour verified on hardware.

| Profile | Hardware matched | Tier | Fixups |
| --- | --- | --- | --- |
| `framework-laptop-16` | Framework Laptop 16 — DMI vendor `^Framework$`; DMI product name `Laptop 16` | tier-1 | 2 |
| `asus-rog` | ASUS ROG laptops — DMI vendor `^ASUSTeK COMPUTER INC\.$`; DMI product family `ROG` | tier-1 | 2 |
| `asus-expertbook-b9406` | ASUS ExpertBook B9406 — DMI vendor `^ASUSTeK COMPUTER INC\.$`; DMI product name `B9406` | tier-1 | 3 |
| `asus-zenbook-ux5406aa` | ASUS Zenbook UX5406AA — DMI vendor `^ASUSTeK COMPUTER INC\.$`; DMI product name `UX5406AA` | best-effort | 1 |
| `dell-xps` | Dell XPS laptops — DMI vendor `^Dell Inc\.$`; DMI product name `XPS` | tier-1 | 2 |
| `hp-zbook-ultra-g3a` | HP ZBook Ultra G3a 16 — DMI vendor `^(HP|Hewlett-Packard)$`; DMI product name `ZBook Ultra G3a 16` | tier-1 | 2 |
| `lenovo-yoga-pro7` | Lenovo Yoga Pro 7 14IAH10 — DMI vendor `^LENOVO$`; DMI product name `Yoga Pro 7 14IAH10` | tier-1 | 1 |
| `razer` | Razer laptops — DMI vendor `^Razer$` | tier-1 | 1 |
| `microsoft-surface` | Microsoft Surface devices — DMI vendor `^Microsoft Corporation$`; DMI product name `Surface` | tier-1 | 1 |
| `thinkpad` | Lenovo ThinkPad laptops — DMI vendor `^LENOVO$`; DMI product family `ThinkPad` | best-effort | none (generic leaves) |
| `nvidia-laptop` | NVIDIA hybrid-graphics laptops — NVIDIA display controller; multiple display controllers; system battery | tier-1 | 2 |
| `nvidia-desktop` | NVIDIA desktop and non-hybrid GPUs — NVIDIA display controller | best-effort | 2 |
<!-- END SUPPORTED HARDWARE -->

## Install

Fristad is bootc-only ([`docs/adr/0008-bootc-only-packages-layer.md`](docs/adr/0008-bootc-only-packages-layer.md)); the mutable archinstall + pacman track was removed. Install from bootc media, or rebase an existing bootc system:

```bash
bootc switch ghcr.io/huntedraven7/fristad:stable
```

Variants (`-nvidia`, `-gaming`, `-nvidia-gaming`, `-server`, `-server-nvidia`) and channels are in [`docs/bootc.md`](docs/bootc.md). Installation is a live ISO with a Go Bubble Tea installer and the bootc image embedded offline: whole disk, LUKS by default, variant/channel picker, user/locale/timezone/keyboard in the TUI ([`docs/installer.md`](docs/installer.md)). Existing bootc systems rebase with `bootc switch` instead.

## Updating

`ujust update` is the intended update path: it upgrades the bootc image (via uupd/`bootc upgrade`), Flatpaks and brew. Rollback is `bootc rollback` or the previous deployment at the boot menu; the system image is never pacman-updated in place.

## Packages and channels

- **Arch packages** are baked into the image at build time from public Arch mirrors; Fristad does not freeze or mirror Arch.
- **Fristad-built packages** are recipes in [`packages/`](packages/README.md), built once by CI into the single `ghcr.io/huntedraven7/fristad-packages:<channel>` layer that image builds consume. There is no hosted Fristad pacman repository and no `[gems]` section in the shipped `pacman.conf`; `stable`/`testing` are image/layer tags, switched by rebasing.
- **AUR and Flatpak**: `paru` handles AUR packages; Flatpak is a first-class default with Chrome, Gradia, and Discord preinstalled.

## Security

Please report suspected vulnerabilities privately rather than in public issues. See [`.github/SECURITY.md`](.github/SECURITY.md) for what qualifies and how to disclose it.

## Contributing and tests

Contributor guides live in `agents/skills/` and architecture references in `docs/`. Run the automated suites with `./test/cli` and `./test/shell` (or `./test/all` for both).
