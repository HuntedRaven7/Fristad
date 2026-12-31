#!/bin/bash
# Build every packages/<pkg>/PKGBUILD into a local pacman repository.
# Runs as root inside the builder image (builder/Containerfile, pinned
# in builder/image-pin) via packages/Containerfile; makepkg itself
# runs as an unprivileged builder user. Also works on plain
# archlinux, installing the toolchain itself. Writes
# <repo-dir>/manifest.json listing the built package filenames.
# Usage: build-packages.sh [packages-dir] [repo-dir]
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
# dependencies resolve from packages built earlier in this run. The
# builder image already carries multilib/DisableSandbox/the builder
# user, so every edit here is guarded to stay idempotent on top of it.
sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' /etc/pacman.conf
if ! grep -q '^\[fristad\]' /etc/pacman.conf; then
  cat >/tmp/fristad-repo.conf <<EOF
[fristad]
SigLevel = Never
Server = file://${repo_dir}
EOF
  sed -i '/^\[core\]/e cat /tmp/fristad-repo.conf' /etc/pacman.conf
fi
grep -q '^DisableSandbox' /etc/pacman.conf \
  || sed -i '/^\[options\]/a DisableSandbox' /etc/pacman.conf
sed -i '/^DownloadUser/d' /etc/pacman.conf
# Empty db so the first sync does not fail on the local repo.
repo-add "$repo_dir/fristad.db.tar.gz" >/dev/null
if command -v makepkg >/dev/null && command -v git >/dev/null \
    && command -v sudo >/dev/null && command -v gcc >/dev/null \
    && command -v fakeroot >/dev/null; then
  # Builder image: toolchain already present. Sync only — a -Syu here
  # would upgrade past the pinned Arch snapshot the builder exists to
  # hold still.
  pacman -Sy --noconfirm
else
  pacman -Syu --noconfirm --needed base-devel git sudo
fi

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

# Manifest of built package filenames, shipped in the metadata layer
# of the packages image next to the pacman db so a checker can list
# the package set without pulling the payload layer. Generated with
# printf only (no jq/python dependency in the builder); filenames are
# JSON-escaped for backslash and quote.
{
  printf '{\n  "packages": ['
  first=1
  for pkg_file in "$repo_dir"/*.pkg.tar.zst; do
    [[ -e $pkg_file ]] || continue
    pkg_name=${pkg_file##*/}
    pkg_name=${pkg_name//\\/\\\\}
    pkg_name=${pkg_name//\"/\\\"}
    if (( first )); then
      first=0
    else
      printf ','
    fi
    printf '\n    "%s"' "$pkg_name"
  done
  printf '\n  ]\n}\n'
} >"$repo_dir/manifest.json"

echo "packages layer repo contents:"
ls -1 "$repo_dir"
