#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

run_node_test <<'JS'
const cfg = requireFromRoot('shell/Commons/BarConfig.js')

// Defaults reproduce the settled layout of issue #37 exactly.
const def = cfg.defaults()
assertEqual(def.appearance.style, 'none', 'bar defaults to the upstream clear style')
assertEqual(def.appearance.visibility, 'always', 'bar defaults to always visible')
assertEqual(def.appearance.primaryMonitorOnly, true, 'bar defaults to primary monitor only')
assertEqual(def.clock.format, 'dddd HH:mm', 'bar has the default clock format')
assertEqual(cfg.isIslands(def), false, 'the default style is not floating islands')

const defaultLayout = cfg.layout(def)
assertDeepEqual(defaultLayout.left.map(e => e.id),
  ['fristad.menu', 'fristad.workspaces', 'fristad.active-window'],
  'left group is logo/menu, workspaces, active window title')
assertDeepEqual(defaultLayout.center.map(e => e.id), ['fristad.clock'],
  'center group is the clock alone')
assertDeepEqual(defaultLayout.right.map(e => e.id),
  ['fristad.media', 'fristad.system-monitor', 'fristad.tray', 'fristad.network',
   'fristad.bluetooth', 'fristad.audio', 'fristad.power', 'fristad.notification-bell',
   'fristad.power-menu'],
  'right group is media, system monitor, tray, network, bluetooth, audio, battery, bell, power')
assert(!JSON.stringify(defaultLayout).includes('fristad.system-update'),
  'the default bar has no updates indicator')
assertEqual(defaultLayout.center[0].format, def.clock.format, 'clock uses the configured format')
assertDeepEqual(Object.keys(defaultLayout),
  ['left', 'centerBegin', 'center', 'centerEnd', 'right', 'tray'],
  'layout covers all six bar sections')

// Style and visibility settings, including upstream styles and islands.
for (const [raw, normalized] of [
  ['opaque', 'opaque'], ['glassy', 'glassy'], ['none', 'none'],
  ['transparent', 'none'], ['floating-islands', 'floating-islands'],
  ['islands', 'floating-islands'], ['FLOATING-ISLANDS', 'floating-islands']
]) {
  assertEqual(cfg.normalizeStyle(raw), normalized, `bar accepts style ${raw}`)
}
assertEqual(cfg.normalizeStyle('bogus'), '', 'bar rejects an unknown style')
assertEqual(cfg.normalizeVisibility('always'), 'always', 'bar accepts always visibility')
assertEqual(cfg.normalizeVisibility('autohide'), 'autohide', 'bar accepts autohide visibility')
assertEqual(cfg.normalizeVisibility('hidden'), '', 'bar rejects an unknown visibility')
assert(cfg.isIslands(cfg.parse('[appearance]\nstyle = "islands"\n').settings),
  'islands alias enables floating islands')

// A valid config overrides just the keys it sets.
const parsed = cfg.parse(`
[appearance]
style = "floating-islands"
visibility = "autohide"
[clock]
format = "HH:mm"
[widgets]
media = false
power = false
`)
assertDeepEqual(parsed.errors, [], 'a valid bar.toml parses without errors')
assertEqual(parsed.settings.appearance.style, 'floating-islands', 'style override applies')
assertEqual(parsed.settings.appearance.visibility, 'autohide', 'visibility override applies')
assertEqual(parsed.settings.clock.format, 'HH:mm', 'clock format override applies')
assertEqual(parsed.settings.clock.formatAlt, def.clock.formatAlt, 'unset clock keys keep defaults')
assertEqual(parsed.settings.widgets.media, false, 'media toggle applies')
assertEqual(parsed.settings.widgets.power, false, 'power toggle applies')
assertEqual(parsed.settings.widgets.clock, true, 'unset widget toggles keep defaults')
const toggled = cfg.layout(parsed.settings)
assert(!toggled.right.some(e => e.id === 'fristad.media'), 'media off removes the media widget')
assert(!toggled.right.some(e => e.id === 'fristad.power-menu'), 'power off removes the power menu')
assert(toggled.right.some(e => e.id === 'fristad.power'), 'battery stays when only power is off')
assert(toggled.center.some(e => e.id === 'fristad.clock' && e.format === 'HH:mm'),
  'clock entry carries the configured format')
