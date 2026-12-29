echo "Switch Xbox controller support on linux-fristad from xpadneo-dkms to the prebuilt, signed module"

# Under Secure Boot the kernel refuses the module xpadneo-dkms signs locally; linux-fristad-xpadneo carries the
# kernel build's own signature. Machines with any other kernel installed stay on DKMS.
fristad-pkg-present xpadneo-dkms linux-fristad || exit 0

# Kernels are the packages owning a modules.builtin; the tree kernel-modules-hook keeps for the running one has no owner.
kernels=$(pacman -Qqo /usr/lib/modules/*/modules.builtin 2>/dev/null | sort -u || true)
if [[ -z $kernels ]]; then
  echo "Waiting for the kernel package to finish installing"
  exit 75
fi
[[ $kernels == "linux-fristad" ]] || exit 0

# A kernel pinned with IgnorePkg never moves in step with the module package, which would then block updates; it stays on DKMS.
while read -r pattern; do
  case linux-fristad in $pattern) exit 0 ;; esac
done < <(LC_ALL=C pacman-conf IgnorePkg 2>/dev/null || true)

installed=$(pacman -Q linux-fristad | cut -d' ' -f2)
offered=$(pacman -Si linux-fristad-xpadneo 2>/dev/null | grep -o -m1 'linux-fristad=[^ ]*' || true)

if [[ $offered != "linux-fristad=$installed" ]] || ! pacman -Si xpadneo &>/dev/null; then
  echo "Waiting for linux-fristad-xpadneo $installed to reach this machine's packages"
  exit 75
fi

# Both packages conflict with xpadneo-dkms, so --ask 4 swaps it out in the same transaction and a driver stays installed.
sudo pacman -S --noconfirm --needed --ask 4 linux-fristad-xpadneo xpadneo

# Loads the signed module now where Secure Boot refused the DKMS one; after a kernel update it waits for the reboot.
sudo modprobe hid_xpadneo 2>/dev/null || true
