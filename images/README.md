# Fristad bootc images

The monorepo image track: `variants.json` is the single matrix authority (fristad / fristad-nvidia / fristad-gaming / fristad-nvidia-gaming, each `:stable` and `:testing`, beside `common`), `Containerfile` builds every variant from the same package lists as the mutable track, and `green-criteria.json` plus `ratchets.json` define what "green" means before anything promotes to stable.

Build one variant locally with `podman build -f images/Containerfile --build-arg VARIANT=fristad-gaming --build-arg KERNEL=linux-cachyos .` from the repo root.

Publishing is gated off (`FRISTAD_BOOTC_PUBLISH`) until the first-publish decision; see `docs/bootc.md` for the full contract and blocked items.
