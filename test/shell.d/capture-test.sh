#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

bin="$test_tmp/bin"
home="$test_tmp/home"
mkdir -p "$bin" "$home"

cat >"$bin/fristad-notification-send" <<'SH'
#!/bin/bash
printf '%s\n' "$*" >>"${NOTIFY_LOG:-/dev/null}"
SH

cat >"$bin/grim" <<'SH'
#!/bin/bash
printf 'grim:%s\n' "$*" >>"${GRIM_LOG:-/dev/null}"
: >"${@: -1}"
SH

cat >"$bin/wl-copy" <<'SH'
#!/bin/bash
printf 'wl-copy:%s\n' "$*" >>"${WL_COPY_LOG:-/dev/null}"
cat >"${WL_COPY_OUT:-/dev/null}"
SH

cat >"$bin/flatpak" <<'SH'
#!/bin/bash
printf '%s\n' "$*" >>"${FLATPAK_LOG:-/dev/null}"
SH

cat >"$bin/fristad-capture-region" <<'SH'
#!/bin/bash
printf '10,20 300x200'
SH

chmod +x "$bin"/*

export HOME="$home"
export PATH="$bin:$ROOT/bin:$PATH"
export FRISTAD_PATH="$ROOT"

# --toggle-audio persists the choice for the next recording and never asks for
# a Videos directory or starts a recorder on its own.
notify="$test_tmp/notify"
state="$test_tmp/state/fristad/capture/recording-audio"
: >"$notify"
XDG_STATE_HOME="$test_tmp/state" NOTIFY_LOG="$notify" \
  "$ROOT/bin/fristad-capture-screenrecording" --toggle-audio
[[ $(<"$state") == "true" ]] || fail "toggling recording audio turns it on"
grep -qi 'audio on' "$notify" || fail "toggling audio on notifies the user"
: >"$notify"
XDG_STATE_HOME="$test_tmp/state" NOTIFY_LOG="$notify" \
  "$ROOT/bin/fristad-capture-screenrecording" --toggle-audio
[[ $(<"$state") == "false" ]] || fail "toggling recording audio again turns it off"
grep -qi 'audio off' "$notify" || fail "toggling audio off notifies the user"
XDG_STATE_HOME="$test_tmp/state" NOTIFY_LOG="$notify" \
  "$ROOT/bin/fristad-capture-screenrecording" --status || true
[[ $(<"$state") == "false" ]] || fail "--status never changes the recording audio choice"
pass "screenrecording audio toggle persists and reports its state"

# Gradia screenshots land in ~/Pictures/Screenshots, are copied to the clipboard
# by default, and open in the Flathub Gradia package with --screenshot-file.
grim_log="$test_tmp/grim"
copy_log="$test_tmp/copy"
flatpak_log="$test_tmp/flatpak"
: >"$grim_log" : >"$copy_log" : >"$flatpak_log"
GRIM_LOG="$grim_log" WL_COPY_LOG="$copy_log" FLATPAK_LOG="$flatpak_log" \
  "$ROOT/bin/fristad-capture-screenshot" region
grep -qF "grim:-g 10,20 300x200 $home/Pictures/Screenshots/" "$grim_log" ||
  fail "Gradia region screenshots capture the picked geometry into Pictures/Screenshots" "$(<"$grim_log")"
grep -qF 'wl-copy:--type image/png' "$copy_log" ||
  fail "screenshots copy the PNG to the clipboard by default" "$(<"$copy_log")"
grep -qF "run be.alexandervanhee.gradia --screenshot-file=$home/Pictures/Screenshots/" "$flatpak_log" ||
  fail "screenshots open in the Flathub Gradia editor" "$(<"$flatpak_log")"
pass "Gradia region screenshots save under Pictures/Screenshots and copy to the clipboard"

: >"$grim_log" : >"$flatpak_log"
GRIM_LOG="$grim_log" WL_COPY_LOG="$copy_log" FLATPAK_LOG="$flatpak_log" \
  "$ROOT/bin/fristad-capture-screenshot" fullscreen save
grep -qF "grim:$home/Pictures/Screenshots/" "$grim_log" ||
  fail "fullscreen screenshots capture the whole monitor" "$(<"$grim_log")"
[[ ! -s $flatpak_log ]] || fail "saving a screenshot does not open Gradia"
pass "Gradia fullscreen save path skips the editor"

: >"$grim_log"
GRIM_LOG="$grim_log" WL_COPY_LOG="$copy_log" FLATPAK_LOG="$flatpak_log" \
  "$ROOT/bin/fristad-capture-screenshot" windows
grep -qF "grim:-g 10,20 300x200 $home/Pictures/Screenshots/" "$grim_log" ||
  fail "window screenshots capture the selected window geometry" "$(<"$grim_log")"
pass "Gradia window screenshots use the same picker and save path"

# Capture and clipboard chords declared in Lua must exist, name the commands
# that implement them, and never collide with an existing chord.
bindings=()
for file in "$ROOT"/default/hypr/bindings/*.lua; do
  while IFS= read -r line; do
    bindings+=("$line")
  done < <(grep -E '^o\.bind(_toggle)?\("[^"]+' "$file")
done

# New chords must each appear exactly once across every binding file, so none
# silently overrides an existing shortcut.
new_chords=(
  'ALT + SHIFT + PRINT'
  'SUPER + ALT + PRINT'
  'SUPER + SHIFT + PRINT'
  'SUPER + CTRL + ALT + PRINT'
  'SUPER + SHIFT + ALT + PRINT'
  'SUPER + SHIFT + CTRL + PRINT'
  'SUPER + SHIFT + CTRL + V'
  'SUPER + CTRL + ALT + V'
)
for chord in "${new_chords[@]}"; do
  count=$(grep -rhF "o.bind(\"$chord\"" "$ROOT/default/hypr/bindings/" | wc -l)
  (( count == 1 )) || fail "the chord $chord is bound $count times instead of once"
done

for expected in \
  'Screenshot region.*fristad-capture-screenshot region' \
  'Screenshot window.*fristad-capture-screenshot windows' \
  'Screenshot fullscreen.*fristad-capture-screenshot fullscreen' \
  'Screenrecording fullscreen.*fristad-capture-screenrecording --fullscreen' \
  'Screenrecording with desktop audio.*fristad-capture-screenrecording --with-desktop-audio' \
  'Toggle screenrecording audio.*fristad-capture-screenrecording --toggle-audio' \
  'Clipboard history search.*fristad-clipboard-history"' \
  'Clear clipboard history.*fristad-clipboard-history --clear'; do
  matched=0
  for line in "${bindings[@]}"; do
    if [[ $line =~ $expected ]]; then
      matched=1
      break
    fi
  done
  (( matched )) || fail "a binding declares $expected"
done
pass "Gradia, wf-recorder and cliphist bindings are present without chord collisions"

grep -qF -- 'be\\.alexandervanhee\\.gradia' "$ROOT/default/hypr/apps/capture.lua" ||
  fail "Gradia has a capture window rule"
pass "Gradia runs as a floating capture window"
