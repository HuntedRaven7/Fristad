#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

# Every bundled theme applies: each built-in template renders from the theme's
# colors.toml with no placeholder left unresolved, and the generated configs
# with a machine-readable format parse.

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

luac_bin=""
for candidate in luac luac5.4 luac5.1; do
  if command -v "$candidate" >/dev/null 2>&1; then
    luac_bin=$candidate
    break
  fi
done

mapfile -t themes < <(find "$ROOT/themes" -mindepth 2 -maxdepth 2 -name colors.toml -printf '%h\n' | sort)
(( ${#themes[@]} > 0 )) || fail "bundled themes exist under themes/"

for theme_dir in "${themes[@]}"; do
  theme=${theme_dir##*/}
  home="$test_tmp/$theme"
  next="$home/.local/state/fristad/current/next-theme"
  mkdir -p "$next" "$home/.config/fristad/themed"
  cp -R "$theme_dir/." "$next/"

  HOME="$home" XDG_STATE_HOME="$home/.local/state" FRISTAD_PATH="$ROOT" PATH="$ROOT/bin:$PATH" \
    "$ROOT/bin/fristad-theme-set-templates" >"$test_tmp/$theme.log" 2>&1 ||
    fail "$theme: templates render" "$(cat "$test_tmp/$theme.log")"

  for tpl in "$ROOT"/default/themed/*.tpl; do
    name=${tpl##*/}
    name=${name%.tpl}
    out="$next/$name"
    [[ -f $out ]] || fail "$theme: $name is generated"
    # A theme may ship its own copy of a generated file; only check renders.
    [[ -f $theme_dir/$name ]] && continue
    if leftover=$(grep -noE '\{\{[^}]*\}\}' "$out"); then
      fail "$theme: $name has no unresolved placeholders (missing colors.toml keys?)" "$leftover"
    fi
    case $name in
      *.json)
        python3 -c 'import json, sys; json.load(open(sys.argv[1]))' "$out" 2>"$test_tmp/err" ||
          fail "$theme: $name is valid JSON" "$(cat "$test_tmp/err")"
        ;;
      *.toml)
        python3 -c 'import sys, tomllib; tomllib.load(open(sys.argv[1], "rb"))' "$out" 2>"$test_tmp/err" ||
          fail "$theme: $name is valid TOML" "$(cat "$test_tmp/err")"
        ;;
      *.lua)
        if [[ -n $luac_bin ]]; then
          "$luac_bin" -p "$out" 2>"$test_tmp/err" || fail "$theme: $name is valid Lua" "$(cat "$test_tmp/err")"
        fi
        ;;
    esac
  done

  [[ -f $theme_dir/preview.png ]] || fail "$theme: ships preview.png"
  compgen -G "$theme_dir/backgrounds/*" >/dev/null || fail "$theme: ships at least one background"
done

pass "all ${#themes[@]} bundled themes render every template, completely, into configs that parse"
[[ -n $luac_bin ]] || skip "luac not installed; Lua configs were not parsed"
