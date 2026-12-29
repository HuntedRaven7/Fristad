#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

run_node_test <<'JS'
const fs = require('fs')
const cfg = requireFromRoot('shell/Commons/BarConfig.js')

const text = fs.readFileSync(root + '/config/fristad/bar.toml', 'utf8')
const parsed = cfg.parse(text)
assertDeepEqual(parsed.errors, [], 'shipped bar.toml parses without errors')
assertDeepEqual(parsed.settings, cfg.defaults(), 'shipped bar.toml matches the built-in defaults')
assertEqual(parsed.settings.appearance.style, 'none', 'shipped bar.toml uses the upstream clear style')
assertEqual(parsed.settings.appearance.visibility, 'always', 'shipped bar.toml uses always visibility')
assertEqual(cfg.normalizeStyle('floating-islands'), 'floating-islands', 'floating islands is an available style')
assertEqual(cfg.normalizeVisibility('autohide'), 'autohide', 'autohide is an available visibility mode')
assert(!JSON.stringify(cfg.layout(parsed.settings)).includes('fristad.system-update'),
  'shipped layout has no updates indicator')

// Every widget the shell can instantiate for the default bar must exist in the
// built-in component table with a QML entry point on disk.
const source = fs.readFileSync(root + '/shell/services/ShellComponents.qml', 'utf8')
const start = source.indexOf('readonly property var components: ({') + 'readonly property var components: '.length
const end = source.indexOf('  })', start)
const body = source.slice(start, end).trim()
const components = JSON.parse((body.startsWith('(') ? body.slice(1) : body).replace(/,\s*$/, '') + '}')

const ids = {}
for (const section of Object.values(cfg.WIDGET_SECTIONS)) {
  for (const key of section) ids[key] = cfg.widgetId(key)
}
for (const [key, id] of Object.entries(ids)) {
  const component = components[id]
  assert(!!component && component.kinds.includes('bar-widget'), `default widget ${key} (${id}) is a built-in bar widget`)
  const entry = component.entryPoints.barWidget
  assert(!!entry && fs.existsSync(root + '/shell/plugins/' + entry), `default widget ${key} has a QML entry point`)
}
JS
