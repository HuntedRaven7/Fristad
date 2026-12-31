# Installing Fristad: bootc only

Fristad is bootc-only (ADR-0008); the mutable Arch install track
(archinstall base + setup TUI pacman install) was removed. The setup
TUI is now a bootc installer/switcher: on an existing bootc system it
switches to the chosen Fristad image variant/channel
(`bootc switch ghcr.io/huntedraven7/fristad[-gaming]:<channel>`) and
hands your choices to the first-login wizard; on a non-bootc system it
refuses and points at bootc install media / rebase instead of
installing packages. See [bootc.md](bootc.md) for variants, rebase
and rollback. The historical mutable instructions below are kept only
until they are deleted in a real git commit; do not follow them.

---

# Installing Fristad: archinstall base and the setup TUI

Fristad installs in two steps: a documented `archinstall` base, then one command that downloads a signed setup program (Go and Bubble Tea) and turns that base into Fristad. There is no installer ISO; issue #57 replaced it, and [`fristad-iso-deferred.md`](fristad-iso-deferred.md) is kept only as history.

## 1. The archinstall base

Boot the current Arch Linux live medium, run `archinstall`, and choose the following. Anything not listed stays at archinstall's default.

| Section | Choice |
| --- | --- |
| Disk configuration | Best-effort default partition layout on the whole disk, filesystem **btrfs**, with the default btrfs subvolume layout (`@`, `@home`, `@log`, `@pkg`, `@.snapshots`) and zstd compression. Set the btrfs snapshot option to **Snapper** if your archinstall offers it. Setup creates the Snapper root config when it is missing, but the `@.snapshots` subvolume is what makes rollback work. |
| Disk encryption | **LUKS recommended.** Encrypt the root partition; the password is asked at every boot. |
| Bootloader | **systemd-boot**, with **unified kernel images** enabled. Do not choose GRUB: setup refuses it. |
| Hostname | Your choice. |
| Authentication | Create your owner user with **sudo** (superuser) rights. Leave root without a password if archinstall lets you. |
| Profile | **Minimal**. No desktop environment, no greeter: setup installs Hyprland, Quickshell and greetd. |
| Audio | None. Setup configures it. |
| Kernels | `linux` |
| Network configuration | **NetworkManager** (the "use NetworkManager" option, not "copy ISO configuration"). |
| Mirrors | Your region's public Arch mirrors. Fristad runs no Arch mirror. |
| Additional packages | None needed. `curl`, `gnupg` and `sudo` come with the base. |

NVIDIA: do not pick a proprietary driver in archinstall. Fristad detects NVIDIA hardware during setup and installs the right driver stack through its hardware profiles (`fristad hw profile`). Secure Boot must be off in the firmware; Fristad v1 ships unsigned boot components.

Choices were written against archinstall's current menus and are not pinned to a tested archinstall version yet; menu names can drift between releases.

Reboot into the installed system, log in on the console as your owner user, and make sure the network is up (`nmcli device status`; `nmtui` connects Wi-Fi).

## 2. Run the setup command

```bash
curl -fsSL https://raw.githubusercontent.com/HuntedRaven7/Fristad/main/setup/bootstrap.sh | bash
```

[`setup/bootstrap.sh`](../setup/bootstrap.sh) is short enough to read first. It is the only shell that runs. It:

1. imports the Gems signing key and refuses unless its fingerprint is the pinned `652ACCB51DC2BF37158B7E350ECBDB17AEE9F8E7`;
2. downloads `fristad-setup_linux_amd64` with its `.sha256` and detached `.sig` from the latest GitHub release;
3. refuses unless the SHA-256 matches **and** the signature verifies against that key;
4. runs the binary with your terminal attached.

Nothing unverified executes. Setup is interactive only; there is no unattended or config-file mode.

### The pages

1. **Checks.** Arch Linux, x86_64 in UEFI mode, btrfs root, Snapper config, bootloader, network, free disk space (10 GiB required, 20 GiB advised), and working sudo. A failed check stops setup before anything changes and links to the matching section below; a warning lets you continue.
2. **Choices.** Theme, editor, channel (`stable` or `testing`), the Chrome, Gradia and Discord Flatpaks, development tools, the gaming recipe, ArtCraft from FlatPark, and AI coding CLIs.
3. **Install.** One line per step, with the tail of the log underneath. The full log is `~/.local/state/fristad/setup/setup.log`.
4. **Done.** Summary and a reboot prompt.

