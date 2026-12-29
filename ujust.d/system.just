# Run pending per-user Fristad migrations
migrate:
  @fristad-migrate

# Create a bootable pre-update Snapper snapshot
snapshot-create:
  @fristad-snapshot create

# List bootable Snapper snapshots
snapshots:
  @fristad-snapshot list

# Restore a Snapper snapshot
snapshot-restore *args:
  @fristad-snapshot restore {{args}}
