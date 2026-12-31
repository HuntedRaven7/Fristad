# Fristad server overlay (#84)

`overlay/` is a staged filesystem tree for the `fristad-server` and `fristad-server-nvidia` images. It lives under `/usr/share/fristad/server/` in every image (it rides the common layer like the rest of `system_files/`), and `images/Containerfile` copies it over `/` only when the variant being built is a server variant, so desktop images never get the key-only sshd drop-in, the Docker daemon config, the fail2ban jail, or the server service preset.

The operator-facing contract — agent container boundary, Dokploy panel via SSH tunnel, opt-in Tailscale, and the open defaults awaiting veto — is in `docs/server.md` in the repository.
