# Built-in shell components

These components ship with Omarchy and are compiled into the shell. The static
table in [`../services/ShellComponents.qml`](../services/ShellComponents.qml)
names each component's id, kind, entry point, and bar-widget presentation
metadata. There are no manifest files and no user plugin directory.

Services are mounted at startup. Panels, overlays, and menus are loaded on
demand unless marked `keepLoaded`. Bar widgets are registered into the bar's
widget registry and compiled when placed in `bar.layout` in `shell.json`.

| Component | id | kind | entry point |
|---|---|---|---|
| Bar | `omarchy.bar` | `bar` | `bar/Bar.qml` |
| Background | `omarchy.background` | `service` | `background/Background.qml` |
| Dock | `omarchy.dock` | `service` | `dock/Dock.qml` |
| Notifications | `omarchy.notifications` | `service` | `notifications/Service.qml` |
| Lock screen | `omarchy.lock` | `service` | `lock/Service.qml` |
| Polkit agent | `omarchy.polkit` | `service` | `polkit/PolkitAgent.qml` |
| Idle | `omarchy.idle` | `service` | `services/idle/Service.qml` |
| Media | `omarchy.media` | `service`, `bar-widget` | `services/media/Service.qml`, `services/media/BarWidget.qml` |
| Battery | `omarchy.battery` | `service` | `services/battery/Service.qml` |
| Night light | `omarchy.nightlight` | `service` | `services/nightlight/Service.qml` |
| Remote session | `omarchy.remote-session` | `service` | `services/remote-session/Service.qml` |
| System update | `omarchy.system-update` | `service`, `bar-widget` | `services/system-update/Service.qml`, `services/system-update/BarWidget.qml` |
| Local models | `omarchy.local-models` | `service` | `local-models/Models.qml` |
| Menu | `omarchy.menu` | `menu`, `bar-widget` | `menu/Menu.qml`, `menu/BarWidget.qml` |
| Image picker | `omarchy.image-picker` | `overlay` | `image-picker/ImagePicker.qml` |
| Emojis | `omarchy.emojis` | `overlay` | `emojis/Emojis.qml` |
| Clipboard | `omarchy.clipboard` | `overlay` | `clipboard/Clipboard.qml` |
| Reminders | `omarchy.reminders` | `overlay` | `reminders/ReminderFlow.qml` |
| OSD | `omarchy.osd` | `panel` | `osd/Osd.qml` |
| Fingerprint | `omarchy.fingerprint` | `panel` | `panels/fingerprint/Panel.qml` |
| Speed test | `omarchy.speedtest` | `panel` | `panels/speedtest/Panel.qml` |
| Disk speed test | `omarchy.disk-speedtest` | `panel` | `panels/disk-speedtest/Panel.qml` |
| Wi-Fi QR | `omarchy.wifiqr` | `panel` | `panels/wifiqr/Panel.qml` |
| Dev gallery | `omarchy.dev-gallery` | `panel` | `dev-gallery/GalleryPanel.qml` |
| Agents | `omarchy.agents` | `bar-widget` | `agents/Panel.qml` |
| Active window | `omarchy.active-window` | `bar-widget` | `bar/widgets/ActiveWindow.qml` |
| Indicators | `omarchy.indicators` | `bar-widget` | `bar/widgets/Indicators.qml` |
| Keyboard layout | `omarchy.keyboard-layout` | `bar-widget` | `bar/widgets/KeyboardLayout.qml` |
| Microphone | `omarchy.microphone` | `bar-widget` | `bar/widgets/Microphone.qml` |
| Spacer | `omarchy.spacer` | `bar-widget` | `bar/widgets/Spacer.qml` |
| Tray | `omarchy.tray` | `bar-widget` | `bar/widgets/Tray.qml` |
| Workspaces | `omarchy.workspaces` | `bar-widget` | `bar/widgets/Workspaces.qml` |
| Audio | `omarchy.audio` | `bar-widget` | `panels/audio/Panel.qml` |
| Bluetooth | `omarchy.bluetooth` | `bar-widget` | `panels/bluetooth/Panel.qml` |
| Camera | `omarchy.camera` | `bar-widget` | `panels/camera/Panel.qml` |
| Clock | `omarchy.clock` | `bar-widget` | `panels/clock/BarWidget.qml` |
| Dropbox | `omarchy.dropbox` | `bar-widget` | `panels/dropbox/Panel.qml` |
| Elsewhen | `omarchy.elsewhen` | `bar-widget` | `panels/elsewhen/Panel.qml` |
| Display | `omarchy.monitor` | `bar-widget` | `panels/monitor/Panel.qml` |
| Shure MV7+ | `omarchy.mv7plus` | `bar-widget` | `panels/mv7plus/Panel.qml` |
| Network | `omarchy.network` | `bar-widget` | `panels/network/Panel.qml` |
| Power | `omarchy.power` | `bar-widget` | `panels/power/Panel.qml` |
| Tailscale | `omarchy.tailscale` | `bar-widget` | `panels/tailscale/Panel.qml` |
| Weather | `omarchy.weather` | `bar-widget` | `panels/weather/BarWidget.qml` |

## Bar

The built-in status bar is the only bar. Its layout lives in the top-level
`bar:` subtree of `~/.config/omarchy/shell.json` (with the shell providing
[`config/omarchy/shell.json`](../../config/omarchy/shell.json) when the user has
no file). See [`bar/README.md`](bar/README.md) for the widget catalogue and
customization schema.

## Image picker

Fullscreen image-grid selector overlay used by `omarchy-menu-images`
(wallpaper picker) and `omarchy-theme-switcher` (theme picker).

- Shell-level summon: `omarchy-shell shell summon omarchy.image-picker '<jsonPayload>'`.
  The payload can carry `imageDirs`, `imageRows`, `selectedImage`,
  `selectionFile`, `doneFile`, `showLabels`, `filterable`.
- Direct IPC target: `omarchy-shell image-selector open <imageDirs> <imageRowsB64> <selectedImage> <selectionFile> <doneFile> <showLabels> <filterable>`.

The selection round-trip is file-based: callers create a private temp directory
for `selection_file` and `done_file`, pass the paths, and poll `done_file` for
existence. The component writes the chosen path into `selection_file` and
touches `done_file` when done. `cancel` clears it without writing a selection.

## Lock screen

Session-lock surface using Quickshell's native `WlSessionLock` and two separate
PAM services: `omarchy-lock-password` for password auth and, only when
fingerprints are enrolled, `omarchy-lock-fingerprint` for fingerprint auth.

## Fingerprint

Full-screen fingerprint setup summoned by
`omarchy-setup-security-fingerprint`.

## Polkit agent

Theme-aware authentication dialog using Quickshell's native
`Quickshell.Services.Polkit.PolkitAgent` backend inside `omarchy-shell`.

## Dock

App dock shown on floating workspaces, hidden on tiled ones and behind a
fullscreen window. `omarchy-shell omarchy.dock apps` toggles its grid of every
app. Settings live in the `dock:` subtree of `shell.json`.

## Menu

Quickshell-powered command menu, summoned through
`omarchy-shell shell summon omarchy.menu ...`. The menu definition lives in
`default/omarchy/omarchy-menu.jsonc` and user extensions in
`~/.config/omarchy/extensions/omarchy-menu.jsonc`. The shell watches both files
for changes, evaluates `when:` / `checked:` bash expressions in one batched
subprocess, and executes the selected `action:` via `Quickshell.execDetached`.
