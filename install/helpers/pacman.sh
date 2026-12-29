# Pacman repository templates. Fristad's channels live only in Gems:
# default/pacman/pacman-<stable|testing>.conf selects the Gems channel, while
# default/pacman/mirrorlist is shared by both for public Arch mirrors.
# Sourcing this file only defines functions; it never changes the system.

# The directory holding the channel pacman configs and the shared mirrorlist.
fristad_pacman_templates() {
  echo "$FRISTAD_PATH/default/pacman"
}

# The channel a machine takes when none is named: Gems stable.
fristad_pacman_default_channel() {
  echo stable
}
