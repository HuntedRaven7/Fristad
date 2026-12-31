#!/bin/bash
# Turn an installed Arch rootfs into a bootc/composefs image rootfs
# (bootcrew method, clean reimplementation; Tartaria is GPL reference only).
set -euo pipefail

kernel=${1:?usage: 20-bootc-layout.sh <kernel-package>}

# Pacman state must live in the image, not /var: relocate the local DB so
# the sysroot can be readonly under composefs.
mkdir -p /usr/lib/sysimage
# Stage 00 already relocated the DB and symlinked /var/lib/pacman to
# it; only move a real directory (never the symlink itself).
if [[ -d /var/lib/pacman && ! -L /var/lib/pacman ]]; then
  cp -a /var/lib/pacman/. /usr/lib/sysimage/pacman/
  rm -rf /var/lib/pacman
fi
ln -sfn /usr/lib/sysimage/pacman /var/lib/pacman

# Rootfs symlinks into /var for mutable state.
for dir in home root srv mnt media opt; do
  rm -rf "/$dir"
  ln -s "var/$dir" "/$dir"
done
mkdir -p /var/home /var/roothome /var/srv /var/mnt /var/media /var/opt
ln -sfn var/roothome /root

# The screensaver ships in system_files/ and is exec'd directly by
# fristad-launch-screensaver; snapshot pushes do not carry the exec bit,
# so set it in the image rather than relying on the tree mode.
chmod 0755 /usr/lib/fristad-screensaver/fristad-screensaver

# Initramfs with the dracut bootc module, placed where bootc expects it.
kver=$(basename "$(find /usr/lib/modules -mindepth 1 -maxdepth 1 -type d | sort | tail -1)")
dracut --force --no-hostonly --add bootc "/usr/lib/modules/${kver}/initramfs.img" "$kver"
echo "kernel package: $kernel, version: $kver"
