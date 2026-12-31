# Fristad Arch packages (bootc-only)

Fristad is bootc-only (ADR-0008). The Arch package recipes that used to
live in Gems `arch/` now live here, in the same monorepo as the images
that consume them. `playwright-cli` is not copied: it is a Homebrew
preinstall (Edward, 2026-12-30).

## Builder image, then one packages image

Build order is builder → packages → base → the server/Fristad matrix. `builder/Containerfile` is a pinned Arch snapshot plus `base-devel`, `git`, `sudo` and repo tooling (multilib enabled, `DisableSandbox`, unprivileged `builder` user with passwordless sudo for `makepkg --syncdeps`), published as `ghcr.io/huntedraven7/fristad-builder`. Arch is rolling, so the snapshot is mirrored to GHCR weekly under a dated tag and the pin in `builder/image-pin` moves by digest in a weekly PR; until the first publish that file still names the mutable `:testing` tag, which is a pointer, not a trust anchor. Builder and base must use the same Arch snapshot, or packages end up linked against sonames the image does not ship.

CI builds every recipe below in that builder image into a single scratch OCI image, `ghcr.io/huntedraven7/fristad-packages`, whose filesystem is just `/repo/` — a pacman repository (`fristad.db.tar.gz`, the built `.pkg.tar.zst` files, and `manifest.json` listing the package filenames). This is the utah-packages pattern: packages are built once and published as one image instead of a hosted pacman repository. The image has two layers, and the order is a contract: layer 0 is metadata only (`fristad.db.tar.gz` + `manifest.json`), so a checker can fetch just that layer and list/verify the package set without pulling the payload; layer 1 is the full `/repo`. Labels record the source revision and the builder image the packages were built in.

## Consumption: bind mount by digest, never COPY

Image builds bind-mount the repo — `RUN --mount=type=bind,from=packages,source=/repo,target=/tmp/fristad-repo,ro` — and register it as a local `[fristad]` file repository for that build step only. Never copy `/repo` out of the packages stage into the image and delete it later: the delete only adds a whiteout, so the whole repo layer still ships in every published image and ISO (the utah#128/#130 bloat bug). With a bind mount the repo exists only during the install step; there is nothing to remove and nothing left in the image. The shipped `pacman.conf` has no `[fristad]`/`[gems]` section — a bootc system does not pacman-install Fristad packages; it rebases onto a new image.

The seam between the packages job and the base/matrix jobs is a digest, not a tag: downstream jobs consume `ghcr.io/huntedraven7/fristad-packages@sha256:<digest>` from the packages job's output in the same run, and `:testing` is only the mutable pointer that digest was pushed under (`:stable` comes from promotion of the whole tested set, never a rebuild). That digest pin is also the whole trust story for the local repo: `[fristad]` is registered with `SigLevel = Never` and there is no signing-key bootstrap or Gems pacman repository, which is coherent only because consumption is pinned to a verified digest — a mutable tag alone would be trust-on-first-pull. When a digest is consumed from the registry outside the run that built it, verify its cosign keyless signature and build-provenance attestation before use; do not treat an unsigned digest fetched by tag as verified. Because pacman searches repositories in `pacman.conf` order and the first repo containing a name wins regardless of version, only names Fristad intends to own belong in `[fristad]`, and a rebuild that must win needs a `pkgrel` bump.

Local/PR builds use the same Containerfiles at the same commit and never substitute another channel's packages: build `builder/Containerfile` first if the pinned builder is not published yet and pass it as `BUILDER_IMAGE`, then build `packages/Containerfile` and pass the resulting local image (or its digest) to the image build. `build-packages.sh` also still works on plain `archlinux`, installing the toolchain itself; on the builder image it syncs only, so it never upgrades past the pinned snapshot.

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
