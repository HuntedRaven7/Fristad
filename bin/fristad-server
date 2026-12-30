#!/bin/bash

# fristad:summary=Server image helpers: service status, logs, Dokploy tunnel, opt-in Tailscale
# fristad:args=<status|logs|dokploy-tunnel|enable-tailscale|disable-tailscale> [args...]
# fristad:hidden=true

set -euo pipefail

# Implementation behind ujust.d/server.just (#84, docs/server.md). Hidden
# from the command catalogue: the ujust recipes are the user surface, and
# these only make sense on the fristad-server images.

usage() {
  echo "Usage: fristad-server <status|logs|dokploy-tunnel|enable-tailscale|disable-tailscale> [args...]" >&2
}

command=${1:-}
if (( $# > 0 )); then
  shift
fi

case $command in
  status)
    # tailscaled is opt-in, so it is expected to be inactive until
    # `ujust enable-tailscale`; status as a whole must not fail on it.
    systemctl --no-pager status sshd.service docker.service fail2ban.service tailscaled.service || true
    ;;
  logs)
    sudo journalctl -u sshd.service -u docker.service -u fail2ban.service "$@"
    ;;
  dokploy-tunnel)
    # The Dokploy panel binds on the server and is never exposed
    # directly; print the tunnel command to run on the operator's
    # machine instead of opening anything here.
    echo "Run this on your own machine, then open http://localhost:3000 :"
    echo "  ssh -L 3000:localhost:3000 ${USER:-$(id -un)}@$(hostname)"
    ;;
  enable-tailscale)
    # Opt-in: the package ships in the server image but tailscaled is
    # not enabled by preset and nothing joins a tailnet on first boot.
    sudo systemctl enable --now tailscaled.service
    echo "Tailscale is running but not joined. Authenticate with:"
    echo "  sudo tailscale up"
    ;;
  disable-tailscale)
    sudo systemctl disable --now tailscaled.service
    ;;
  *)
    usage
    exit 2
    ;;
esac
