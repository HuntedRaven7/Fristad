#!/bin/bash

# Enable AND start the user systemd units we ship. Runs at first-run rather
# than at finalize-user time because the user manager isn't live during the
# ISO chroot — by first-run, the Hyprland/uwsm session is up and enabling with
# `--no-reload`, followed by a single `daemon-reload` and per-unit `start`,
# writes the .wants symlinks and starts the services in the first session
# without reloading the user manager once per unit. ConditionPath* in the unit
# files keep the enabled units inert on hardware they don't apply to.

set -euo pipefail

fristad-input-method configure --defaults || echo "Input method defaults deferred; run fristad setup input after login." >&2

# Enable one at a time without reloading on every call: given a list, systemctl
# enables none of it when it cannot find one unit, while 8 separate reloads
# stall the user manager during first-login startup.
units=(
  bt-agent.service
  owed.service
  fristad-recover-internal-monitor.service
  fristad-sleep-lock.service
  fristad-migrate-notify.service
  fristad-boot-notify.service
  fristad-fcitx5.service
  fristad-crash-watch.service
  fristad-clock-resync.timer
)

failed=0
enabled=()
for unit in "${units[@]}"; do
  if systemctl --user enable --no-reload "$unit"; then
    enabled+=("$unit")
  else
    failed=1
  fi
done

systemctl --user daemon-reload

# Start one at a time too: a multi-unit start runs as one systemd transaction,
# so one broken unit could stop the rest from starting.
for unit in "${enabled[@]}"; do
  systemctl --user start "$unit" || failed=1
done

# cliphist's text and image watchers are event-driven (wl-paste --watch) and
# run as a transient user service so they stop with the session and restart
# on failure. Existing clipboard history in the shell plugin stays untouched.
if fristad-cmd-present cliphist && ! systemctl --user is-active --quiet fristad-cliphist-watch.service; then
  systemd-run --user --unit=fristad-cliphist-watch \
    --property=Restart=on-failure --property=RestartSec=1 \
    "$FRISTAD_PATH/bin/fristad-clipboard-watch" || failed=1
fi

fristad-hook-install theme-set /usr/share/owe/10-owe-sync
exit "$failed"
