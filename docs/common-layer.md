# The common layer

`common/Containerfile` builds a `FROM scratch` OCI image that holds Fristad's configs and defaults as a filesystem tree and nothing else: no packages, no `RUN`. It follows the delivery method of projectbluefin/common (a scratch layer copied into the system at build time), not its repo layout. Repo trees stay where they are; the Containerfile maps them to their installed paths.

Why: the mutable Arch install and the bootc image (#60) must not drift. Both take their configuration from the same files, so the move to bootc is a packaging change, not a config rewrite. Package installation stays in the image build and in Gems (#6); pacman builds the system, brew is for the user (#58).

## What goes where

The mapping follows "Build-time map" in [file-layout.md](file-layout.md).

| Repo | In the layer |
| --- | --- |
| `bin/` | `/usr/bin/` and `/usr/share/fristad/bin/` (scripts call `$FRISTAD_PATH/bin/...`; a scratch layer cannot hold symlinks, so both carry a copy) |
| `default/`, `config/`, `install/`, `migrations/`, `shell/`, `themes/`, `icons/`, `applications/` | `/usr/share/fristad/<tree>/` |
| `config/`, `applications/*.desktop`, `default/bashrc` | `/etc/skel/.config/`, `/etc/skel/.local/share/applications/`, `/etc/skel/.bashrc` |
| `etc/` (profile.d, mise, sysctl, ...) | `/etc/` |
| `default/systemd/{system,user}/` | `/usr/lib/systemd/{system,user}/` |
| `justfile`, `ujust.d/` | `/usr/share/fristad/ujust/` |
| `system_files/` | `/` (overlay, copied last) |

`system_files/` holds what has no other home in the repo:

- `usr/share/fristad/homebrew/*.Brewfile` and `installer.pin`: the Brewfile bundles and the pinned Homebrew installer ([user-layer.md](user-layer.md)).
- `usr/share/fristad/mise/setup-dev.tools`: the toolchain `ujust setup-dev` installs.
- `usr/share/flatpak/preinstall.d/fristad.preinstall`: Flatpak preinstall declarations for a bootc image. Mutable Arch still installs the same three apps from `install/user/first-run/flatpak-preinstalls.sh` and updates them in `bin/fristad-update-flatpaks`; `test/shell.d/common-layer-test.sh` fails when the three lists differ.

Package lists stay in `install/*.packages` (they ship in the layer at `/usr/share/fristad/install/`). The setup TUI (#57), Gems and the bootc image build all read those files and the `system_files/` tree; none keeps its own copy. Not mapped yet: `applications/icons/` into hicolor, `/usr/share/fristad/etc-overrides`, and the other `default/` install targets in file-layout.md that need a rename or symlink. The mutable path still gets those from the `fristad-settings` package.

## Build and publish

Build from the repository root: `podman build -f common/Containerfile -t common .`.

`.github/workflows/common-layer.yml`:

- Pull requests build only.
- A push to `main` publishes `ghcr.io/huntedraven7/common:testing` (and `:sha-<commit>`), continuously, and signs the digest.
- A CalVer tag (`YYYY.MM`, `.github/RELEASE.md`) promotes `:stable`: it verifies the tested `:sha-<commit>` image against `common/cosign.pub`, then copies that exact digest to `:stable` and `:<tag>`. Stable is never rebuilt, so it is byte for byte what ran as testing. A tag on a commit that never built as testing fails.

### Signing key handling

Images are signed with a cosign key pair that the owner holds, as with the Gems signing key; CI never generates it:

1. Run `cosign generate-key-pair` on an owner-controlled machine.
2. Store `cosign.key` as the repository secret `COSIGN_PRIVATE_KEY` and its passphrase as `COSIGN_PASSWORD`. Keep an offline copy. The private key never goes in the repo, a PR or a log.
3. Commit `cosign.pub` as `common/cosign.pub`. Consumers verify with `cosign verify --key common/cosign.pub ghcr.io/huntedraven7/common:stable`.
4. Rotation: publish the new `cosign.pub`, sign new builds with the new key, and keep the old public key in the repo for one stable cycle so older images still verify.

Until the secrets and `cosign.pub` exist, `:testing` is published unsigned with a workflow warning and `:stable` cannot be promoted. This is deliberately conservative: the workflow does not invent a key. The Gems key (`652ACCB51DC2BF37158B7E350ECBDB17AEE9F8E7`) is an OpenPGP key and cannot sign OCI images with cosign; "aligned" here means the same custody rules (owner-held, secret in CI, public key in the repo).

## Migration path to bootc

Today: mutable Arch. `fristad` and `fristad-settings` packages from Gems install these trees; `ujust update` runs pacman, Flatpak, AUR, mise and brew.

Bootc image (#60): the image build installs packages (pacman in CI, bootc and uupd from Gems, no AUR) and then layers the config:

```dockerfile
COPY --from=ghcr.io/huntedraven7/common:stable / /
```

- The image build reads `/usr/share/fristad/install/*.packages` from that layer for its package set.
- Flatpak reads `/usr/share/flatpak/preinstall.d/fristad.preinstall`.
- `ujust` reads `/usr/share/fristad/ujust/`; on bootc `ujust update` maps to `bootc upgrade`/uupd and still runs `fristad-update-brew` and `fristad-update-mise` for the user layer.
- Brew prefix `/home/linuxbrew/.linuxbrew` is the same on both: `/home` is `/var/home` on bootc, so brew, mise and Flatpak survive a rebase while pacman-installed packages do not.
- Pin images by digest in the bootc Containerfile and verify them with `cosign verify` before copying.
