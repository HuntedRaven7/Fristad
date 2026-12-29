# Install OpenRazer on Razer laptops so the keyboard lighting follows the theme.

if fristad-hw-razer; then
  # --ask 4 lets pacman replace a hand-installed openrazer-driver-dkms, which conflicts.
  if fristad-pkg-present openrazer-driver-dkms; then
    pacman -S --noconfirm --needed --ask 4 linux-fristad-openrazer openrazer-driver
  else
    FRISTAD_PKG_DEFER=1 fristad-pkg-add linux-fristad-openrazer openrazer-driver
  fi

  # Only the openrazer group may write the lighting controls. Create the system
  # group up front when openrazer-driver is deferred so usermod does not need a
  # separate post-flush queue; systemd-sysusers is a no-op once it exists.
  if [[ -n ${FRISTAD_INSTALL_USER:-} ]]; then
    groupadd -rf openrazer
    usermod -aG openrazer "$FRISTAD_INSTALL_USER"
  else
    mkdir -p /var/lib/fristad/provisioning
    grep -qxF openrazer /var/lib/fristad/provisioning/groups 2>/dev/null || echo openrazer >>/var/lib/fristad/provisioning/groups
  fi
fi
