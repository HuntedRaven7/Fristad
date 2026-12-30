# Show server service status: sshd, Docker, fail2ban and opt-in Tailscale
server-status:
  @fristad-update-lock run bash {{justfile_directory()}}/scripts/server.sh status

# Follow server logs for sshd, Docker and fail2ban, e.g. `ujust server-logs -f`
server-logs *args:
  @fristad-update-lock run bash {{justfile_directory()}}/scripts/server.sh logs {{args}}

# Print the SSH tunnel command for reaching the Dokploy panel on localhost:3000
show-dokploy-tunnel:
  @fristad-update-lock run bash {{justfile_directory()}}/scripts/server.sh dokploy-tunnel

# Opt in to Tailscale: enable tailscaled, then join with `sudo tailscale up`
enable-tailscale:
  @fristad-update-lock run bash {{justfile_directory()}}/scripts/server.sh enable-tailscale

# Turn Tailscale back off and stop it starting at boot
disable-tailscale:
  @fristad-update-lock run bash {{justfile_directory()}}/scripts/server.sh disable-tailscale
