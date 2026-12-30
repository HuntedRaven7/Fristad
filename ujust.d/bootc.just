# Show the current bootc deployment, image and rollback target
bootc-status:
  fristad-boot-track status

# Switch variant/channel, e.g. `ujust bootc-switch fristad-nvidia-gaming testing`
bootc-switch variant="fristad" channel="stable":
  fristad-boot-track switch {{variant}} {{channel}}

# Update everything: uupd when present, else bootc+Flatpak, else mutable track
update-all:
  fristad-boot-track update-all

# Menu badge check: exit 0 = newer image ready, 1 = up to date, 2 = unknown
check-image-badge:
  fristad-boot-track badge
