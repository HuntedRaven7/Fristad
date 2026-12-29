echo "Let Chromium use the cameras of Snapdragon laptops through PipeWire"

if fristad-hw-aarch64-qualcomm; then
  source "$FRISTAD_PATH/install/hardware/qualcomm/camera.sh"
  fristad-install-camera

  echo "Log out and back in to load the PipeWire camera backend."
fi