### What the install does

Each step calls existing Fristad commands and package lists. Setup contains no copy of any config.

1. Imports and locally signs the Gems key (`pacman-key`), after checking the fingerprint again.
2. Adds the `[gems]` repository for the chosen channel above `[core]` in `/etc/pacman.conf` (original saved as `pacman.conf.pre-fristad`).
3. `pacman -Syu --needed fristad-keyring fristad-settings fristad`. It is a full upgrade on purpose, never a bare `-Sy`.
4. `sudo fristad apply system --install-user <you> --first-install`: system config, hardware fixups, greetd, Snapper, the default package set and Flatpak remotes.
5. Optional: `fristad-install-artcraft`, `fristad-install-ai-cli <agent>`.
6. Writes your choices to `~/.local/state/fristad/setup/choices.toml`.

The first-boot wizard ([#33](https://github.com/HuntedRaven7/Fristad/issues/33)) is absorbed into setup. Theme, editor, channel, Flatpaks, dev tools, gaming and default browser need a desktop session, so they are applied at first login: `bin/fristad-first-boot-wizard` finds `choices.toml`, applies it through its usual commands without prompting, then renames the file to `choices.toml.applied`. `ujust first-boot` still runs the interactive wizard.

### Resume, rerun and recovery

Progress is recorded per step in `~/.local/state/fristad/setup/state.json`, together with your choices.

- **If setup fails**, it says what failed, that rerunning is safe, and where the log is. Run the same one-liner again: finished steps are skipped (after re-checking they still hold) and setup resumes at the failed one.
- **On a finished system** a rerun changes nothing, or repairs a step whose result has gone missing.
- A rerun reuses the saved choices. To choose again, move `state.json` aside; steps then re-verify instead of repeating.
- A damaged `state.json` is never reset silently; setup names the file and stops.

### Failed checks

Each heading is the check ID used in setup's links.

#### arch
Setup runs on Arch Linux only. Reinstall with archinstall as above; there is no in-place conversion of other distributions or of Omarchy.

#### platform
Fristad supports x86_64 machines booted in UEFI mode.

#### filesystem
The root filesystem must be btrfs. Setup cannot convert it; reinstall with btrfs.

#### snapper
Warning only. Without the `@.snapshots` layout, `ujust update` snapshots and rollback are limited. Recreate the base with the btrfs layout above if you want them.

#### bootloader
GRUB blocks setup. Reinstall with systemd-boot and unified kernel images. Limine or a systemd-boot without UKIs only warns.

#### network
Setup needs `edward.tarxz.zip` (Gems) and an Arch mirror. Connect with `nmtui`, then rerun. If Gems itself is down, retry later; do not point `[gems]` anywhere else (see [`fristad-channels.md`](fristad-channels.md)).

#### disk
Free at least 10 GiB on `/`.

#### sudo
Run setup as your owner user, not root, and make sure that user may use sudo. Setup asks for your password once before the TUI starts and keeps it warm.

## Other failure modes

- **Network drops mid-download.** pacman keeps partial downloads; rerun.
- **pacman lock** (`/var/lib/pacman/db.lck`). Setup stops without touching it. If no package manager is running, remove the lock yourself and rerun.
- **Partial package install.** The `packages` step verifies with `pacman -Q`, so a rerun finishes it.

## Releasing the setup binary

CI (`.github/workflows/test.yml`, job `setup`) formats, vets, tests and builds `setup/`. Publishing is manual for now: build with `CGO_ENABLED=0 go build -trimpath -ldflags "-X main.version=<tag>"`, write `fristad-setup_linux_amd64.sha256` (`sha256sum` format), sign with the Gems key (`gpg --detach-sign`), and attach all three to the GitHub release. Automating that needs the signing key available to CI and is not decided; see the open questions in the pull request for #57.

## Testing

The install steps are plain Go functions behind a state machine (`setup/internal/steps`), so tests drive them below the UI. The bootstrapper's refusals are covered by `test/shell.d/setup-bootstrap-test.sh`. Graphical or VM tests (#48) cannot drive setup unattended because it is interactive only.
