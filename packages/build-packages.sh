#!/bin/bash
# Build every packages/<pkg>/PKGBUILD into a local pacman repository.
# Runs as root inside the archlinux build stage of
# packages/Containerfile; makepkg itself runs as an unprivileged
# builder user. Usage: build-packages.sh [packages-dir] [repo-dir]
set -euo pipefail

packages_dir=${1:-/src/packages}
repo_dir=${2:-/repo}

# Intra-repo dependency order first, then the rest alphabetically.
order=(
  fristad-keyring fristad-settings fristad
  vkbasalt lib32-vkbasalt
  bootc bootupd brew-proxy chunkah disktree-bin geode homebrew
  lima paru qtengine tzupdate uupd voxtype xpadneo-dkms
)

mkdir -p "$repo_dir"
# multilib for lib32-*; local [fristad] repo first so intra-repo
# dependencies resolve from packages built earlier in this run.
sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' /etc/pacman.conf
cat >/tmp/fristad-repo.conf <<EOF
[fristad]
SigLevel = Never
Server = file://${repo_dir}
EOF
sed -i '/^\[core\]/e cat /tmp/fristad-repo.conf' /etc/pacman.conf
sed -i '/^\[options\]/a DisableSandbox' /etc/pacman.conf
sed -i '/^DownloadUser/d' /etc/pacman.conf
# Empty db so the first sync does not fail on the local repo.
repo-add "$repo_dir/fristad.db.tar.gz" >/dev/null
pacman -Syu --noconfirm --needed base-devel git sudo

id builder >/dev/null 2>&1 || useradd -m builder
echo 'builder ALL=(ALL) NOPASSWD: ALL' >/etc/sudoers.d/builder
chown -R builder:builder "$packages_dir" "$repo_dir"

for pkg in "${order[@]}"; do
  dir="$packages_dir/$pkg"
  [[ -f $dir/PKGBUILD ]] || { echo "missing recipe: $dir" >&2; exit 1; }
  echo "=== building $pkg"
  (cd "$dir" && sudo -u builder makepkg --syncdeps --noconfirm \
      --skippgpcheck --clean --cleanbuild)
  # shellcheck disable=SC2086
  cp "$dir"/*.pkg.tar.zst "$repo_dir/"
  repo-add "$repo_dir/fristad.db.tar.gz" "$repo_dir"/*.pkg.tar.zst
  pacman -Sy --noconfirm >/dev/null
done

echo "packages layer repo contents:"
ls -1 "$repo_dir"
