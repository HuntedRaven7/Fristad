echo "Switch NVIDIA machines on linux-fristad from DKMS to prebuilt NVIDIA modules"

# linux-fristad-nvidia-open ships the modules built with each kernel, so
# kernel updates no longer compile them. It only covers linux-fristad, so a
# machine with another kernel installed (1789325478 kept the previous one for
# recovery) stays on DKMS. One transaction with --ask 4 so pacman accepts
# replacing the conflicting nvidia-open-dkms in place.
if fristad-pkg-present nvidia-open-dkms linux-fristad &&
  [[ $(cat /usr/lib/modules/*/pkgbase 2>/dev/null | sort -u) == "linux-fristad" ]]; then
  if ! grep -qE '\[(integrity|confidentiality)\]' /sys/kernel/security/lockdown 2>/dev/null &&
    ! pacman -Qkk nvidia-open-dkms >/dev/null 2>&1; then
    echo "Keeping locally modified nvidia-open-dkms (Secure Boot lockdown is off)"
  else
    sudo pacman -S --noconfirm --ask 4 linux-fristad-nvidia-open
  fi
fi
