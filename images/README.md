# Fristad bootc images

The monorepo image track: `variants.json` is the single matrix authority (fristad / fristad-nvidia / fristad-gaming / fristad-nvidia-gaming plus fristad-server / fristad-server-nvidia (#84, `docs/server.md`), each `:stable` and `:testing`, beside `common`), `Containerfile` builds every variant from the same package lists as the mutable track, and `green-criteria.json` plus `ratchets.json` define what "green" means before anything promotes to stable.

Every variant consumes the common layer (#58): `Containerfile` copies `ghcr.io/huntedraven7/common:<channel>` — channel-matched, so `:testing` images get `common:testing` and `:stable` images get `common:stable` — into the image after packages install. Common is a scratch config tree, never run; see `docs/common-layer.md`. `common:testing` is published from `main`; `common:stable` exists only after a CalVer tag promotes a tested digest. Until then, `.github/scripts/bootc-build.sh` builds common locally from `common/Containerfile` at the same commit when the channel tag is not pullable, and says so in the build log — it never substitutes the other channel's layer.

Build one variant locally with `podman build -f images/Containerfile --build-arg VARIANT=fristad-gaming --build-arg KERNEL=linux-cachyos .` from the repo root. That defaults to `CHANNEL=testing` and `common:testing`; for a channel whose common tag is not published yet, build common first and pass it in: `podman build -f common/Containerfile -t localhost/fristad-common:stable .` then `--build-arg CHANNEL=stable --build-arg COMMON_IMAGE=localhost/fristad-common:stable`.

Publishing is gated off (`FRISTAD_BOOTC_PUBLISH`) until the first-publish decision; see `docs/bootc.md` for the full contract and blocked items.
