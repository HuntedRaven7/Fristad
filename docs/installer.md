# Fristad installer: live ISO, offline embedded image

Fristad installs from a live ISO/USB with a proper Go Bubble Tea installer (`setup/`, binary `fristad-installer`). This supersedes the curl-bootstrapped setup TUI and the interim bootc-switch-only TUI. Existing bootc systems still rebase with `bootc switch ghcr.io/huntedraven7/fristad[-variant]:<channel>`; the installer is for bare metal and VMs.

Decisions (Edward, 2026-12-31): live ISO/USB installer; whole disk only in v1 (no manual partitioning); LUKS default on with optional TPM2 auto-unlock and recovery key; variant/channel picker in the TUI; user, locale, timezone and keyboard collected in the TUI; offline ISO with the bootc image embedded, so installation needs no network.

## How it works

The ISO is an archiso profile (`iso/`) that autologins root on tty1 and runs `fristad-installer`. Embedded images live in `/opt/fristad/images/` as OCI archives with a `manifest.json` (`variant`, `channel`, `file`, `sha256`) written by `iso/build-iso.sh`. The variant/channel picker only offers manifest entries: offline means the installer cannot pull a variant the ISO does not carry, so an ISO that should offer gaming or server variants must embed them at build time.

The TUI pages are checks (x86_64 UEFI, root in the live environment, embedded image present, candidate disk present, installer tools present, TPM2 optional), choices (variant, channel, whole disk, LUKS/TPM2/recovery toggles, hostname, username, passwords, locale, timezone, keyboard, theme, editor and first-login app defaults), an erase confirmation that requires typing `ERASE`, install progress with log tail, and a done page that shows the recovery key once if one was generated. Passwords and the LUKS passphrase are held in memory only, reach `cryptsetup`/`chpasswd` over stdin and `systemd-cryptenroll` via a 0600 tmpfs key file, and are never written to the state file, choices handoff or log.

The install plan (`setup/internal/steps`) verifies the embedded archive SHA-256, erases and partitions the whole disk (2 GiB ESP, root remainder, GPT), LUKS2-encrypts the root partition when enabled, formats btrfs, loads the embedded archive into local podman storage, and runs `bootc install to-filesystem` from that image (`podman run --privileged`, `--target-imgref` set to the GHCR reference updates will follow, `--skip-fetch-check` for offline, composefs backend, `root=UUID=` and `rd.luks.name=` kernel arguments). Manual partitioning plus `to-filesystem` is the layout bootc documents for passphrase LUKS, since `bootc install to-disk` only offers direct or TPM2-bound block setup. It then creates the user (wheel, bash), sets hostname, locale, timezone and console keymap, writes the first-login wizard handoff, optionally enrolls TPM2 and a recovery key, syncs and unmounts.

## Building the ISO

`iso/build-iso.sh [variant:channel ...]` builds the installer, pulls and embeds each requested image as an OCI archive with its SHA-256 in the manifest, and runs `mkarchiso`. The default embeds `fristad:stable` only; pass more specs to offer more variants offline, at ISO size cost per image. CI wiring is staged in `.github/workflows-pending/iso-build.yml` until the workflows permission allows activating it.

## Not yet proven

No ISO has been built or booted yet, and no install has run on real or virtual hardware. Open proof points for the VM e2e: archiso boot entries and label, podman storage inside the live squashfs (graph driver and space for `podman load`), `bootc install to-filesystem` finding the ESP mounted at `boot/efi` with `--boot-mount-spec`, the image shipping a bootloader bootc can install (systemd-boot/UKI or bootupd), dracut initramfs unlocking LUKS with the `rd.luks.name` argument, writing identity through the target `/etc` and `/var/home` layout, and first boot to greetd login. Until those pass, treat the installer as implemented but unverified, the same honesty rule as bootc CI green.
