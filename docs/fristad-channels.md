# Fristad channels and repository layout

Fristad has no Arch mirror of its own. Packages come from two independent sources, and the split is deliberate:

- **Arch packages** (`core`, `extra`, `multilib`) come from public Arch Linux mirrors, listed in `default/pacman/mirrorlist` and installed to `/etc/pacman.d/mirrorlist`.
- **Fristad packages** come from [Gems](https://github.com/HuntedRaven7/Gems), the signed pacman repository hosted at `https://edward.tarxz.zip/gems`.

There are no frozen Arch snapshots, no R2 mirror, and no Fristad-operated Arch mirror. The mirror question is settled: keep Arch rolling and operate only the Gems package repository. Gems builds only what Arch does not offer — `fristad`, `fristad-settings`, `fristad-keyring`, and the non-Arch packages listed in [`package-factory.md`](package-factory.md). Arch packages, including Hyprland, Quickshell, and the stock `linux` kernel, come from public Arch mirrors with no Fristad patch set in Gems.

## Channel layout

Channels exist **only in Gems**, with two of them:

| Channel | Gems pacman repo | Role |
| --- | --- | --- |
| `stable` | `https://edward.tarxz.zip/gems/arch/stable` | Default for installs; the tested Fristad packages. |
| `testing` | `https://edward.tarxz.zip/gems/arch/testing` | Opt-in; new Fristad packages land here first and are dogfooded before promotion. |

Each channel is a signed pacman database (`gems.db.tar.gz` plus its detached `.sig`) with the Gems signing key, key ID `652ACCB51DC2BF37158B7E350ECBDB17AEE9F8E7`, shipped by `fristad-keyring`. `pacman.conf` uses `SigLevel = Required DatabaseOptional`: the database signature is required, individual packages are unsigned. The repository section is `[gems]`, ahead of the Arch repositories, so Fristad's own builds win if a package name ever overlaps with Arch.

The settled layout is `/gems/arch/stable` and `/gems/arch/testing`, each a signed `gems.db.tar.gz` (plus its detached `.sig`) for x86_64. Gems' existing `/gems/arch` repository remains a stable alias so older `[gems]` entries keep resolving to stable; Fristad's templates and channel detection always name `/gems/arch/stable` or `/gems/arch/testing` explicitly. No `$arch` component is used because v1 is x86_64-only.

Template files in `default/pacman/`:

- `pacman-stable.conf` — `[gems]` on Gems `stable` plus `[core]`, `[extra]`, `[multilib]` via `/etc/pacman.d/mirrorlist`.
- `pacman-testing.conf` — identical except `[gems]` points at Gems `testing`.
- `mirrorlist` — shared by both channels: `https://geo.mirror.pkgbuild.com/$repo/os/$arch`, `https://mirror.rackspace.com/archlinux/$repo/os/$arch`, and `https://fastly.mirror.pkgbuild.com/$repo/os/$arch`, in order. Regenerate from <https://archlinux.org/mirrors/> or with `reflector` if a mirror is down.

The Arch mirrorlist has no channels because Arch itself has none here; switching channels changes only the `[gems]` server. `fristad-version-channel` reads that server and reports `stable` for both `/gems/arch/stable` and the `/gems/arch` alias, `testing` for `/gems/arch/testing`, and `unknown` otherwise. `fristad-apply-pacman` copies the channel's `pacman.conf` and the shared `mirrorlist` into place. There are no regional mirror fragments and no geo/region mirror code in the pacman path.

## Promotion and opting into testing

New Fristad packages build and sign into Gems `testing`. After dogfooding, promotion moves the **exact tested artifacts** — the `.pkg.tar.zst` files and their detached signatures — from `testing` to `stable`, then regenerates and signs the `stable` database. Nothing is rebuilt between channels, so what was tested in testing is byte-for-byte what stable ships.

Installs default to `stable`. Opting into `testing` is a channel switch (the user-facing `ujust` recipe is part of #9): `fristad-channel-set testing` writes `pacman-testing.conf` and the shared mirrorlist, refreshes the databases, and updates Fristad packages. Switching back to `stable` repeats the process with `pacman-stable.conf`. Downgrade caveat: `pacman -Syyuu` on a switch back to `stable` will replace testing builds with stable builds even when the stable version number is lower; Fristad packages are not version-locked across channels. If a bad package lands in `testing`, do not promote it — remove it from testing and use a Snapper rollback on affected machines until a fixed build is published.

## Rolling Arch, Snapper, and failure modes

The Arch side rides rolling Arch, so an Arch update can break a system independently of anything Fristad publishes. The safety net is **Snapper pre-update snapshots plus rollback** (#9), not frozen Arch mirrors: `ujust update` takes a snapshot before the transaction, and a broken update is rolled back with Snapper. This is a deliberate trade-off — no mirror infrastructure to operate, at the cost of needing working snapshots and rollback.

If Gems is down:

- **Fristad updates are down.** `pacman -Sy` cannot refresh `gems.db`, so Fristad packages cannot be installed or upgraded; there is no fallback mirror and no fallback to `pkgs.fristad.org`.
- **The Arch side is unaffected.** `core`, `extra`, and `multilib` still sync from public Arch mirrors; already-installed Fristad packages keep working locally.
- **Fallback is to retry** once Gems is back. Do not point `[gems]` at an unofficial mirror or disable signature checking to work around an outage.
