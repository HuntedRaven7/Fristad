# Fristad update process

Fristad is a mutable Arch distribution: Arch packages come from public Arch mirrors and Fristad packages come from Gems on the active channel (`stable` by default, `testing` opt-in). There is no frozen Arch mirror and no upstream Omarchy mirror. Rolling Arch breakage is handled by Snapper pre-update snapshots and rollback, not by pinning the Arch side.

The user-facing update path is `ujust update`, backed by `omarchy-update` (`fristad-update` after the rename). Raw `pacman -Syu` warns only and never blocks.

## ujust recipe surface

`justfile` imports `ujust.d/*.just`, which wraps core `fristad-*` commands (`omarchy-*` in the pre-rename baseline):

| Recipe | Wraps |
| --- | --- |
| `ujust update` | `fristad-update` — full update pipeline |
| `ujust update-check` | `fristad-update-available` — shell update indicator check |
| `ujust channel` | `fristad-channel-current` |
| `ujust channel-set <stable\|testing>` | `fristad-channel-set` |
| `ujust channel-stable` / `ujust channel-testing` | `fristad-channel-set <channel>` |
| `ujust theme` | `fristad-theme-switcher` |
| `ujust theme-set <name>` | `fristad-theme-set` |
| `ujust theme-list` | `fristad-theme-list` |
| `ujust theme-install <url>` | `fristad-theme-install` |
| `ujust theme-update` | `fristad-theme-update` |
| `ujust migrate` | `fristad-migrate` |
| `ujust snapshot-create` | `fristad-snapshot create` |
| `ujust snapshots` / `ujust snapshot-restore ...` | `fristad-snapshot` |

The shell update indicator and the menu's Update row launch `ujust update`. `just`, `ujust`, `paru` and the Flatpak preinstalls ship through Gems (#6).

## State and coordination files

| Path | Owner | Purpose |
| --- | --- | --- |
| `${XDG_RUNTIME_DIR}/omarchy-update.lock` | user | Prevent overlapping update runs. Owned by `omarchy-update-lock`; falls back to a validated mode-0700 `/tmp/omarchy-$UID/` when no runtime directory exists. |
| `${XDG_RUNTIME_DIR}/omarchy-update-stay-awake/` | user | Private mode-0700 inhibitor coordination state. |
| `/tmp/omarchy-update.log` | user | Transcript of the update, used by `omarchy-update-analyze-logs`. |
| `~/.local/state/omarchy/current/` | user | Generated active theme, selected theme name, background symlink. |
| `~/.local/state/omarchy/migrations/` | user | Per-user migration markers (`docs/migrations.md`). |
| `~/.local/state/omarchy/reboot-required` | user | Optional reboot marker checked by `omarchy-update-restart`. |

## Update flow: `ujust update`

```text
ujust update
  └─ omarchy-update
       ├─ transcript logging through script(1) → /tmp/omarchy-update.log
       ├─ omarchy-update-lock
       ├─ omarchy-update-requires-free-space (10 GiB on /, OMARCHY_UPDATE_FORCE=1 bypasses)
       ├─ confirm unless -y, then authorize sudo once and refresh its timestamp
       ├─ omarchy-update-pkg-prune (paccache -rk2, before the snapshot)
       ├─ omarchy-snapshot create (Snapper pre-update snapshot, keeps 5)
       ├─ omarchy-update-stay-awake start
       ├─ omarchy-update-keyring (archlinux-keyring + fristad-keyring)
       ├─ omarchy-update-system-pkgs (public Arch mirrors + Gems)
       ├─ omarchy-update-flatpaks (Chrome, Gradia, Discord)
       ├─ omarchy-update-aur-pkgs (paru, only when eligible AUR packages exist)
       ├─ omarchy-restart-shell if migrations are pending, then omarchy-migrate
       ├─ omarchy-update-orphan-pkgs -y
       ├─ omarchy-update-analyze-logs
       ├─ omarchy-done mark first-update; clear the shell update indicator
       ├─ omarchy-update-restart --services-only
       ├─ omarchy-hook post-update; omarchy-update-mise
       ├─ omarchy-restart-browser --quiet
       ├─ omarchy-update-boot (platform boot verification)
       ├─ omarchy-update-stay-awake stop
       └─ omarchy-update-restart --reboot-only
```

