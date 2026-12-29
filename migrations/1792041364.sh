echo "Install Gliff on aarch64, now that Fristad's repositories build it there"

if fristad-hw-aarch64; then
  fristad-pkg-add gliff
fi
