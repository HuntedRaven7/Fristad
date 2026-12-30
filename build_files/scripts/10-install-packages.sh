#!/bin/bash
# Install the package set for one bootc variant. Runs inside the image
# build; package lists are the single source shared with the mutable track.
set -euo pipefail

variant=${1:?usage: 10-install-packages.sh <variant> <channel>}
channel=${2:?usage: 10-install-packages.sh <variant> <channel>}

# Gems channel pacman config. The domain rename to edward.tarxz.zip is a
# pending PR; keep the URL that default/pacman/ currently ships.
install -Dm644 "default/pacman/pacman-${channel}.conf" /etc/pacman.conf
# Container builds cannot use pacman Landlock sandbox (alpm sync fails).
sed -i "/^\[options\]/a DisableSandbox" /etc/pacman.conf

read_list() {
  grep -Ev '^\s*(#|$)' "$1"
}

packages=()
add_list() {
  local pkg
  while IFS= read -r pkg; do packages+=("$pkg"); done < <(read_list "$1")
}

if [[ $variant == *server* ]]; then
  # Server variants (#84) skip the desktop package set entirely: bootc
  # substrate plus server.packages. flatpak is desktop substrate, so it
  # is filtered out of base.packages here rather than split into its own
  # list for one package.
  while IFS= read -r pkg; do
    [[ $pkg == "flatpak" ]] || packages+=("$pkg")
  done < <(read_list build_files/packages/base.packages)
  add_list build_files/packages/server.packages
else
  # Mutable list is shared, but bootc filters: Chrome is Flatpak-only
  # (settled) and yay is superseded by paru in base.packages.
  while IFS= read -r pkg; do
    [[ $pkg == "google-chrome" || $pkg == "yay" ]] || packages+=("$pkg")
  done < <(read_list install/fristad-base.packages)
  add_list build_files/packages/base.packages
  add_list build_files/packages/desktop.packages
fi
if [[ $variant == *nvidia* ]]; then
  while IFS= read -r pkg; do
    # 32-bit and Wayland EGL bits are desktop-only; a server GPU is for
    # containers, which reach it through nvidia-container-toolkit.
    if [[ $variant == *server* && ( $pkg == lib32-* || $pkg == "egl-wayland" ) ]]; then
      continue
    fi
    packages+=("$pkg")
  done < <(read_list build_files/packages/nvidia.packages)
  if [[ $variant == *server* ]]; then
    packages+=(nvidia-container-toolkit)
  fi
  # DKMS modules build at image-build time and need matching headers.
  if [[ $variant == *gaming* ]]; then
    packages+=(linux-cachyos-headers)
  else
    packages+=(linux-headers)
  fi
fi
if [[ $variant == *gaming* ]]; then
  add_list build_files/packages/gaming.packages
fi

mapfile -t packages < <(printf "%s\n" "${packages[@]}" | sort -u)
pacman -Syu --noconfirm --needed "${packages[@]}"
pacman -Scc --noconfirm
