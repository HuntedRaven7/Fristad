# Fristad Arch packages (bootc-only)

Fristad is bootc-only (ADR-0008). The Arch package recipes that used to
live in Gems `arch/` now live here, in the same monorepo as the images
that consume them. `playwright-cli` is not copied: it is a Homebrew
preinstall (Edward, 2026-12-30).

## One packages image, consumed as a layer

CI builds every recipe below into a single scratch OCI image,
`ghcr.io/huntedraven7/fristad-packages:<channel>`, whose filesystem is
just `/repo/` — a pacman repository (`fristad.db.tar.gz` plus the built
`.pkg.tar.zst` files). This is the Bluefin pattern: packages are built
once, published as one image/layer, and image builds consume the layer
instead of a hosted pacman repository.

`images/Containerfile` does `COPY --from=packages /repo
/tmp/fristad-repo` and build stage 00 registers it as a local
`[fristad]` file repository for that build only. There is no Gems
pacman repository in the image build and no signing-key bootstrap:
integrity comes from the packages image itself (GHCR digest, cosign
keyless signing like the other Fristad images), and the local repo is
deleted before the image is finished. The shipped `pacman.conf` has no
`[fristad]`/`[gems]` section — a bootc system does not pacman-install
Fristad packages; it rebases onto a new image.

Local/PR builds: `.github/scripts/bootc-build.sh` pulls
`fristad-packages:<channel>` when published and otherwise builds it
locally from `packages/Containerfile` at the same commit (same
honest-fallback pattern as the common layer), never substituting the
other channel.

## Recipes

Copied from Gems `arch/` at the bootc-only pivot; maintainer credits
and pinned `sha256sums` are preserved in each PKGBUILD. Version pins
are the `pkgver` lines (Renovate annotations kept); the old Gems
`sources.env` indirection is gone, so a bump edits the PKGBUILD (and
its checksum) directly.

| Package | Why it is here |
|---|---|
| `bootc`, `bootupd`, `uupd` | bootc substrate / updater |
| `fristad`, `fristad-settings`, `fristad-keyring` | Fristad core (CalVer tag tarball; see caveat) |
| `paru` | AUR helper baked into the image |
| `voxtype`, `disktree-bin`, `qtengine`, `tzupdate` | desktop set not in Arch |
| `vkbasalt`, `lib32-vkbasalt`, `xpadneo-dkms` | gaming set |
| `homebrew`, `brew-proxy` | Homebrew substrate |
| `chunkah`, `geode`, `lima` | image tooling / supporting tools |

Build order and intra-repo dependencies (`fristad` needs
`fristad-settings`/`fristad-keyring`, `lib32-vkbasalt` needs
`vkbasalt`) are handled by `build-packages.sh`: each built package is
added to the local repo immediately, so `makepkg --syncdeps` resolves
later packages against it.

Caveats, stated plainly:

- The three Fristad core recipes still build from the pinned Fristad
  release-tag tarball (v0.1.1), exactly as in Gems. Moving them to
  build from this monorepo tree at the CalVer tag is follow-up work;
  until then a core bump is a tag + `pkgver`/checksum edit here.
- `fristad-keyring` still ships the existing signing key; it is no
  longer load-bearing for installs (no hosted repo), but removing it
  from the image is a separate decision.
- CI builds with `--skippgpcheck` as Gems did; pinned `sha256sums`
  are the source trust anchor.
