#!/bin/bash
# Install the package set for one bootc variant. Runs inside the image
# build; package lists are the single source shared with the mutable track.
set -euo pipefail

variant=${1:?usage: 10-install-packages.sh <variant> <channel>}
channel=${2:?usage: 10-install-packages.sh <variant> <channel>}

# Gems channel pacman config. The domain rename to edward.tarxz.zip is a
# pending PR; keep the URL that default/pacman/ currently ships.
install -Dm644 "default/pacman/pacman-${channel}.conf" /etc/pacman.conf

read_list() {
  grep -Ev '^\s*(#|$)' "$1"
}

packages=()
while IFS= read -r pkg; do packages+=("$pkg"); done < <(read_list install/fristad-base.packages)
while IFS= read -r pkg; do packages+=("$pkg"); done < <(read_list build_files/packages/base.packages)
if [[ $variant == *nvidia* ]]; then
  while IFS= read -r pkg; do packages+=("$pkg"); done < <(read_list build_files/packages/nvidia.packages)
fi
if [[ $variant == *gaming* ]]; then
  while IFS= read -r pkg; do packages+=("$pkg"); done < <(read_list build_files/packages/gaming.packages)
fi

pacman -Syu --noconfirm --needed "${packages[@]}"
pacman -Scc --noconfirm
