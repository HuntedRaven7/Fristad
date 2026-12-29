# Snapdragon cameras run through libcamera, which apps reach through
# PipeWire's libcamera backend.

if fristad-hw-aarch64-qualcomm; then
  fristad-pkg-add pipewire-libcamera
fi
