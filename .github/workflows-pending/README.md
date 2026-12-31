# Pending workflows

`bootc-build.yml` here is a replacement for the active
`.github/workflows/bootc-build.yml`. It removes the build step's
`continue-on-error` masking so a bootc image that does not build
fails the job (red) instead of reporting green; the
`FRISTAD_BOOTC_PUBLISH` gate still controls only push/sign. The Muse
GitHub App does not have the `workflows` permission, so it cannot
write `.github/workflows/` directly (403). Activate by moving it
over the active workflow:

```bash
git mv -f .github/workflows-pending/bootc-build.yml .github/workflows/bootc-build.yml
git commit -m "ci(bootc): failed image builds go red"
git push
```

Until that move lands, the active workflow still masks build
failures. Publishing stays gated off (`FRISTAD_BOOTC_PUBLISH`);
see `docs/bootc.md`.

`packages-layer.yml` here is new (ADR-0008): it builds `packages/`
into the single `ghcr.io/huntedraven7/fristad-packages:testing`
scratch layer image builds consume. Activate the same way:

```bash
git mv .github/workflows-pending/packages-layer.yml .github/workflows/packages-layer.yml
git commit -m "ci(packages): build fristad-packages layer"
git push
```

Until it is active (and publishing is enabled), `bootc-build.sh`
builds the packages layer locally at the same commit when the
channel tag is not pullable.
