#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

require_command jq

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

mkdir -p "$TMPDIR/bin" "$TMPDIR/.config/qtengine" "$TMPDIR/.config/fristad" "$TMPDIR/dotfiles"
export HOME="$TMPDIR"
export XDG_CONFIG_HOME="$TMPDIR/.config"
LOG="$TMPDIR/calls.log"

cp "$ROOT/config/qtengine/config.json" "$TMPDIR/dotfiles/qtengine.json"
ln -s "$TMPDIR/dotfiles/qtengine.json" "$TMPDIR/.config/qtengine/config.json"

cat >"$TMPDIR/bin/gsettings" <<'SH'
#!/bin/bash
if [[ $1 == "get" ]]; then
  printf "'1.0'\n"
elif [[ $1 == "set" ]]; then
  printf '%s\n' "$*" >>"$GSETTINGS_LOG"
fi
SH
cat >"$TMPDIR/bin/fristad-display-text-size" <<'SH'
#!/bin/bash
printf '%s\n' "$*" >>"$TEXTSIZE_LOG"
if [[ $# == 1 && $1 =~ ^[0-9]+$ ]]; then
  mkdir -p "$HOME/.config/fristad"
  if [[ -f "$HOME/.config/fristad/shell.toml" ]]; then
    sed -i -E "s/^base-size = .*/base-size = $1/" "$HOME/.config/fristad/shell.toml"
  else
    printf '[font]\nbase-size = %s\n' "$1" >"$HOME/.config/fristad/shell.toml"
  fi
fi
SH
chmod +x "$TMPDIR/bin"/*
export PATH="$TMPDIR/bin:$ROOT/bin:$PATH"
export GSETTINGS_LOG="$TMPDIR/gsettings.log"
export TEXTSIZE_LOG="$TMPDIR/textsize.log"

status=$("$ROOT/bin/fristad-font-scale" status)
[[ $(jq -r '.px' <<<"$status") == "12" && $(jq -r '.qt_pt' <<<"$status") == "11" ]] ||
  fail "font scale status reads the default shell and Qt sizes" "$status"
pass "font scale status reads the default shell and Qt sizes"

status=$("$ROOT/bin/fristad-font-scale" 16)
[[ $(jq -r '.qt_pt' <<<"$status") == "15" ]] || fail "16px scales Qt font from 11pt to 15pt" "$status"
jq -e '.theme.font.size == 15 and .theme.fontFixed.size == 15' "$TMPDIR/dotfiles/qtengine.json" >/dev/null ||
  fail "Qt config is updated through its dotfiles symlink"
grep -qx '16' "$TEXTSIZE_LOG" || fail "font scale drives fristad-display-text-size for shell/GTK/terminals"
[[ -L $TMPDIR/.config/qtengine/config.json ]] || fail "font scale replaced the qtengine symlink"
pass "font scale applies shell, GTK, terminal and Qt sizes together"

status=$("$ROOT/bin/fristad-font-scale" apply)
[[ $(jq -r '.qt_pt' <<<"$status") == "15" ]] || fail "apply re-syncs Qt to the current shell size" "$status"
pass "apply re-syncs Qt to the current shell size"

"$ROOT/bin/fristad-font-scale" reset >/dev/null
jq -e '.theme.font.size == 11 and .theme.fontFixed.size == 11' "$TMPDIR/dotfiles/qtengine.json" >/dev/null ||
  fail "reset restores Qt's default font size"
grep -qx 'reset' "$TEXTSIZE_LOG" || fail "reset delegates to fristad-display-text-size reset"
pass "reset restores every surface"

status=0
"$ROOT/bin/fristad-font-scale" 21 >/dev/null 2>&1 || status=$?
(( status != 0 )) || fail "font scale rejects sizes outside 9-20px"
pass "font scale rejects sizes outside 9-20px"
