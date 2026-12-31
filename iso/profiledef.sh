#!/bin/bash
# Fristad live installer ISO (archiso profile). The bootc image(s) are
# embedded offline under airootfs/opt/fristad/images by iso/build-iso.sh;
# the Go installer TUI (setup/) runs on tty1 as root.
iso_name="fristad"
iso_label="FRISTAD_INSTALLER"
iso_publisher="Fristad <https://edward.tarxz.zip/fristad>"
iso_application="Fristad live installer"
iso_version="$(date +%Y.%m.%d)"
install_dir="fristad"
buildmodes=('iso')
bootmodes=('uefi.systemd-boot')
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '19')
file_permissions=(
  ["/root/.bash_profile"]="0:0:755"
  ["/usr/local/bin/fristad-installer"]="0:0:755"
)
