#!/bin/bash
# Desktop contract: a session that starts is not a desktop.
#
# Checks that the pieces a user actually touches are present and wired:
# compositor session, shell/bar, xdg-desktop-portal (with the Hyprland
# backend), secret service / keyring, file manager, and gvfs. Adapted
# from the tunaOS desktop-contract pattern for Fristad's Hyprland +
# Quickshell desktop. See docs/bootc-testing.md.
#
# Modes:
#   desktop-contract.sh                  runtime checks in a live session
#   desktop-contract.sh --build-root DIR checks against an image rootfs
#   desktop-contract.sh --serial-log F   assert markers in a VM serial log
#
# Every check prints a serial-friendly marker line:
#   FRISTAD_DESKTOP_CONTRACT_CHECK <name> ok|fail
# and the run ends with exactly one verdict marker:
#   FRISTAD_DESKTOP_CONTRACT_OK
#   FRISTAD_DESKTOP_CONTRACT_FAIL <name> [<name>...]
# The e2e harness boots the image (bcvk/QEMU), runs this in the guest or
# via a oneshot unit writing to the serial console, and asserts the OK
# marker host-side with --serial-log. Exit 0 only when the contract holds.

set -u

failures=()

report() {
  local name=$1
  local result=$2
  echo "FRISTAD_DESKTOP_CONTRACT_CHECK $name $result"
  if [[ $result == "fail" ]]; then
    failures+=("$name")
  fi
}

# check_file NAME PATH... -- ok when any path exists (build-root mode).
check_file() {
  local name=$1
  shift
  local path
  for path in "$@"; do
    if [[ -e $path ]]; then
      report "$name" "ok"
      return
    fi
  done
  report "$name" "fail"
}

# check_command NAME COMMAND... -- ok when any command is on PATH.
check_command() {
  local name=$1
  shift
  local cmd
  for cmd in "$@"; do
    if command -v "$cmd" >/dev/null 2>&1; then
      report "$name" "ok"
      return
    fi
  done
  report "$name" "fail"
}

build_root_checks() {
  local root=$1
  check_file "session" "$root/usr/bin/Hyprland" "$root/usr/bin/hyprland"
  check_file "shell" "$root/usr/bin/quickshell" "$root/usr/bin/qs"
  check_file "portal" \
    "$root/usr/lib/xdg-desktop-portal" \
    "$root/usr/libexec/xdg-desktop-portal" \
    "$root/usr/share/dbus-1/services/org.freedesktop.portal.Desktop.service"
  check_file "portal-backend" \
    "$root/usr/lib/xdg-desktop-portal-hyprland" \
    "$root/usr/libexec/xdg-desktop-portal-hyprland" \
    "$root/usr/share/xdg-desktop-portal/portals/hyprland.portal"
  check_file "keyring" \
    "$root/usr/bin/gnome-keyring-daemon" \
    "$root/usr/share/dbus-1/services/org.freedesktop.secrets.service"
  check_file "file-manager" \
    "$root/usr/bin/nautilus" \
    "$root/usr/share/applications/org.gnome.Nautilus.desktop"
  check_file "gvfs" \
    "$root/usr/lib/gvfs/gvfsd" \
    "$root/usr/libexec/gvfsd" \
    "$root/usr/share/gvfs/mounts/trash.mount"
}

runtime_checks() {
  check_command "session" Hyprland hyprland
  check_command "shell" quickshell qs
  # The portal binary is often not on PATH; the D-Bus service file is the
  # wiring that matters, so accept either.
  if command -v xdg-desktop-portal >/dev/null 2>&1 || [[ -e /usr/share/dbus-1/services/org.freedesktop.portal.Desktop.service ]]; then
    report "portal" "ok"
  else
    report "portal" "fail"
  fi
  check_file "portal-backend" \
    /usr/lib/xdg-desktop-portal-hyprland \
    /usr/libexec/xdg-desktop-portal-hyprland \
    /usr/share/xdg-desktop-portal/portals/hyprland.portal
  check_command "keyring" gnome-keyring-daemon
  check_command "file-manager" nautilus
  check_file "gvfs" \
    /usr/lib/gvfs/gvfsd \
    /usr/libexec/gvfsd \
    /usr/share/gvfs/mounts/trash.mount
  # A running session is stronger evidence than installed binaries, but
  # only when a session bus is actually reachable (VM e2e, not build).
  if [[ -n ${DBUS_SESSION_BUS_ADDRESS:-} ]] && command -v busctl >/dev/null 2>&1; then
    if busctl --user status org.freedesktop.portal.Desktop >/dev/null 2>&1; then
      report "portal-service" "ok"
    else
      report "portal-service" "fail"
    fi
    if busctl --user status org.freedesktop.secrets >/dev/null 2>&1; then
      report "keyring-service" "ok"
    else
      report "keyring-service" "fail"
    fi
  fi
}

serial_log_checks() {
  local log=$1
  if [[ ! -f $log ]]; then
    echo "desktop-contract: serial log not found: $log" >&2
    return 2
  fi
  # The last verdict marker wins: a guest may retry the contract unit,
  # and an early FAIL followed by OK is a pass, never the reverse.
  local verdict=""
  local line
  while IFS= read -r line || [[ -n $line ]]; do
    case $line in
      *FRISTAD_DESKTOP_CONTRACT_OK*)
        verdict="ok"
        ;;
      *FRISTAD_DESKTOP_CONTRACT_FAIL*)
        verdict="fail"
        ;;
    esac
  done <"$log"
  if [[ $verdict == "ok" ]]; then
    report "serial-marker" "ok"
  else
    report "serial-marker" "fail"
  fi
}

main() {
  local mode="runtime"
  local target=""
  while (( $# > 0 )); do
    case $1 in
      --build-root)
        mode="build-root"
        target=${2:-}
        shift 2
        ;;
      --serial-log)
        mode="serial-log"
        target=${2:-}
        shift 2
        ;;
      --runtime)
        mode="runtime"
        shift
        ;;
      -h|--help)
        sed -n '2,30p' "$0"
        return 0
        ;;
      *)
        echo "desktop-contract: unknown argument: $1" >&2
        return 2
        ;;
    esac
  done

  if [[ $mode == "build-root" ]]; then
    if [[ -z $target || ! -d $target ]]; then
      echo "desktop-contract: --build-root needs an existing directory" >&2
      return 2
    else
      build_root_checks "$target"
    fi
  elif [[ $mode == "serial-log" ]]; then
    if [[ -z $target ]]; then
      echo "desktop-contract: --serial-log needs a file" >&2
      return 2
    else
      serial_log_checks "$target" || return $?
    fi
  else
    runtime_checks
  fi

  if (( ${#failures[@]} == 0 )); then
    echo "FRISTAD_DESKTOP_CONTRACT_OK"
    return 0
  else
    echo "FRISTAD_DESKTOP_CONTRACT_FAIL ${failures[*]}"
    return 1
  fi
}

main "$@"
