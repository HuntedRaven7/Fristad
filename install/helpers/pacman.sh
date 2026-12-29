# Pacman repository templates. Fristad's channels live only in Gems:
# default/pacman/pacman-<stable|testing>.conf selects the Gems channel, while
# default/pacman/mirrorlist is shared by both for public Arch mirrors.
# Sourcing this file only defines functions; it never changes the system.

# The directory holding the channel pacman configs and the shared mirrorlist.
omarchy_pacman_templates() {
  echo "$OMARCHY_PATH/default/pacman"
}

# The channel a machine takes when none is named: Gems stable.
omarchy_pacman_default_channel() {
  echo stable
}
