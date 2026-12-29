#!/bin/bash

# Runs a test command inside a stock Arch Linux container with the packages the
# CLI and non-compositor shell suites need. Replaces the upstream QEMU VM shards:
# no upstream image, no upstream mirror, no KVM, no upstream endpoints.
#
#   .github/scripts/arch-ci-run.sh ./test/cli
#   .github/scripts/arch-ci-run.sh ./test/shell --group=noncomp --shard=1/2

set -euo pipefail

if (( $# == 0 )); then
  echo "Usage: $0 <command> [args...]" >&2
  exit 2
fi

exec docker run --rm \
  --tmpfs "/tmp:rw,exec,nosuid,nodev,size=2g" \
  -v "$PWD:/src" -w /src -e CI=1 \
  ghcr.io/archlinux/archlinux:latest \
  bash -euo pipefail -c '
    # pacman 7 fails every sync on runner kernels without Landlock.
    if ! grep -qw landlock /sys/kernel/security/lsm 2>/dev/null; then
      printf "#!/bin/sh\nexec /usr/bin/pacman --disable-sandbox \"\$@\"\n" >/usr/local/bin/pacman
      chmod 0755 /usr/local/bin/pacman
    fi
    printf "Server = https://geo.mirror.pkgbuild.com/\$repo/os/\$arch\n" >/etc/pacman.d/mirrorlist
    for attempt in 1 2 3; do
      pacman -Syu --noconfirm --needed \
        bash coreutils diffutils findutils gawk grep sed util-linux procps-ng \
        git perl jq ripgrep python python-gobject nodejs npm \
        libarchive lua imagemagick socat tmux libxkbcommon glib2 dbus \
        sudo inetutils xdg-utils openssh pam systemd qt6-declarative qt6-base qt6-svg ttf-dejavu pacman && break
      (( attempt < 3 )) || exit 1
      echo "pacman sync failed, attempt $attempt of 3" >&2
      sleep 10
    done
    # Tests expect a non-root owner user (root bypasses chmod-based guards).
    # Use the runner UID so /src stays writable without chowning host files.
    useradd -m -u 1001 -s /bin/bash tester
    mkdir -p /tmp/ci-home /run/user/1001
    chown tester:tester /tmp/ci-home /run/user/1001
    chmod 700 /run/user/1001
    systemd-machine-id-setup
    echo "en_US.UTF-8 UTF-8" >/etc/locale.gen
    locale-gen >/dev/null
    exec setpriv --reuid=1001 --regid=1001 --clear-groups \
      env HOME=/tmp/ci-home USER=tester PATH="/usr/local/bin:/usr/bin:/bin" "$@"
  ' _ "$@"
