# Fristad

![Fristad](assets/fristad-logo.png)

Fristad is an independent Arch Linux desktop distribution: a curated Hyprland and Quickshell desktop on top of mutable Arch Linux with pacman, signed Fristad packages, Snapper snapshots, and system migrations. It is a hardfork of [Omarchy](https://github.com/omacom/omarchy) v4.6.3 (`quattro`), imported as an independent baseline with no shared git history.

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
- **Mutable Arch Linux + pacman**, with Fristad's own signed packages from Gems, `just`/`ujust` recipes, Snapper pre-update snapshots, and rollback.
- **NVIDIA supported day one** through Arch's NVIDIA driver packages and x86_64 hardware fixups, enabled during system setup when a compatible GPU is detected.
- **Flatpak defaults**: Google Chrome (default browser), Gradia (screenshots), and Discord (chat), with the Flathub remote configured. `paru` is the AUR helper.
- **No manual and no website.** README-level documentation lives here; `docs/` and `agents/skills/` are contributor and architecture references, not end-user guides.

## Attribution and license

The imported Omarchy code is MIT-licensed; see `LICENSE` (copyright David Heinemeier Hansson). Fristad preserves that copyright and license notice, and distributes its own changes under the same MIT terms. "Omarchy" is a trademark of its respective owners; the reference above is nominative attribution of the fork's origin, not a claim of affiliation.

## Requirements and limitations

- x86_64 UEFI machine with an internet connection.
- Secure Boot must be disabled: Fristad v1 ships unsigned boot components, and Secure Boot support is deferred past v1.
- Fresh install only. There is no in-place conversion of an existing Omarchy installation; reinstall Fristad instead.
- A current Arch Linux base installed on a btrfs root filesystem, with an EFI system partition and a non-root owner user.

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

Fristad installs on top of a base made with `archinstall`; there is no installer ISO. The base is btrfs with Snapper, LUKS recommended, systemd-boot with unified kernel images, NetworkManager, and no desktop environment. [`docs/setup.md`](docs/setup.md) lists every archinstall choice.

After rebooting into that base, log in as your owner user and run:

```bash
curl -fsSL https://raw.githubusercontent.com/HuntedRaven7/Fristad/main/setup/bootstrap.sh | bash
```

The script is the only shell that runs. It downloads the setup program, refuses unless its checksum and its signature from the Gems signing key (fingerprint `652ACCB51DC2BF37158B7E350ECBDB17AEE9F8E7`) both verify, and then starts it. Setup checks the machine, asks for your theme, editor, channel and optional extras, installs Fristad with the existing `fristad-*` commands, and offers a reboot. It is interactive only.

If setup fails, it says what happened and where the log is; run the same command again and it resumes where it stopped. A rerun on a finished system changes nothing.

After the reboot, greetd shows the login screen. On first login a short wizard applies your choices (re-run it any time with `ujust first-boot`). Run `ujust update` to take a Snapper snapshot and bring the system up to date.

Prefer to do it by hand? The steps the setup program performs are listed in [`docs/setup.md`](docs/setup.md#what-the-install-does).

## Updating

`ujust update` is the intended update path. It creates a Snapper snapshot, updates Arch packages from the public mirrors and Fristad packages from Gems, updates Flatpaks and AUR packages via `paru`, runs pending migrations, and prompts for a reboot when needed.

Raw `pacman` prints a warning pointing at `ujust update` but is never blocked. If an update breaks the system, boot a previous Snapper snapshot from the boot menu and roll back.

## Packages and channels

- **Arch packages** come from public Arch mirrors and follow rolling Arch Linux. Fristad does not freeze or mirror Arch packages, so Arch-side breakage is possible; Snapper snapshots and rollback are the safety net.
- **Fristad packages** come from Gems, signed with the Gems key: `stable` is the default channel, and `testing` is opt-in for dogfooding new builds before they are promoted unchanged to stable. You can switch channels with the `ujust` channel recipe. If Gems is unavailable, Fristad package updates fail while Arch package updates continue to work; retry when the repository is back.
- **AUR and Flatpak**: `paru` handles AUR packages; Flatpak is a first-class default with Chrome, Gradia, and Discord preinstalled.

## Security

Please report suspected vulnerabilities privately rather than in public issues. See [`.github/SECURITY.md`](.github/SECURITY.md) for what qualifies and how to disclose it.

## Contributing and tests

Contributor guides live in `agents/skills/` and architecture references in `docs/`. Run the automated suites with `./test/cli` and `./test/shell` (or `./test/all` for both).
