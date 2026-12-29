# Pacman repository templates. Fristad ships x86_64 only: default/pacman holds
# the pacman.conf and mirrorlist for every channel, copied into place whole.
# Sourcing this file only defines functions; it never changes the system.

# The directory holding x86's pacman-<channel>.conf and mirrorlist-<channel>.
# A channel without both files isn't offered.
omarchy_pacman_templates() {
  case ${1:-} in
    x86 | generic) echo "$OMARCHY_PATH/default/pacman" ;;
    *)
      echo "Error: Unknown platform '${1:-}'." >&2
      return 1
      ;;
  esac
}

omarchy_pacman_default_channel() {
  case ${1:-} in
    x86 | generic) echo stable ;;
    *)
      echo "Error: Unknown platform '${1:-}'." >&2
      return 1
      ;;
  esac
}
