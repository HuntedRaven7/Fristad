#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

ROOT="$ROOT" python3 - <<'PY' || fail "ujust catalogue is coherent and documented"
import os
import re
import sys

root = os.environ['ROOT']
justfile = os.path.join(root, 'justfile')
ujust_dir = os.path.join(root, 'ujust.d')
owned = {
    'doctor.just': {'doctor', 'fix-doctor'},
    'gaming.just': {'setup-gaming'},
    'theme.just': {'pick-theme', 'set-theme', 'list-themes', 'install-theme', 'update-themes'},
    'snapshot.just': {'create-snapshot', 'list-snapshots', 'boot-snapshot', 'restore-snapshot'},
    'install.just': {
        'setup-flathub', 'install-app', 'install-package', 'install-aur',
        'browse-aur', 'install-browser', 'install-font',
    },
}

def die(message):
    print(f'not ok - {message}', file=sys.stderr)
    sys.exit(1)

with open(justfile, encoding='utf-8') as fh:
    root_text = fh.read()
if "import 'ujust.d/*.just'" not in root_text:
    die('justfile imports the whole ujust.d catalogue')
if not re.search(r'(?m)^# .+\ndefault:', root_text):
    die('the default recipe has a one-line description')

recipe_re = re.compile(r'^([a-z][a-z0-9_-]*)(?: .*)?:$')
alias_re = re.compile(r'^alias ([a-z][a-z0-9_-]*) := ([a-z][a-z0-9_-]*)$')

recipes = {}
descriptions = {}
bodies = {}
for name in sorted(os.listdir(ujust_dir)):
    if not name.endswith('.just'):
        continue
    path = os.path.join(ujust_dir, name)
    with open(path, encoding='utf-8') as fh:
        lines = fh.read().splitlines()
    for i, line in enumerate(lines):
        match = recipe_re.match(line)
        if not match:
            continue
        recipe = match.group(1)
        if recipe in recipes:
            die(f'duplicate recipe {recipe} in {name}')
        description = lines[i - 1] if i > 0 else ''
        if not re.match(r'^# [A-Z].+[^.]$', description):
            die(f'recipe {recipe} in {name} lacks a one-line description directly above it')
        recipes[recipe] = name
        descriptions[recipe] = description[2:]
        body = []
        for body_line in lines[i + 1:]:
            if body_line.strip() == '' or body_line.lstrip().startswith('#'):
                continue
            if recipe_re.match(body_line) or alias_re.match(body_line):
                break
            body.append(body_line.strip())
        bodies[recipe] = body
        if not body:
            die(f'recipe {recipe} in {name} has no body')
        for command in body:
            bare = command.lstrip('@')
            if not bare.startswith('fristad-'):
                die(f'recipe {recipe} in {name} does not delegate to a fristad-* internal: {command}')

for name, expected in owned.items():
    path = os.path.join(ujust_dir, name)
    if not os.path.isfile(path):
        die(f'missing owned catalogue file {name}')
    found = {recipe for recipe, origin in recipes.items() if origin == name}
    if found != expected:
        die(f'{name} recipe set drifted: expected {sorted(expected)}, found {sorted(found)}')

# Aliases must point at real recipes and never collide with any recipe name.
aliases = {}
for line in root_text.splitlines():
    match = alias_re.match(line)
    if match:
        alias, target = match.group(1), match.group(2)
        if alias in aliases:
            die(f'duplicate alias {alias} in justfile')
        if target not in recipes:
            die(f'alias {alias} points at unknown recipe {target}')
        if alias in recipes:
            die(f'alias {alias} collides with a recipe in {recipes[alias]}')
        aliases[alias] = target

# Core user-facing surfaces from #28 and #44 must be present.
required_internals = (
    'fristad-update', 'fristad-doctor', 'fristad-snapshot create',
    'fristad-snapshot list', 'fristad-snapshot restore',
    'fristad-theme-switcher', 'fristad-theme-set', 'fristad-theme-list',
    'fristad-setup-gaming', 'fristad-pkg-add', 'fristad-pkg-aur-add',
    'fristad-flatpak-ensure-flathub',
)
all_bodies = '\n'.join(line for body in bodies.values() for line in body)
for internal in required_internals:
    if internal not in all_bodies:
        die(f'no recipe wraps {internal}')

for forbidden in ('omarchy-', 'omarchy.org', 'flatpak install ', 'pacman -S '):
    if forbidden in all_bodies or forbidden in root_text:
        die(f'catalogue contains forbidden or duplicated logic: {forbidden}')

print(f'ok - {len(recipes)} recipes documented, {len(aliases)} aliases valid, all delegate to fristad-*')
PY
pass "ujust catalogue is coherent, documented and delegates to fristad-* internals"

if command -v just >/dev/null 2>&1; then
  scratch=$(mktemp -d)
  trap 'rm -rf "$scratch"' EXIT
  cp "$ROOT/justfile" "$scratch/"
  cp -a "$ROOT/ujust.d" "$scratch/"
  (cd "$scratch" && just --list --unsorted) >"$scratch/list"
  grep -q 'setup-gaming' "$scratch/list" || fail "just --list shows setup-gaming" "$(cat "$scratch/list")"
  pass "just --list renders the catalogue"
fi
