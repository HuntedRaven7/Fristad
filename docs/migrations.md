# Fristad migration authoring guide

This is the reference for writing migrations in Fristad core. It is not end-user documentation; user-facing update instructions belong in the README.

Fristad is a fresh-install hardfork of Fristad v4.6.3. All upstream Fristad migrations and `fristad-upgrade-to-quattro` were removed: there is no supported in-place conversion of an existing Fristad install, so there is no legacy history for Fristad to replay. Only migrations written for Fristad's own changes live here.

## How the mechanism works

Migrations are one-time repair scripts for state a package update cannot safely own by itself. They live in `migrations/*.sh` and are executed as the current user by `fristad-migrate` (called `fristad-migrate` in the pre-rename baseline), normally from `ujust update` after the package, Flatpak and AUR steps.

Completion state is per-user:

```text
~/.local/state/fristad/migrations/<migration filename>
```

Every user gets a chance to run every migration. Migrations run as the user; privileged work invokes the appropriate helper or privilege prompt itself. Because markers live in `$HOME` and Snapper snapshots only root, a rolled-back snapshot can leave a migration marked complete even though its root-side changes were reverted. Keep migrations idempotent so a repair can safely be applied again.

`fristad-migrate --pending` prints pending migration filenames and exits `0` when any are pending, non-zero otherwise. The login-time notifier (`fristad-migrate-notify`) uses it to remind users who updated outside `ujust update`, including second users on the same machine. Raw `pacman -Syu` is warn-only now, so this login reminder is the mechanism that catches skipped migrations.

### Skel seeding for fresh installs

`fristad-settings` ships `/etc/skel/.local/state/fristad/migrations/` with a marker for every migration that has already shipped in a Fristad release. `useradd -m` copies those markers into a new user's home, so fresh installs and newly created users do not replay history. The skel tree is the release-level record of which migrations a brand-new machine has already had applied by its base configs.

When you add a new migration:

- If the change is already reflected in the base install (for example, a new `/etc/skel` default), add its marker to `/etc/skel/.local/state/fristad/migrations/` in the same release so fresh installs skip it.
- If the repair is only needed by machines upgrading from an earlier Fristad release, do not seed the marker; existing installs run it once through `ujust update`, and fresh installs skip it because their package state already matches.
- Never seed markers for upstream Fristad migrations; those files no longer exist.

## When to write a migration

Write a migration when a Fristad package update needs to change user or session state that pacman cannot own: a config key that moved, a symlink that changed target, a user service that was renamed, or a one-time repair of a specific defective state.

Do not write a migration for:

- A new default config on a fresh install — put it in `/etc/skel` via `fristad-settings`.
- Something a package's own install script or `fristad-provision-user` already handles on both fresh and upgraded installs.
- Compatibility with Fristad 3.x/4.x layouts or upstream package repositories. Those installs are out of scope.

## Creating a migration

Use the helper from the root of the core checkout:

```bash
bin/fristad-dev-add-migration --no-edit
```

It creates `migrations/<unix timestamp>.sh`, naming files in strict chronological order. The timestamp comes from the latest commit, so commit the migration with the change it supports.

Authoring rules:

- File permissions must be `0644`; the runner executes them with `bash -euo pipefail`, so executable bits are not used.
- No shebang line. Start with an `echo` describing what the migration does.
- Use `$FRISTAD_PATH` (renamed to `$FRISTAD_PATH` when issue #5 lands) to locate files shipped by core, never a hard-coded `/usr/share/...` path.
- Be idempotent: check existing state before changing it, and no-op when another user already applied a machine-wide repair.
- Migrations are strictly ordered and synchronous. A migration that cannot finish must exit non-zero, stay pending, and stop the queue; never mark later migrations complete against state an earlier migration has not established.
- If a migration waits on a package that has not landed yet, exit `75` (`EX_TEMPFAIL`) with a line saying what it waits for. It stays pending and stops the queue, while `ujust update` continues; the next update or login retries it. Any other non-zero exit is a real failure and stops the update.
- Prefer `fristad-cmd-present`, `fristad-cmd-missing`, `fristad-pkg-add`, `fristad-pkg-drop`, `fristad-pkg-present` and `fristad-pkg-missing` (`fristad-*` in the baseline) over raw package-manager calls where a helper exists.
- Do not stop the update to ask the user to quit an app. When a change only lands while an app is closed, queue a command with `fristad-provision-next-boot add <command>` and `fristad-state set reboot-required`; the queued command runs before the user opens anything at next login and stays queued if it fails.
- Never restart the Fristad shell from a migration. `ujust update` restarts it when migrations were pending, and the running shell hot-reloads config edits.
- Raw `pacman`, `command -v` and direct config edits are acceptable for one-off repairs when a helper does not fit.

Example:

```bash
echo "Relink Neovim theme to Fristad current state"

theme_link="$HOME/.config/nvim/lua/plugins/theme.lua"
current_relative_target="../../../../.local/state/fristad/current/theme/neovim.lua"

[[ -L $theme_link ]] || exit 0
ln -sfn "$current_relative_target" "$theme_link"
```

## Testing and shipping

Run a migration against a scratch home before committing it:

```bash
HOME=$(mktemp -d) bash -euo pipefail migrations/<timestamp>.sh
```

To rerun a migration on your own machine, remove its marker and run the migrator:

```bash
rm ~/.local/state/fristad/migrations/<migration>.sh
fristad-migrate
```

Do not add a suite test under `test/` for an individual migration: it runs once per machine and is frozen once shipped, so the test stops guarding anything. If the migration needs logic worth testing, put that logic in a `bin/` command the migration calls and test the command. Tests of `fristad-migrate`, the login notifier and the update pipeline stay.

Ship the migration in the same core release whose package state it repairs, and add its marker to the skel tree in `fristad-settings` when the base install already carries the repaired state.
