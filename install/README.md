# install/ — bootc-only note

Fristad is bootc-only (ADR-0008). This tree is no longer a mutable
install path: `fristad-base.packages` remains the desktop package
list consumed by the bootc image build
(`build_files/scripts/10-install-packages.sh`), and the remaining
helpers are first-boot/provisioning pieces the image ships. Do not
add a pacman-based install flow here; the setup TUI switches bootc
images only. Files that are purely mutable-track history are stubbed
in docs and await deletion in a real git commit (snapshot pushes
cannot delete).
