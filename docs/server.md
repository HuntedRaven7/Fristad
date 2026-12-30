# Fristad server images

The server pair from #84: `ghcr.io/huntedraven7/fristad-server` and `ghcr.io/huntedraven7/fristad-server-nvidia`, each on the `:stable` and `:testing` channels beside the desktop 2x2 (see [bootc.md](bootc.md) and `images/variants.json`, the matrix authority). Both use the stock Arch `linux` kernel — the CachyOS kernel is a gaming-variant choice and a server is never a gaming variant (`server: true, gaming: false` in the matrix, enforced by `test/bootc/validate-variants.py`). Publishing is gated off with the rest of the image track until the first-publish decision; treat the names as the contract, not as downloadable releases.

A server image is the bootc substrate plus `build_files/packages/server.packages`. It does not read the desktop package list (`install/fristad-base.packages`), so there is no Hyprland, no greeter, no browser and no Flatpak. It still consumes the common config layer channel-matched like every variant, so the `ujust` catalogue, Brewfiles and Fristad config tree are present; trimming desktop-only config out of common for server images is a follow-up, not something this slice silently does. The server-only config (key-only sshd drop-in, Docker daemon log rotation, fail2ban jail, service preset) is staged under `system_files/usr/share/fristad/server/overlay/` and copied into place at build time only for server variants, so desktop images never inherit it.

## What runs

- **sshd, key-only.** `PasswordAuthentication no`, `KbdInteractiveAuthentication no`, `PermitRootLogin no`, publickey only. Authorize your key before first boot or through the installer's owner provisioning; there is no password fallback to rescue a locked-out box, by design. Local TCP forwarding stays enabled because the Dokploy panel is reached through an SSH tunnel (below); agent and X11 forwarding are off.
- **Docker, rootful.** The daemon runs as root and its socket stays root-owned, matching the desktop posture in `install/config/docker.sh`: the operator reaches Docker through `sudo`, and nobody is added to the `docker` group (group membership is passwordless root). Container logs rotate at 10 MB × 3 files per container (`/etc/docker/daemon.json` in the overlay) so a chatty container cannot fill the disk.
- **fail2ban** with an sshd jail (systemd backend, 5 retries in 10 minutes earns a 1-hour ban). Key-only auth already makes password guessing useless; this keeps the noise and journal volume down.
- **chrony** for time, plus `smartmontools` and `nftables` as headless basics.
- **Tailscale, opt-in.** The package is installed but `tailscaled` is not enabled by preset and nothing joins a tailnet on first boot. `ujust enable-tailscale` enables the daemon; joining is still an explicit `sudo tailscale up` with your own auth. `ujust disable-tailscale` turns it back off.
- **NVIDIA variant only:** the driver stack plus `nvidia-container-toolkit`, so containers can request the GPU. The 32-bit and Wayland EGL packages from the desktop NVIDIA list are filtered out; a server GPU serves containers, not a compositor.

## The agent runs in a container, only

The agent workload on a Fristad server runs inside a container, never as a host process and never with host control. Concretely, as the default this slice ships for Edward's veto:

- The agent container gets its workspace and its own state as mounts, and nothing else from the host filesystem.
- **No Docker socket.** The agent container is never given `/var/run/docker.sock` (or a TCP equivalent): socket access is root on the host, which would erase the container boundary entirely. If the agent needs to build or run containers, that is a separate, explicitly approved design (for example a rootless daemon inside its own container), not a socket bind-mount.
- No `--privileged`, no host network namespace, no host PID namespace.
- The operator — a human over SSH — is the only one who talks to the rootful daemon, via `sudo docker …` or Dokploy.

## Dokploy panel via tunnel

Dokploy is not preinstalled; the operator installs it on the rootful Docker daemon when they want it. Its panel (port 3000) is not exposed to the network: reach it through an SSH tunnel from your own machine — `ujust show-dokploy-tunnel` prints the exact command (`ssh -L 3000:localhost:3000 <you>@<server>`, then open `http://localhost:3000`). If Tailscale is opted into, the tailnet is the other acceptable path to the panel. Publishing the panel port through the firewall or a reverse proxy is an operator decision this image does not make for you.

## User layer: brew

Homebrew is the user layer on the server exactly as on the desktop ([user-layer.md](user-layer.md)): opt-in per user with `ujust setup-brew`, prefix `/home/linuxbrew/.linuxbrew`, core formulae and bottles only, never shadowing system tools. Nothing installs brew on its own, and brew is for the operator's CLI tools — system services come from the image, workloads from containers.

## No inference stack

The server image ships no model inference runtime, no model weights and no GPU serving stack. The NVIDIA variant makes the GPU available to containers; what runs on it is the operator's workload choice, deployed as containers (Dokploy or plain Compose), not baked into the OS image.

## Updating and operating

- `ujust update-all` / `bootc upgrade` for the OS image, same as the desktop track; rollback is the previous deployment.
- `ujust server-status` — sshd, Docker, fail2ban and Tailscale service state.
- `ujust server-logs -f` — journal for sshd, Docker and fail2ban.
- `ujust show-dokploy-tunnel`, `ujust enable-tailscale`, `ujust disable-tailscale` as above.

## Open defaults awaiting veto

These are defensible defaults chosen to land #84, each reversible in one place; Edward can veto any of them:

1. **Rootful Docker, no socket to the agent** (above). The alternative — rootless Docker as the system runtime — complicates Dokploy, which expects a rootful daemon.
2. **Tailscale installed but not enabled.** The alternative is not shipping the package at all and installing on opt-in, but a bootc image cannot pacman-install at runtime, so shipping-but-disabled is what makes opt-in possible.
3. **fail2ban enabled by default** with the jail above, rather than opt-in.
4. **`PermitRootLogin no`** rather than `prohibit-password`: root SSH is closed entirely, operator account plus sudo only.
5. **Dokploy not preinstalled** and its panel tunnel-only; the image provides Docker, not a PaaS.
6. **No inference stack** in the image, including on the NVIDIA variant.
7. **Common layer consumed whole**, desktop config included, until a server-trimmed common is designed.
