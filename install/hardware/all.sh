run_logged "$FRISTAD_INSTALL/hardware/xbox-controllers.sh"
run_logged "$FRISTAD_INSTALL/hardware/low-memory.sh"

run_logged "$FRISTAD_INSTALL/hardware/network.sh"
run_logged "$FRISTAD_INSTALL/hardware/set-wireless-regdom.sh"
run_logged "$FRISTAD_INSTALL/hardware/fix-ath12k-board-data.sh"
run_logged "$FRISTAD_INSTALL/hardware/fix-fkeys.sh"
run_logged "$FRISTAD_INSTALL/hardware/fix-synaptic-touchpad.sh"
run_logged "$FRISTAD_INSTALL/hardware/bluetooth-privacy.sh"
run_logged "$FRISTAD_INSTALL/hardware/bluetooth.sh"
run_logged "$FRISTAD_INSTALL/hardware/fix-mt7925-bluetooth.sh"
run_logged "$FRISTAD_INSTALL/hardware/nvidia.sh"
run_logged "$FRISTAD_INSTALL/hardware/vulkan.sh"
run_logged "$FRISTAD_INSTALL/hardware/amd/rocm.sh"

run_logged "$FRISTAD_INSTALL/hardware/intel/video-acceleration.sh"
run_logged "$FRISTAD_INSTALL/hardware/intel/lpmd.sh"
run_logged "$FRISTAD_INSTALL/hardware/intel/thermald.sh"
run_logged "$FRISTAD_INSTALL/hardware/intel/ipu7-camera.sh"
run_logged "$FRISTAD_INSTALL/hardware/intel/fred.sh"
run_logged "$FRISTAD_INSTALL/hardware/intel/sof-firmware.sh"

run_logged "$FRISTAD_INSTALL/hardware/fix-elgato-camlink-4k.sh"
run_logged "$FRISTAD_INSTALL/hardware/gpu-memory.sh"
run_logged "$FRISTAD_INSTALL/hardware/fix-bcm43xx.sh"
run_logged "$FRISTAD_INSTALL/hardware/speaker-tuning.sh"

# Detect the machine's vendor/model profile and apply its fixups (idempotent).
# On an image build this leaf is queued with the rest and runs on first boot,
# so profile detection happens on the target machine rather than the builder.
run_logged "$FRISTAD_INSTALL/hardware/profile.sh"

run_logged "$FRISTAD_INSTALL/hardware/platform-setup.sh"