The `-y` flag (for example `ujust update -y`) skips confirmation and suppresses interactive prompts while still requiring sudo authorization. Mise and AUR failures warn and do not skip boot verification or the reboot prompt. If the platform's boot verification fails, the update exits non-zero without offering a reboot.

## Raw pacman: warn only

`default/libalpm/hooks/00-omarchy-update-guard.hook` runs `omarchy-update-pacman-guard` before package upgrades. Direct `pacman -Syu` prints a warning pointing at `ujust update` and continues; there is no `AbortOnFail` and no bypass environment variable to copy. Internal update-owned transactions set `OMARCHY_UPDATE_PACMAN=1` so the guard stays quiet.

Users who bypass `ujust update` own the consequences: no pre-update snapshot, no Flatpak/AUR step, no post-update hook, and no migration run for other users on the machine. The login-time `omarchy-migrate-notify.service` still checks `omarchy-migrate --pending` and prompts each user whose migration markers are missing.

## Snapshots and rollback

`default/snapper/root` configures root-only Snapper with `NUMBER_LIMIT="5"` and `TIMELINE_CREATE="no"`. `install/config/snapper.sh` installs it, disables `snapper-timeline.timer`, and enables `snapper-cleanup.timer` plus `limine-snapper-sync.service` on Limine. `ujust update` and `ujust channel-set` take a bootable pre-change snapshot before touching packages; 127 from `omarchy-snapshot` means Snapper is deliberately absent and the step is skipped quietly, while Snapper installed without a config fails loudly so an update never pretends to have a rollback point.

- **Limine**: `limine-snapper-sync` publishes Snapper snapshots in the boot menu; `limine-snapper-restore` restores them. `etc/limine-entry-tool.d/omarchy-defaults.conf` sets `MAX_SNAPSHOT_ENTRIES=6` to cover the window between creating the sixth snapshot and cleanup returning to 5.
- **systemd-boot / UKI**: `default/boot/snapper/20-omarchy-boot` pins each new root snapshot to the boot image current when it was taken and triggers `omarchy-boot-sync.service`, which publishes its entry. `omarchy-snapshot create` waits for the entry before the update proceeds. `ujust snapshots`, `ujust snapshot-restore` and `omarchy-snapshot boot NUMBER` manage those entries.
- **Factory reset**: `@factory` is a separate top-level Btrfs subvolume, not a Snapper snapshot, so the keep-5 cleanup never prunes it; `omarchy-system-factory-reset` clones it to recreate a clean root.

Markers live in `$HOME`, outside the snapshotted root. A rollback can therefore leave a migration marked complete even though its root-side changes were reverted; see [`docs/migrations.md`](migrations.md) for the idempotency requirement this implies.

## Channels and downgrade policy

`ujust channel` prints `stable` or `testing`; `ujust channel-set <stable|testing>` (or `ujust channel-stable` / `ujust channel-testing`) switches the Gems repository section using the platform's pacman templates, takes a pre-switch Snapper snapshot, refreshes with `pacman -Syyuu`, ensures the core Fristad packages are installed, and hands off to the update.

Channels exist only in Gems. The Arch side is rolling public mirrors on every channel. Switching from `testing` back to `stable` downgrades Fristad packages to the exact artifacts promoted to stable; Arch packages do not downgrade to a frozen snapshot. Use the pre-switch Snapper snapshot (or `ujust snapshot-restore` / Limine restore) if a downgrade breaks the system.

## Update-available indicator

The `omarchy.system-update` shell service runs `omarchy-update-available` on startup, every six hours, and when NetworkManager reaches full connectivity if no check has succeeded recently. Clicking the indicator launches `ujust update`.

`omarchy-update-available` runs `checkupdates --nocolor` against all configured repositories (public Arch mirrors plus the active Gems channel). Any pending package lights the indicator — on a rolling Arch system, a kernel or Mesa update matters as much as a Fristad package update. Exit codes: `0` with the update list on stdout, `1` when up to date, `2` on a check failure so the shell keeps its previous indicator state. No upstream Omarchy endpoints or dev-checkout fetches are consulted.

## Open product questions

- Should the `omarchy-update-mise` step be kept, trimmed, or cut from `ujust update`? It currently runs `MISE_MINIMUM_RELEASE_AGE=0 mise up` as a non-fatal step.
- How aggressive should orphan removal (`pacman -Qtdq` + `omarchy-pkg-drop`) be with paru/AUR-installed dependencies, given that `paru` may leave AUR dependency chains that look like orphans to pacman?
