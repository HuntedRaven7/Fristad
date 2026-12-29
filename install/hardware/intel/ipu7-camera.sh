# Install MIPI camera support for Intel IPU7 hardware

if grep -q "OVTI08F4" /sys/bus/acpi/devices/*/hid 2>/dev/null; then
  _ipu7_sole_linux_fristad() {
    local found=0 pkgbase
    fristad-hw-x86 && fristad-pkg-present linux-fristad || return 1
    for pkgbase in /usr/lib/modules/*/pkgbase; do
      [[ -f $pkgbase ]] || continue
      [[ $(<"$pkgbase") == "linux-fristad" ]] || return 1
      found=1
    done
    (( found ))
  }

  if _ipu7_sole_linux_fristad; then
    ipu7_pkg=linux-fristad-ipu7
    v4l2_pkg=linux-fristad-v4l2loopback
    fristad-pkg-present intel-ipu7-drivers-dkms && ipu7_pkg=intel-ipu7-drivers-dkms
    fristad-pkg-present v4l2loopback-dkms && v4l2_pkg=v4l2loopback-dkms
  else
    ipu7_pkg=intel-ipu7-drivers-dkms
    v4l2_pkg=v4l2loopback-dkms
  fi

  FRISTAD_PKG_DEFER=1 fristad-pkg-add "$ipu7_pkg" "$v4l2_pkg" intel-ipu7-camera

  if [[ -z ${FRISTAD_INSTALL_USER:-} ]]; then
    mkdir -p /var/lib/fristad/provisioning
    grep -qxF video /var/lib/fristad/provisioning/groups 2>/dev/null || echo video >>/var/lib/fristad/provisioning/groups
  fi
fi
