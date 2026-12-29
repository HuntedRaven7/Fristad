#!/bin/bash

# Runs inside a stock Arch QEMU container: boots the locally supplied Fristad
# image and runs the smoke checks over SSH. Expects /image (read-only) and
# /state (writable), plus SMP, PORT, SSH_USER and CREDS in the environment.

set -euo pipefail

if ! grep -qw landlock /sys/kernel/security/lsm 2>/dev/null; then
  printf '#!/bin/sh\nexec /usr/bin/pacman --disable-sandbox "$@"\n' >/usr/local/bin/pacman
  chmod 0755 /usr/local/bin/pacman
fi
printf 'Server = https://geo.mirror.pkgbuild.com/$repo/os/$arch\n' >/etc/pacman.d/mirrorlist
for attempt in 1 2 3; do
  pacman -Syu --noconfirm --needed qemu-system-x86 qemu-hw-display-virtio-gpu \
    qemu-hw-display-virtio-vga qemu-img openssh >/dev/null && break
  (( attempt < 3 )) || exit 1
  sleep 10
done

qemu-img create -qf qcow2 -b /image/base.qcow2 -F qcow2 /state/run.qcow2
qemu-system-x86_64 -cpu host -enable-kvm -machine q35,accel=kvm \
  -smp "${SMP:-4}" -m 8G \
  -kernel /image/vmlinuz -initrd /image/initrd \
  -append "$(cat /image/cmdline) systemd.tty.term.console=dumb" \
  -uuid "$(cat /proc/sys/kernel/random/uuid)" \
  -drive "file=/state/run.qcow2,format=qcow2,if=none,id=d0,cache=unsafe,discard=unmap" \
  -device virtio-blk-pci,drive=d0 \
  -smbios "type=11,value=io.systemd.credential.binary:tmpfiles.extra=$CREDS" \
  -device virtio-vga -device virtio-rng-pci -display none \
  -netdev "user,id=n0,hostfwd=tcp:127.0.0.1:$PORT-:22" -device virtio-net-pci,netdev=n0 \
  -pidfile /state/qemu.pid -daemonize

ssh_smoke() {
  ssh -i /state/id_ed25519 -p "$PORT" -o BatchMode=yes -o IdentitiesOnly=yes \
    -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
    -o ConnectTimeout=3 -o LogLevel=ERROR "$SSH_USER@127.0.0.1" "$@"
}

for _ in $(seq 1 150); do
  if ssh_smoke true 2>/dev/null; then
    echo "Boot smoke: SSH ready"
    ssh_smoke 'set -e; echo "kernel: $(uname -r)"; for router in fristad fristad; do if command -v "$router" >/dev/null 2>&1; then "$router" commands --check; break; fi; done'
    exit 0
  fi
  sleep 2
done
echo "::error::VM did not answer SSH within 300 s" >&2
exit 1
