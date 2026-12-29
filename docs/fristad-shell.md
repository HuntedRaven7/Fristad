# fristad-shell

A single long-running [Quickshell](https://quickshell.org/) instance
that hosts the Fristad desktop. The bar, panels, overlays, menus, and
services all run inside as first-party components. Hyprland autostart launches the
shell via `fristad-launch-shell`; restart it with `fristad-restart-shell`.
On a new login the launcher also starts the startup cover, a short-lived
instance of its own (`shell/startup-cover.qml`).

A restart has a cover too (`shell/restart-cover.qml`): a still of each screen that `fristad-restart-shell` holds over the desktop while the shell is swapped underneath, and fades out once the fresh shell reports `desktopReady`, so the bar and wallpaper never visibly leave and windows do not resize around a missing bar. The cover takes no input and lets go after four seconds whatever the restart is doing.

IPC is the canonical way for CLIs to talk to a running shell —
`fristad-shell` forwards a call and fails when the shell is not running
(`-q` makes it quiet best-effort; `FRISTAD_SHELL_IPC_TIMEOUT` bounds the
wait).

## Built-in components

The shell compiles its own components from a static table in
[`shell/services/ShellComponents.qml`](../shell/services/ShellComponents.qml).
There is no plugin loader, no manifest scanning, and no user plugin directory:
the bar, services, panels, overlays, and menus all ship as first-party QML.

| Kind         | What it is                                     |
|--------------|------------------------------------------------|
| `bar-widget` | Component the bar drops into a section          |
| `panel`      | Floating window (e.g. OSD)                     |
| `overlay`    | Fullscreen overlay (e.g. background picker)    |
| `menu`       | Summoned menu surface                          |
| `service`    | Headless singleton, no UI                      |

Services start at login. Panels, overlays, and menus load when summoned; a
component marked `keepLoaded` in the static table stays alive between summons
(so `fristad.lock` is not destroyed while Hyprland still holds the session
lock). Entry points are QML `Item`s exposing `open(payloadJson)` and `close()`
for summon/hide; the host injects `fristadPath` and `shell` as properties.

`fristad bar` drives the bar from the CLI — `defaults | position | background |
put | move | remove | set | get`, with placement flags such as `--section` and
`--index`. The lower-level IPC methods remain available through
`fristad-shell shell ...`.

## Keeping the clock current

The clock's `WallClock` moves only on its next whole-minute tick (whole-second with a seconds format), and its Qt timer counts on `CLOCK_MONOTONIC`. So after a resume, a stepped clock or a new timezone the label keeps the old time until that tick, up to a minute later. `fristad-clock-resync.timer` closes that gap without a process or a poll. `fristad-settings` ships it and `fristad-clock-resync.service` in `/usr/lib/systemd/user`; first-run enables the timer on new installs and a migration enables it on existing ones.

`OnClockChange=yes` makes the user manager wait on a `timerfd` created with `TFD_TIMER_CANCEL_ON_SET`. The kernel cancels that timerfd when `CLOCK_REALTIME` jumps against `CLOCK_MONOTONIC`, which a resume from suspend, an NTP step, `settimeofday` and `timedatectl set-time` all do. `OnTimezoneChange=yes` fires when `/etc/localtime` is replaced or relinked, which `timedatectl set-timezone` and `ln -sf` both do. The timer starts the service, which runs `fristad-shell -q fristad.clock resync`.

`resync` makes the label's `WallClock` and the calendar's re-read the time and arm their next tick from now. Unlike `refresh`, it leaves a month the user is browsing in the calendar where it is. A built-in component can register an IPC method that does the same and have a user unit call it.

## Elsewhen

Elsewhen (`fristad.elsewhen`), the world clock, is a built-in component in `shell/plugins/panels/elsewhen/`; [`elsewhen.md`](elsewhen.md) covers how it works. It shipped as the separate `elsewhen` package under the id `omacom.elsewhen` until it moved in. New installs place it immediately after the clock, before Weather; the placement migration uses `fristad bar put fristad.elsewhen --after fristad.clock`, which preserves an existing placement and uses Elsewhen's normal right-side placement if the clock is absent. With no shell to ask, as in an update from a TTY, it skips the placement rather than failing the update. A later migration renames existing `omacom.elsewhen` entries in `shell.json`, keeping their settings, and removes the retired package and any dev-checkout link to its `/usr/share/fristad` path, leaving links and checkouts the user made alone.

## IPC

The shell exposes a `shell` target (the host also registers
`image-selector`) plus targets registered by individual built-in components, named
for the component rather than for where it appears: `background`, `osd`,
`media`, `notifications`, and per-widget targets such as `fristad.clock`
or `fristad.power`. There is no `bar` target.

| Method                                | Effect                          |
|---------------------------------------|---------------------------------|
| `ping`                                | health check                    |
| `desktopReady`                       | whether the bar and wallpaper are up |
| `summon <id> <payloadJson>`           | load + open a built-in component |
| `hide <id>`                           | close a previously-summoned     |
| `toggle <id> <payloadJson>`           | summon if closed, hide if open  |
| `togglePanelAt <section> <index>`     | toggle the panel at a bar position; any center section counts `centerBegin`, `center` and `centerEnd` as one |
| `call <id> <method> <arg>`            | call an already-loaded component |
| `reloadConfig`                        | reload shell.json               |
| `applyTheme <colorsB64> <shellB64>`   | push theme colors + shell.toml  |
| `toggleBarTransparency`               | cycle the bar background from clear to glassy to opaque |
| `cycleInput <next\|back>`             | switch to the next or previous input method or layout (Super+I, Super+Shift+I); `not running` without the input reader |
| `putBarWidget <id> <placementJson>`   | place a widget only where absent (`fristad bar put`) |
| `moveBarWidget <id> <placementJson>`  | move a configured widget        |
| `removeBarWidget <id>`                | remove a widget from the bar     |
| `setBarWidget <id> <key> <valueJson> <selectorJson>` | set an inline widget option |
| `listShellConfig`                     | effective shell.json as JSON    |
| `debugBarGeometry`                    | bar geometry dump for debugging |
| `debugBarWidgetSpans`                 | stretches of the bar that hold widgets |


## shell.json

```json
{
  "version": 1,
  "idle": {
    "screensaver": 150,
    "lock": 300
  },
  "bar": {
    "position": "top",
    "background": "none",
    "layout": {
      "left":        [ { "id": "fristad.menu" } ],
      "centerBegin": [ { "id": "fristad.indicators" } ],
      "center":      [ { "id": "fristad.clock", "format": "HH:mm" } ],
      "centerEnd":   [ { "id": "fristad.weather" } ],
      "right":       [ { "id": "fristad.audio" } ]
    }
  }
}
```

Rules:

1. Bar widgets live in `bar.layout.<section>`. The sections are `left`,
   `centerBegin`, `center`, `centerEnd`, `tray` and `right`. `tray` is
   drawn inside the tray's drawer, after the app icons, and shows only while
   `fristad.tray` is on the bar; it cannot hold the tray itself.
2. Settings are inline on the entry. No `config:` sub-object, no
   merge layers.
3. Built-in widget ids are namespaced (`fristad.clock`, `fristad.audio`, …).
4. `idle.screensaver` and `idle.lock` are seconds since user idle began.
5. `version: 1` is required.

The bar's sections run along it in the order `left`, `centerBegin`, `center`, `centerEnd`, `right`. `center` is a box in the middle of the bar whose widgets are centered as one group; `centerBegin` and `centerEnd` hang off its two edges and move out as it grows. An empty box takes no room, so the two meet in the middle of the bar. While a widget is dragged, the other widgets make room for it where it would land, and it gives up its own room unless it would land back there; the box shows as an outline, or a line across the bar when empty, that it can be dropped into or beside, and grows to take in a widget that would land in it. A drop within the bar's thickness of an empty box's middle lands in it. The tray's drawer, which opens while a widget is dragged, holds the tray section the same way: it shows as an outline, or a line when empty, and a drop over it, or within half the bar's thickness of it, lands in it. A layout written from elsewhere during a drag (`fristad bar move`, a hand edit) that moves widgets about makes the drag let go, and the layout stays as written.

`config/fristad/shell.json` describes the fresh-install state. When no
user `shell.json` exists, defaults are used verbatim. Once the user
customizes, `shell.json` is canonical — there is no deep-merge.

`shell.json` is shell configuration; theme tokens live in `shell.toml`
(next section). Both are current — they answer different questions. A
machine-level `~/.config/fristad/shell.toml` is watched live by the
shell and its keys win over the active theme's `shell.toml`, so
overrides like `fristad display text size` survive theme switches.

## bar.toml

`~/.config/fristad/bar.toml` is the user-facing bar settings file; the shipped defaults live in `config/fristad/bar.toml`. It chooses the bar style, visibility, clock format, and which built-in widgets are shown, without touching `shell.json`. Colors, sizes, and fonts still come from the active theme's `shell.toml`. A missing, empty, or invalid file falls back to the built-in defaults safely: syntax errors use the full defaults, and an invalid individual value falls back to that key's default while valid keys still apply.

```toml
[appearance]
# "opaque", "glassy", "none" (upstream transparent), or "floating-islands"
style = "none"
# "always" or "autohide" (top-edge reveal; fullscreen hides in both)
visibility = "always"
primary-monitor-only = true

[clock]
format = "dddd HH:mm"
format-alt = "d MMMM 'W'ww yyyy"

[widgets]
menu = true
workspaces = true
active-window = true
clock = true
media = true
system-monitor = true
tray = true
network = true
bluetooth = true
audio = true
battery = true
notifications = true
power = true
```

All upstream bar styles are kept as user settings, alongside `floating-islands` (alias `islands`), which renders the same three widget groups as separated rounded pills with gaps, no full-width background, and no reserved exclusion zone so windows reach the screen edge behind them. Style changes are applied at the next shell start; widget toggles and clock format reload live. `autohide` tucks the bar off-screen until the pointer dwells at the top edge, and keeps it revealed while a bar panel is open. The bar is drawn on the primary monitor only and follows monitor hotplug and primary changes at runtime; `primary-monitor-only = false` restores a bar on every screen. There is deliberately no updates indicator.

The default widget layout is left: Fristad logo/menu, workspaces, active window title; center: clock (click opens the calendar); right: MPRIS media (only while playing, click opens controls), CPU/RAM/temperature readout (click opens btop), tray, network, bluetooth, audio, battery, notification bell (click opens history and the do-not-disturb toggle), and power menu. The `battery` toggle controls the battery/power-profile panel (`fristad.power`), and `power` controls the session power menu (`fristad.power-menu`). If a user has their own `shell.json`, its `bar.layout` still arranges widgets and `bar.toml` toggles filter out disabled widgets; the updates indicator is never shown.

## Theme tokens

Shell QML must qualify the palette singleton because Qt 6.12 introduces its own `Color` type. Import `qs.Commons` with an alias and use `Commons.Color` for palette properties and signal connections:

```qml
import QtQuick
import qs.Commons
import qs.Commons as Commons

Rectangle {
  color: Commons.Color.background
}
```

The unqualified import can remain for `Style`, `Util`, and `Border`.

See [`theming.md`](theming.md) for the full theme/template workflow,
including generated `*.tpl` files, gradient helpers, and shell border syntax.

Themes ship colors in `themes/<name>/colors.toml` and surface roles +
sizing in `themes/<name>/shell.toml`. Defaults are generated from
`default/themed/shell.toml.tpl`; a theme may also drop a hand-written
`shell.toml` next to its `colors.toml` to replace the generated file,
or override a single section with `shell.<section>.toml`, merged in by
`fristad-theme-set-templates` (see [`theming.md`](theming.md)).

`colors.toml` uses `foreground` and `background` for the foundational
text/background palette, exposed to QML as `Commons.Color.foreground` and
`Commons.Color.background`.

The shell exposes these tokens to QML via three singletons in
`qs.Commons`:

- `Color` — palette (`foreground`, `background`, `accent`, `urgent`)
  and per-surface roles (`Commons.Color.bar.*`, `Commons.Color.popups.*`,
  `Commons.Color.tooltip.*`, `Commons.Color.notifications.*`, `Commons.Color.menu.*`,
  `Commons.Color.polkit.*`, `Commons.Color.lock.*`, `Commons.Color.imagePicker.*`). Clipboard
  and emojis share `Commons.Color.menu.*`; the `[launcher]` section is consumed
  by the launcher outside shell QML.
- `Style` — structural tokens (`cornerRadius`), shared interactive
  state tokens/helpers, spacing (`Style.spacing.*` / `Style.space(px)`),
  the type scale (`Style.font.*`), bar dimensions
  (`Style.bar.sizeHorizontal` / `Style.bar.sizeVertical`), and motion:
  `Style.duration(ms)`, which every animation length goes through and which returns 0 when `fristad toggle animations` has turned Hyprland's animations off (`Style.reduceMotion`), and `Style.easeOut`, the strong ease-out curve (`cubic-bezier(0.23, 1, 0.32, 1)`) for movement and entrances, used as `easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut`. [`agents/skills/motion.md`](../agents/skills/motion.md) has the rules for using them.
- `Border` — border-spec helpers for QML surfaces. Use with
  `BorderSurface` from `qs.Ui` when a border should honor shell theme
  gradients or per-side widths. `Commons.Color.<section>.border` is only the
  flat-color fallback for code that cannot render a real border.

### Interactive states

`[controls]` standardizes reusable control chrome (buttons, dropdowns,
tab strips, etc.) around four states: `normal`, `hover-cursor`, `focus`,
and `selected`. State colors and border tokens accept palette roles
(`foreground`, `accent`, `urgent`, `background`) or hex strings; border
values may also be gradients. Fill alpha applies to the state color;
border alpha applies to the state's border token.

Surfaces like `[menu]`, `[launcher]`, and `[image-picker]` define
their own `selected-*` tokens and do **not** inherit from `[controls]`.
`[controls]` only governs the shared button/dropdown chrome.

| State | Color token | Fill alpha | Border token | Border width | Border alpha |
|-------|-------------|------------|--------------|--------------|--------------|
| Normal idle chrome | `normal-color` | `normal-fill-alpha` | `normal-border` | `normal-border-width` | `normal-border-alpha` |
| Hover / keyboard cursor | `hover-cursor-color` | `hover-cursor-fill-alpha` | `hover-cursor-border` | `hover-cursor-border-width` | `hover-cursor-border-alpha` |
| Qt activeFocus | `focus-color` | `focus-fill-alpha` | `focus-border` | `focus-border-width` | `focus-border-alpha` |
| Persistent selected/current | `selected-color` | `selected-fill-alpha` | `selected-border` | `selected-border-width` | `selected-border-alpha` |

The template ships `focus-*` adjacent to `hover-cursor-*` with the same
values so mouse hover, keyboard cursor, and tab focus read identically.
Themes that want focus to stand out override the `focus-*` keys.

Border widths are the theme-level on/off switches for state borders; set
a width to `0` to keep the fill while removing that state border. The
default keeps selected borders off globally (`selected-border-width =
0`); explicitly bordered controls keep their normal border when selected.

```toml
[controls]
# Accent-tinted cursor/focus, foreground-tinted selected state.
hover-cursor-color = "accent"
focus-color        = "accent"
selected-color     = "foreground"
focus-border       = "rgba(33ccffee) rgba(00ff99ee) 45deg"

# Keep selected fills but remove selected-state borders.
selected-border-width = 0
```

Momentary fills use `pressed-fill-alpha` for button press feedback and
`selection-fill-alpha` for text selection. Themes may also provide
`pressed-color` or `selection-color`; they fall back to hover-cursor and
foreground respectively.

The section was previously named `[style]`. Hand-written theme
`shell.toml` files using the old name still apply — the parser accepts
both `[controls]` and `[style]`.

### Spacing

`[spacing] scale` multiplies the shell's shared margins, gaps, padding,
control sizes, and panel dimensions. The default is `1.0`; values above
`1.0` create more breathing room while values below `1.0` make controls
dense. By default `scale-with-font = true`, so increasing `[font]
base-size` also scales buttons, popup widths, row heights, and panel
padding proportionally.

```toml
[spacing]
scale = 1.15
scale-with-font = true  # grow controls and panels with [font] base-size
```

QML components should prefer semantic tokens where possible:

| Token | Default use |
|-------|-------------|
| `Style.spacing.controlPaddingX` / `controlPaddingY` | Button and tooltip padding |
| `Style.spacing.inputPaddingY` | Text-field vertical padding |
| `Style.spacing.controlHeight` / `popupRowHeight` | Dropdown and number-field row heights |
| `Style.spacing.dropdownWidth` / `searchableDropdownWidth` / `numberFieldWidth` | Default field widths |
| `Style.spacing.searchablePopupMinHeight` | Minimum searchable dropdown popup height |
| `Style.spacing.controlGap` | Gap between icon and label inside controls |
| `Style.spacing.labelGap` | Label-to-control and compact list gaps |
| `Style.spacing.rowGap` / `rowPaddingX` | Form rows and list row content |
| `Style.spacing.panelGap` / `panelPadding` | Panel section spacing and interior padding |
| `Style.spacing.popupPadding` | Popout interior padding |

Popout placement deliberately follows Hyprland's `general:gaps_out`
(`Style.gapsOut`) so panels align with tiled windows. Use a theme's
`hyprland.lua` to change that outer alignment; `[spacing]` controls the
interior breathing room.

For one-off proportional constants, use `Style.space(px)` to preserve the
old default at scale `1.0` and `base-size = 12` while still responding to
the theme scale and font scale. Use `Style.spaceReal(px)` only for
fractional geometry that should not be rounded, such as bar widget text
margins. Themes can override any semantic token directly in `[spacing]`,
e.g.:

```toml
[spacing]
scale = 1.0
panel-padding = 22
row-gap = 10
```

### Typography

`[font] base-size` is the rem root for the scale. Every
`Style.font.<token>` derives from it via a fixed multiplier, so
bumping `base-size` rescales the whole shell proportionally:

| Token                 | Multiplier | Default |
|-----------------------|------------|---------|
| `Style.font.caption`      | 0.833 | 10 |
| `Style.font.bodySmall`    | 0.917 | 11 |
| `Style.font.body`         | 1.0   | 12 |
| `Style.font.subtitle`     | 1.083 | 13 |
| `Style.font.title`        | 1.167 | 14 |
| `Style.font.heading`      | 1.333 | 16 |
| `Style.font.display`      | 2.0   | 24 |
| `Style.font.displayLarge` | 2.333 | 28 |
| `Style.font.iconSmall`    | bodySmall | 11 |
| `Style.font.icon`         | title     | 14 |
| `Style.font.iconLarge`    | 1.5       | 18 |

A theme can either scale everything by tweaking `base-size`:

```toml
[font]
base-size = 13   # roomier
```

…or pin individual tokens for stylistic emphasis without affecting
the rest of the scale:

```toml
[font]
base-size = 12
heading       = 20
display-large = 36
```

Recognized override keys: `base-size`, `caption`, `body-small`,
`body`, `subtitle`, `title`, `heading`, `display`, `display-large`,
`icon-small`, `icon`, `icon-large`.

`base-size` has no upper clamp; the shell only floors it at **1px** to
avoid nonsensical zero/negative sizes. Per-token overrides aren't clamped
either. The shell font family is the fontconfig `monospace` alias —
themes don't set it, the user does via `fristad font set <name>`.

### Bar size

`[bar] size-horizontal` / `size-vertical` set the cross-axis dimension
of top/bottom and left/right bars respectively, measured at the default
12px font base. By default `scale-with-font = true`, so increasing
`[font] base-size` also increases the bar's cross-axis size:

```toml
[bar]
scale-with-font = true
size-horizontal = 26   # top/bottom bar height at base-size 12
size-vertical   = 28   # left/right bar width at base-size 12
```

Set `scale-with-font = false` to keep those bar sizes as fixed pixels.

A panel with a camera cutout (a notch) at its top keeps a top bar out of it: the bar is never shorter than the cutout, and its three center sections sit beside the right one. Fristad knows no panel's cutout itself; the platform's own package describes them in `/usr/share/fristad-platform/display-cutouts.json`, a fixed path no environment variable moves (see [file-layout.md](file-layout.md#platform-root)):

```json
{ "panels": [ { "connector": "eDP", "width": 3024, "height": 1964, "top": 64 } ] }
```

A panel matches a screen whose connector name starts with `connector` and whose mode, as `hyprctl monitors` reports it, is `width` x `height` physical pixels, at any scale; `top` is the physical rows the cutout covers. On such a panel, `[bar] notch-height` (logical pixels, not scaled with the font) sets the floor by hand. The bar reads the file when the shell starts and whenever it changes; a file installed where its directory didn't exist yet (the platform root itself, on a first install) is read at the next shell start.

Until Hyprland reports a screen's mode, a top bar there waits to appear if a description names the screen's connector, unless the logical size times Qt's whole-number scale already matches a panel. It then appears at its floor rather than growing once windows are laid out, and never guesses a floor for a panel nothing describes. After two seconds without a mode it appears without a floor. Notifications clear the bar as thick as it is on their screen. A widget's `shell.bar` gives the same through `barSizeFor(screenName)` and the `barSizes` map (screen name to thickness); its `barSize` stays the configured size, which the widgets are drawn at.

## Custom bar modules

If a built-in widget is overkill, declare a one-off module inline in
`bar.layout.<section>`:

```json
{ "id": "vpn", "type": "command", "exec": "~/.config/fristad/bar/scripts/vpn-status",
  "interval": 5, "tooltip": "VPN", "onClick": "nm-connection-editor" }
```

Output is plain text or Waybar-style JSON (`{ "text": ..., "tooltip": ..., "class": ... }`).

For a custom QML widget:

```json
{ "id": "gpu", "type": "qml" }
```

Then `~/.config/fristad/bar/modules/gpu.qml` (or set `source` to point
elsewhere). The module is an `Item` and receives `bar`, `moduleName`,
`settings` properties. `bar` exposes `foreground` / `background` /
`urgent` / `fontFamily` / `position` / `vertical` / `barSize`, plus
`run(cmd)`, `showTooltip(t, s)` / `hideTooltip(t)`,
`requestPopout(o)` / `releasePopout(o)`. To shell-quote arguments for
`run`, use `Util.shellQuote(v)` from `qs.Commons`.

A module that declares `property string fixedEdge` also receives the edge of itself that stays put when it grows, set by how its section is anchored. Widgets that extend `BarWidget` from `qs.Ui` declare it already.

- `"start"` (left, or top on a vertical bar): the left section and `centerEnd`, and the last widget in the center box when it holds more than one, which grows away from the middle as `centerEnd`'s do
- `"end"`: the right section and `centerBegin`, the first widget in the center box when it holds more than one, and all three center sections where a display notch has moved them beside the right one
- `"center"`: the rest of the center box, and a widget alone in it, which grow both ways

Widgets in the tray section grow from the edge the tray keeps its pinned icons against, beside which its drawer opens the section: `"start"` where the tray's own edge is `"start"`, and `"end"` otherwise.

Put content that grows, such as a drawer or a peek, on the side away from that edge so whatever is already showing keeps its place under the pointer.

A widget keeps running when it moves to another section, whether dragged or moved by a config write: each bar surface keeps one instance per layout entry and hands it to the section that shows it. A drag moves the very instance dragged; a config written elsewhere says nothing of which of two identical entries moved, so those two may trade instances. Its `fixedEdge` and `settings` change in place, so bind to them rather than reading them once. A widget is built again only when it is added to the layout, when the bar turns between horizontal and vertical, and, for a custom module, when its entry changes.
