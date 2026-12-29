echo "Install OpenRazer on Razer laptops so the keyboard lighting follows the theme"

fristad-hw-razer && fristad-pkg-present linux-fristad || exit 0

# The modules only install next to the kernel they were built with.
installed=$(pacman -Q linux-fristad | cut -d' ' -f2)
offered=$(pacman -Si linux-fristad-openrazer 2>/dev/null | grep -o 'linux-fristad=[^ ]*' || true)

if [[ $offered != "linux-fristad=$installed" ]] || ! pacman -Si openrazer-driver &>/dev/null; then
  echo "Waiting for linux-fristad-openrazer $installed to reach this machine's packages"
  exit 75
fi

sudo env PATH="$PATH" FRISTAD_PATH="$FRISTAD_PATH" FRISTAD_INSTALL_USER="$USER" bash -euo pipefail -c '
  source "$FRISTAD_PATH/install/hardware/razer.sh"
'

# Only lands now if this session already holds the group; otherwise at the first theme change after a reboot.
fristad-theme-set-keyboard-razer
