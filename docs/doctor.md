# Fristad doctor

`fristad doctor` (also available as `ujust doctor`) reports the health of a Fristad system in plain language, so a pasted report gives support a first step. It never changes state on its own.

## Checks

| Check | What it reports |
| --- | --- |
| `pacman-db` | Pacman can read its installed package database |
| `pacman-locks` | No stale or active pacman database lock |
| `gems-repo` | The configured Gems repository answers |
| `gems-key` | Gems' signing key is trusted in pacman's keyring |
| `flatpak-remotes` | Flathub is configured as a Flatpak remote |
| `paru-state` | The AUR helper reads package state cleanly |
| `config-symlinks` | No broken symlinks in `~/.config/fristad` |
| `config-drift` | How many user config files differ from shipped defaults |
| `failed-units` | Failed systemd units |
| `snapshots` | Snapper snapshot count against the configured `NUMBER_LIMIT` |
| `disk-space` | Free space on `/` against the 2 GiB / 10 GiB update thresholds |

Every check reports `ok`, `warn`, `fail` or `skip` with a short explanation. Config drift is a warning, not a failure: local customizations are expected, and `fristad reinstall configs` is the documented reset.

## Options and exit codes

```bash
fristad doctor                 # plain-language report
fristad doctor --json          # machine-readable report for pasting into an issue
fristad doctor --list          # list check IDs
fristad doctor --fix           # apply safe fixes, confirm destructive ones
fristad doctor --fix --yes     # apply fixes without confirmation prompts
fristad doctor pacman-db disk-space   # run selected checks only
```

`--fix` removes stale pacman locks, refreshes the keyring with `fristad-update-keyring --local`, ensures Flathub with `fristad-flatpak-ensure-flathub`, and creates a first Snapper snapshot with `fristad-snapshot create`. Removing broken symlinks in `~/.config/fristad` requires confirmation (or `--yes`); config drift, failed units, unreachable Gems and low disk space are reported with guidance rather than auto-fixed.

Exit codes: `0` all checks ok or skipped, `1` warnings only, `2` at least one failure, `3` usage error. An update safety check can use `2` as a blocking signal while `1` stays non-blocking.

## Test fixtures

Read-only paths and commands can be redirected for tests with `FRISTAD_DOCTOR_HOME`, `FRISTAD_DOCTOR_CONFIG`, `FRISTAD_DOCTOR_USER_CONFIG`, `FRISTAD_DOCTOR_SHIPPED_CONFIG`, `FRISTAD_DOCTOR_PACMAN_CONF`, `FRISTAD_DOCTOR_PACMAN_DB`, `FRISTAD_DOCTOR_PACMAN_LOCK`, `FRISTAD_DOCTOR_GEMS_URL`, `FRISTAD_DOCTOR_GEMS_KEY`, `FRISTAD_DOCTOR_ARCH`, `FRISTAD_DOCTOR_DISK_PATH`, `FRISTAD_DOCTOR_SNAPPER_CONF` and `FRISTAD_DOCTOR_PARU_CACHE`. External commands (`pacman`, `curl`, `gpg`, `flatpak`, `paru`, `systemctl`, `snapper`, `df`, `sudo`, `gum`) are taken from `PATH`.