assertDeepEqual(toggled.left, defaultLayout.left, 'widget toggles do not disturb the left group order')

// Invalid values fall back per key, without losing valid settings.
const badValues = cfg.parse(`
[appearance]
style = "nope"
visibility = "sometimes"
primary-monitor-only = "yes"
[clock]
format = 42
[widgets]
tray = "false"
weather = true
`)
assert(badValues.errors.length > 0, 'invalid values are reported')
assertEqual(badValues.settings.appearance.style, def.appearance.style, 'bad style falls back to default')
assertEqual(badValues.settings.appearance.visibility, def.appearance.visibility, 'bad visibility falls back to default')
assertEqual(badValues.settings.appearance.primaryMonitorOnly, true, 'bad boolean falls back to default')
assertEqual(badValues.settings.clock.format, def.clock.format, 'bad clock format falls back to default')
assertEqual(badValues.settings.widgets.tray, true, 'bad widget toggle falls back to default')
assert(!Object.prototype.hasOwnProperty.call(badValues.settings.widgets, 'weather'),
  'unknown widget keys are ignored')

// Syntax errors and empty content fall back to full defaults safely.
for (const broken of [
  '',
  '   \n# just a comment\n',
  'style = "none"\n',
  '[appearance\nstyle = "none"\n',
  '[appearance]\nstyle = "unterminated\n',
  '[appearance]\nstyle\n',
  '[appearance]\nstyle = "none"\nstyle = "glassy"\n',
  '[widgets]\nmenu = maybe\n'
]) {
  const result = cfg.parse(broken)
  assertDeepEqual(result.settings, def, `invalid input falls back to defaults: ${JSON.stringify(broken)}`)
}

// Comments and quoted values with # do not break parsing.
const commented = cfg.parse(`
# Fristad bar
[clock]
format = "HH:mm # local" # a trailing comment
`)
assertDeepEqual(commented.errors, [], 'comments parse cleanly')
assertEqual(commented.settings.clock.format, 'HH:mm # local', 'a # inside a quoted string is kept')

// Primary monitor selection survives hotplug and a changing primary.
const screens = [{ name: 'eDP-1' }, { name: 'DP-1' }, { name: 'HDMI-A-1' }]
const initial = [
  { id: 0, name: 'eDP-1', lastIpcObject: {} },
  { id: 1, name: 'DP-1', lastIpcObject: {} }
]
assertEqual(cfg.primaryMonitorName(initial, screens), 'eDP-1', 'the lowest-id output is primary by default')
assertEqual(cfg.primaryMonitorName([
  { id: 0, name: 'eDP-1', lastIpcObject: {} },
  { id: 1, name: 'DP-1', lastIpcObject: { primary: true } }
], screens), 'DP-1', 'an explicitly primary output wins')
assertEqual(cfg.primaryMonitorName([{ id: 1, name: 'DP-1', lastIpcObject: {} }], screens),
  'DP-1', 'unplugging the primary moves the bar to the remaining output')
assertEqual(cfg.primaryMonitorName(initial.concat([{ id: 2, name: 'HDMI-A-1', lastIpcObject: {} }]),
  screens), 'eDP-1', 'plugging in another monitor keeps the existing primary')
assertEqual(cfg.primaryMonitorName([], screens), 'eDP-1', 'no Hyprland monitors yet falls back to the first screen')
assertEqual(cfg.primaryMonitorName(null, null), '', 'missing monitor lists are tolerated')

// Id/key round-trip for the toggle filter in shell.qml.
for (const key of Object.keys(def.widgets)) {
  assertEqual(cfg.widgetKeyForId(cfg.widgetId(key)), key, `widget id for ${key} round-trips`)
}
JS
