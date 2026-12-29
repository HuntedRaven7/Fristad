# Display power management on the ASUS Zenbook A14 X2 (UX3407NA, Snapdragon X2 Elite / Glymur).

limine_config_dir=${FRISTAD_ZENBOOK_A14_UX3407NA_LIMINE_CONFIG_DIR:-/etc/limine-entry-tool.d}

if fristad-hw-aarch64-qualcomm && fristad-hw-match-device-tree asus,zenbook-a14-ux3407na; then
  # Enable Panel Self Refresh (msm.psr_enabled=1) on the Samsung ATNA40CT06-0
  # 60 Hz OLED panel (DPCD 0x70 = 0x03, PSR2) so ae01000.display-controller
  # suspends on static screens.
  FRISTAD_BOOT_LIMINE_DROPINS=$limine_config_dir fristad-boot-cmdline set zenbook-a14-ux3407na msm.psr_enabled=1
fi
