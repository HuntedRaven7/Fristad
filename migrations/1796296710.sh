echo "Install fristad-boot-secure for opt-in UEFI Secure Boot"

# fristad-boot-secure has no aarch64 build (install/fristad-x86_64-only.packages).
if fristad-hw-x86; then
  fristad-pkg-add fristad-boot-secure
fi
