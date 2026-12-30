# Pending workflows

These three workflows belong in `.github/workflows/`, but the Muse GitHub App does not have the `workflows` permission, so they could not be pushed there directly (403 on tree creation). Move them to activate:

```bash
git mv .github/workflows-pending/bootc-build.yml .github/workflows/
git mv .github/workflows-pending/bootc-promote.yml .github/workflows/
git mv .github/workflows-pending/freshness.yml .github/workflows/
```

Publishing stays gated off (`FRISTAD_BOOTC_PUBLISH`) after the move; see `docs/bootc.md`.
