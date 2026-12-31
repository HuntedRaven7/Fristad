#!/bin/bash
# Install the package set for one bootc variant. Runs inside the image
# build (bootc-only, ADR-0008); Fristad-built packages resolve from
# the local packages-layer repo registered by stage 00.
set -euo pipefail

variant=${1:?usage: 10-install-packages.sh <variant> <channel>}
channel=${2:?usage: 10-install-packages.sh <variant> <channel>}

# Pacman config, mirrorlist, sysimage paths and the local
# packages-layer repo are stage 00 (00-setup.sh, run by the Containerfile before the
# kernel install); this stage only resolves and installs packages.
: "$channel"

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
  # Desktop list (install/fristad-base.packages, kept path), bootc filters: Chrome is Flatpak-only
  # (settled) and yay is superseded by paru in base.packages.
  while IFS= read -r pkg; do
    case $pkg in
      # Chrome is Flatpak-only and yay is superseded by paru (settled).
      google-chrome|yay) ;;
      # Arch renames: the list names are AUR/fork variants;
      # bootc takes the stock Arch packages (x86_64 image track).
      noto-fonts-cjk-vf) packages+=(noto-fonts-cjk) ;;
      ttf-jetbrains-mono-nerd-basic) packages+=(ttf-jetbrains-mono-nerd) ;;
      fristad-power-profiles-daemon) packages+=(power-profiles-daemon) ;;
      # neovim (already listed) provides nvim; no separate package.
      fristad-nvim) ;;
      # LocalSend is a Flatpak preinstall, herdr/pi/cliamp/playwright-cli brew preinstalls; ufw-docker is replaced by
      # nftables rules; fristad-screensaver ships in system_files/.
      localsend|ufw-docker|fristad-screensaver|herdr|pi-coding-agent|cliamp|playwright-cli|owe) ;;
      # Not in Arch or packages/ yet: AUR-only / fristad-only names that
      # need packages/ recipes before they can be baked into an image
      # (paru cannot run in an image build). Filtered here so the
      # image builds; tracked in docs/bootc.md "Package gaps".
      disktree-bin|\
      qtengine|tzupdate|asdcontrol|\
      fantasi|flowtunes|fristad-hyprland-titlebars|fristad-local-ai|\
      hyprland-preview-share-picker|superwhisper-bin) ;;
      *) packages+=("$pkg") ;;
    esac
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
