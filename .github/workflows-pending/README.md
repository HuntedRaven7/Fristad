# Pending workflows

The Muse GitHub App does not have the `workflows` permission, so it cannot write `.github/workflows/` directly (403). Workflows land here staged; Edward/their agent activates each by moving it into `.github/workflows/`. Current activation list:

## 1. `bootc-build.yml` — activate (replaces the active workflow)

One DAG workflow for the whole bootc stack (ADR-0008): `matrix` (from `images/variants.json`) -> `builder` (`builder/Containerfile`) -> `packages` (`packages/Containerfile`, consuming the builder by digest, consumer-gated on db + manifest + bootc/bootupd/uupd/voxtype) -> `base` matrix (`fristad-base`/linux, `fristad-base-gaming`/linux-cachyos, `images/Containerfile --target base`) -> `build` finals (variant matrix, consuming `PACKAGES_IMAGE_REF` + per-kind `BASE_IMAGE_REF` digests), plus the warn-only PR-title job, failure alert, and GHCR cleanup. It also removes the active workflow's build-step `continue-on-error` masking: an image that does not build fails its job (red) instead of reporting green. Publishing stays gated off (`FRISTAD_BOOTC_PUBLISH`, main only, `:testing` only); PRs build everything and publish nothing, with downstream jobs rebuilding unpublished upstream stages locally in-job since separate runners cannot share local tags.

Move the FILE over the active workflow — do not move the pending
directory into `.github/workflows/` (that nests it at
`.github/workflows/workflows-pending/`, where GitHub ignores it and
the old masked workflow keeps running; that happened 2026-12-31):

```bash
git mv -f .github/workflows-pending/bootc-build.yml .github/workflows/bootc-build.yml
git rm -r --ignore-unmatch .github/workflows/workflows-pending
git commit -m "ci(bootc): builder->packages->base->finals DAG, failed builds go red"
git push
```

Until that move lands, the active workflow still masks build failures and builds finals without the builder/packages/base digest chain. See `docs/bootc.md`.

## 2. `packages-layer.yml` — superseded stub, do NOT activate

The standalone packages-layer workflow is superseded by the `packages` job inside the bootc-build DAG above. The file is now a comment-only stub (snapshot pushes cannot delete files); delete it in the same commit that activates `bootc-build.yml` if your push path allows deletions. Never move it into `.github/workflows/`.

## 3. `iso-build.yml` — still pending, activate separately

Unchanged by the DAG work: builds the live installer ISO with `fristad:testing` embedded. Activate when the installer is ready for CI, the same way:

```bash
git mv .github/workflows-pending/iso-build.yml .github/workflows/iso-build.yml
git commit -m "ci(iso): build live installer ISO"
git push
```
