# ujust recipe catalogue

`ujust` is the user-facing command surface; `fristad-*` commands in `bin/` are the implementation. Recipes live in `ujust.d/*.just`, are imported by the top-level `justfile`, and run `ujust --list` as the user's documentation (#28). Shell completions for recipes are generated from the same files by `scripts/generate-completions.py`.

## Conventions

- Verb-first names (`update`, `set-theme`, `create-snapshot`, `install-package`). Older noun-first names (`theme`, `snapshot-create`, `snapshots`) stay as aliases in `justfile`.
- One file per area in `ujust.d/` (`update.just`, `theme.just`, `snapshot.just`, `channel.just`, `install.just`, `backup.just`, `restore.just`, `doctor.just`, ...).
- Every recipe has a one-line `#` comment directly above it; that line is what `ujust --list` prints.
- A recipe calls a `fristad-*` command and holds no logic of its own beyond argument forwarding. New behavior goes into `bin/` first.
- `ujust` itself is the entry point for `update`; raw `pacman` only warns (`fristad-update-pacman-guard`) and points at it.

## Inventory: which commands get a recipe

Every `bin/` group is one of three kinds. The authoritative group list is `GROUP_DESCRIPTIONS` in `bin/fristad`.

| Kind | Groups | Surface |
| --- | --- | --- |
| Recipe | `update`, `version`/`channel`, `theme`, `snapshot`, `migrate`, `install`, `pkg` (via install helpers), `refresh`/`doctor`, backup and restore, `setup` (gaming, Flathub, first boot) | `ujust <recipe>` |
| Menu and shell only | `audio`, `bluetooth`, `brightness`, `battery`, `capture`, `clipboard`, `display`, `dock`, `monitor`, `network`, `notification`, `power`, `powerprofiles`, `toggle`, `system`, `launch`, `webapp`, `tui`, `menu`, `shell`, `bar` | Fristad menu, bar panels, key bindings |
| Internal | `hw`, `hook`, `restart`, `cmd`, `boot`, `kernel`, `config`, `finalize`, `dev`, `hyprland`, `icons`, `osd`, `remove`, `reinstall`, `drive`, `sudo`, `region`, `language` | Called by other commands, install scripts and migrations; discoverable through `fristad <group>` |
| Dropped | upstream `oma-` app launchers, plugin and theme catalogs, upload and geo endpoints | Not shipped (#4, #10, #13) |

When a menu-only command turns out to be something users type, add a verb-first recipe for it rather than documenting the `fristad-*` name.
