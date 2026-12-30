# Versioning

Fristad stable releases use CalVer. The release process itself (freeze, promotion, security fast lane) is in [`.github/RELEASE.md`](../.github/RELEASE.md); this page records the version scheme and how to bump it. Decision source: #42.

## Scheme

| Release | Format | Example | Cadence |
| --- | --- | --- | --- |
| Monthly stable | `YYYY.MM` | `2027.01` | One per calendar month |
| Security fast lane | `YYYY.MM.N` | `2027.01.1` | Out of band, `N` counts from 1 within the month |
| Testing | none | | Continuous; testing builds carry no version freeze or tag |

Pacman compares `2027.01` and `2027.01.1` correctly (`2027.01.1` is newer), so patch releases sort after the monthly release without an epoch. Fristad never reuses upstream Omarchy version numbers.

## Where the version lives

The package version (`pkgver`) is set in the Gems `fristad` PKGBUILD (#6), not in this repository. `fristad-version` prints it from `pacman -Q` on an installed system and prints `dev (<hash>)` from a checkout. `fristad-doctor` and the update-available check read the same value, so there is one source of truth per release commit.

## Bumping the version

Run these in the Gems checkout when cutting a release, from the frozen commit:

```bash
# Monthly stable: the current UTC year and month
pkgver=$(date -u +%Y.%m)

# Security fast lane: next patch number for this month, given the last released version
last=2027.01        # e.g. from `fristad-version` on stable, or the latest tag
next=$(awk -F. -v ym="$(date -u +%Y.%m)" '{ n = ($1 "." $2 == ym && NF == 3) ? $3 + 1 : 1; print ym "." n }' <<<"$last")
```

Set `pkgver` to the result, reset `pkgrel=1`, build into `testing`, and promote the same artifacts unchanged to `stable`. Tag the frozen commit in this repository with the same string. Release automation that wraps these steps is tracked in #49; this page only fixes the scheme.
