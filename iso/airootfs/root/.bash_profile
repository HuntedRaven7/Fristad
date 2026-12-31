#!/bin/bash
# Live installer: run the TUI on tty1; dropping to a shell stays possible
# on other TTYs for debugging (root, no password in the live image).
if [[ $(tty) == "/dev/tty1" ]]; then
  /usr/local/bin/fristad-installer
  echo "Installer exited. Run fristad-installer to retry, or systemctl reboot."
fi
