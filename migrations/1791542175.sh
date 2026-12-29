echo "Install Gliff, the Hyprland remote desktop over SSH"

# Gliff has no aarch64 build (install/fristad-x86_64-only.packages).
if fristad-hw-x86; then
  fristad-pkg-add gliff
fi
