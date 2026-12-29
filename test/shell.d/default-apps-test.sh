#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

mock_bin="$test_tmp/bin"
test_home="$test_tmp/home"
installed_dir="$test_tmp/installed"
install_log="$test_tmp/install-log"
terminal_log="$test_tmp/terminal-log"
notification_log="$test_tmp/notification-log"
setup_log="$test_tmp/setup-log"
browser_file="$test_tmp/browser"
mkdir -p "$mock_bin" "$test_home/.config" "$installed_dir"

cat >"$mock_bin/fristad-cmd-missing" <<'SH'
#!/bin/bash
[[ ! -e $FRISTAD_TEST_INSTALLED_DIR/$1 ]]
SH

cat >"$mock_bin/fristad-launch-floating-terminal-with-presentation" <<'SH'
#!/bin/bash
printf '%s\0' "$@" >"$FRISTAD_TEST_TERMINAL_LOG"
SH

cat >"$mock_bin/fristad-notification-send" <<'SH'
#!/bin/bash
printf '%s\0' "$@" >>"$FRISTAD_TEST_NOTIFICATION_LOG"
SH

cat >"$mock_bin/fristad-test-setup-call" <<'SH'
#!/bin/bash
printf '%s:%s\n' "${0##*/}" "$*" >>"$FRISTAD_TEST_SETUP_LOG"
[[ ${FRISTAD_TEST_SETUP_FAIL:-} != "${0##*/}" ]]
SH

cat >"$mock_bin/sudo" <<'SH'
#!/bin/bash
printf 'sudo:%s\n' "$*" >>"$FRISTAD_TEST_SETUP_LOG"
[[ ${FRISTAD_TEST_SETUP_FAIL:-} != "sudo" ]]
SH

cat >"$mock_bin/xdg-settings" <<'SH'
#!/bin/bash
case $1 in
get) [[ -f $FRISTAD_TEST_BROWSER_FILE ]] && cat "$FRISTAD_TEST_BROWSER_FILE" ;;
set)
  printf '%s\n' "$3" >"$FRISTAD_TEST_BROWSER_FILE"
  # xdg-settings only answers an entry that is installed, so leave one behind
  # for fristad-cmd-default-browser to find.
  mkdir -p "$HOME/.local/share/applications"
  printf '[Desktop Entry]\nExec=true %%U\n' >"$HOME/.local/share/applications/$3"
  ;;
esac
SH

cat >"$mock_bin/fristad-test-installer" <<'SH'
#!/bin/bash
installer=${0##*/}

if [[ $installer == "fristad-install-browser" && ${FRISTAD_TEST_REAL_BROWSER_INSTALL:-false} == "true" ]]; then
  exec "$ROOT/bin/fristad-install-browser" "$@"
fi
if [[ $installer == "fristad-install-terminal" && ${FRISTAD_TEST_REAL_TERMINAL_INSTALL:-false} == "true" ]]; then
  exec "$ROOT/bin/fristad-install-terminal" "$@"
fi
if [[ $installer == fristad-install-editor-* && ${FRISTAD_TEST_REAL_EDITOR_INSTALL:-false} == "true" ]]; then
  exec "$ROOT/bin/$installer" "$@"
fi

case $installer in
fristad-pkg-add|fristad-pkg-aur-add)
  package=$1
  printf 'pkg:%s\n' "$package" >>"$FRISTAD_TEST_INSTALL_LOG"
  case $package in
  firefox) command=firefox ;;
  zen-browser-bin) command=zen-browser ;;
  cursor-bin) command=cursor ;;
  sublime-text-4) command=subl ;;
  vim) command=vim ;;
  neovim) command=nvim ;;
  esac
  ;;
fristad-install-browser)
  selection=$1
  printf 'browser:%s\n' "$selection" >>"$FRISTAD_TEST_INSTALL_LOG"
  case $selection in
  chrome) command=flatpak ;;
  brave) command=brave ;;
  brave-origin) command=brave-origin ;;
  edge) command=microsoft-edge-stable ;;
  firefox) command=firefox ;;
  zen) command=zen-browser ;;
  ladybird) command=ladybird ;;
  esac
  ;;
fristad-install-terminal)
  command=$1
  printf 'terminal:%s\n' "$command" >>"$FRISTAD_TEST_INSTALL_LOG"
  ;;
fristad-install-editor-*)
  editor=${installer#fristad-install-editor-}
  printf 'editor:%s\n' "$editor" >>"$FRISTAD_TEST_INSTALL_LOG"
  case $editor in
  vscode) command=code ;;
  zed) command=zeditor ;;
  helix) command=helix ;;
  emacs) command=emacs ;;
  esac
  ;;
esac

[[ ${FRISTAD_TEST_INSTALL_FAIL:-false} != "true" ]] || exit 1
touch "$FRISTAD_TEST_INSTALLED_DIR/$command"
SH

for installer in \
  fristad-pkg-add \
  fristad-pkg-aur-add \
  fristad-install-browser \
  fristad-install-terminal \
  fristad-install-editor-vscode \
  fristad-install-editor-zed \
  fristad-install-editor-helix \
  fristad-install-editor-emacs; do
  ln -s fristad-test-installer "$mock_bin/$installer"
done
# fristad-install-video-decode and fristad-install-camera add flags on
# Snapdragon hardware, so the real ones would make the copied flags file
# depend on the machine running the test.
for setup_command in \
  fristad-install-chromium-copy-url \
  fristad-install-chromium-ytdlp \
  fristad-install-video-decode \
  fristad-install-camera \
  fristad-theme-set-browser; do
  ln -s fristad-test-setup-call "$mock_bin/$setup_command"
done

cat >"$mock_bin/flatpak" <<'SH'
#!/bin/bash
[[ -z ${FRISTAD_TEST_FLATPAK_LOG:-} ]] || printf '%s\n' "$*" >>"$FRISTAD_TEST_FLATPAK_LOG"
case "$1" in
info)
  app=${2:-}
  if [[ $app == com.google.Chrome && -f $FRISTAD_TEST_INSTALLED_DIR/flatpak ]]; then
    exit 0
  fi
  grep -Fxq -- "$app" "${FRISTAD_TEST_FLATPAK_INSTALLED:-/dev/null}"
  exit $?
  ;;
remotes)
  for remote in "$FRISTAD_TEST_REMOTES_DIR"/*; do
    [[ -f $remote ]] && basename "$remote"
  done
  exit 0
  ;;
remote-add)
  name=${@: -2:1}
  mkdir -p "$FRISTAD_TEST_REMOTES_DIR"
  : >"$FRISTAD_TEST_REMOTES_DIR/$name"
  exit 0
  ;;
install)
  for arg in "$@"; do
    case $arg in
    com.*|be.*|ai.*)
      printf '%s\n' "$arg" >>"${FRISTAD_TEST_FLATPAK_INSTALLED:-$FRISTAD_TEST_INSTALLED_DIR/flatpak-apps}"
      [[ $arg == com.google.Chrome ]] && touch "$FRISTAD_TEST_INSTALLED_DIR/flatpak"
      ;;
    esac
  done
  exit 0
  ;;
list)
  if [[ -n ${FRISTAD_TEST_FLATPAK_LIST:-} ]]; then
    if [[ $* == *application,origin* ]]; then
      cat "$FRISTAD_TEST_FLATPAK_LIST"
    else
      cut -f1 "$FRISTAD_TEST_FLATPAK_LIST"
    fi
  fi
  exit 0
  ;;
esac
exit 0
SH

cat >"$mock_bin/fristad-install-browser-extensions" <<'SH'
#!/bin/bash
if [[ ${1:-} == "--check" ]]; then
  [[ ${FRISTAD_TEST_BROWSER_EXTENSIONS_STALE:-false} != "true" ]]
else
  printf 'fristad-install-browser-extensions:%s\n' "$*" >>"$FRISTAD_TEST_SETUP_LOG"
fi
SH

# The real browser installer below calls the platform's post-install hook; on a
# Mac with the platform package installed that would run, so answer it here.
printf '#!/bin/bash\nexit 0\n' >"$mock_bin/fristad-lifecycle-dispatch"
chmod +x "$mock_bin"/*

export HOME="$test_home"
# The user's and system's XDG dirs would win over HOME; keep every read and write in the test sandbox.
export XDG_CONFIG_HOME="$test_home/.config" XDG_CONFIG_DIRS="$test_tmp/etc"
export XDG_DATA_HOME="$test_home/.local/share" XDG_DATA_DIRS="$test_tmp/system"
export PATH="$mock_bin:$ROOT/bin:$PATH"
export FRISTAD_PATH="$ROOT"
export FRISTAD_TEST_INSTALLED_DIR="$installed_dir"
export FRISTAD_TEST_INSTALL_LOG="$install_log"
export FRISTAD_TEST_TERMINAL_LOG="$terminal_log"
export FRISTAD_TEST_NOTIFICATION_LOG="$notification_log"
export FRISTAD_TEST_SETUP_LOG="$setup_log"
export FRISTAD_TEST_BROWSER_FILE="$browser_file"
export FRISTAD_TEST_REMOTES_DIR="$test_tmp/remotes"
mkdir -p "$FRISTAD_TEST_REMOTES_DIR"

assert_missing_opens_installer() {
  local type=$1
  local selection=$2

  : >"$terminal_log"
  "fristad-default-$type" "$selection"
  mapfile -d '' -t terminal_args <"$terminal_log"
  [[ ${terminal_args[*]} == "fristad-default-$type --install $selection" ]] ||
    fail "missing $selection opens its default installer in a terminal"
}

browser_cases=(
  'chrome flatpak browser:chrome'
  'brave brave browser:brave'
  'brave-origin brave-origin browser:brave-origin'
  'edge microsoft-edge-stable browser:edge'
  'firefox firefox browser:firefox'
  'zen zen-browser browser:zen'
  'ladybird ladybird browser:ladybird'
)

terminal_cases=(
  'alacritty Alacritty.desktop'
  'foot foot.desktop'
  'ghostty com.mitchellh.ghostty.desktop'
  'kitty kitty.desktop'
)

editor_cases=(
  'code code editor:vscode'
  'cursor cursor pkg:cursor-bin'
  'zed zeditor editor:zed'
  'sublime_text subl pkg:sublime-text-4'
  'helix helix editor:helix'
  'vim vim pkg:vim'
  'emacs emacs editor:emacs'
  'nvim nvim pkg:neovim'
)

for entry in "${browser_cases[@]}"; do
  read -r selection command installer <<<"$entry"
  assert_missing_opens_installer browser "$selection"
done
for entry in "${terminal_cases[@]}"; do
  read -r selection desktop_id <<<"$entry"
  assert_missing_opens_installer terminal "$selection"
done
for entry in "${editor_cases[@]}"; do
  read -r selection command installer <<<"$entry"
  assert_missing_opens_installer editor "$selection"
done
pass "missing defaults open visible installers for every supported app"

for entry in "${browser_cases[@]}"; do
  read -r selection command installer <<<"$entry"
  rm -f "$installed_dir/$command"
  : >"$install_log"
  fristad-default-browser --install "$selection"
  [[ $(<"$install_log") == "$installer" ]] || fail "$selection uses its browser installer"
  [[ $(fristad-default-browser) == "$selection" ]] || fail "$selection becomes the default browser after installation"
done
pass "browser defaults install every missing browser before selection"

: >"$install_log"
: >"$setup_log"
rm -f "$installed_dir/flatpak"
fristad-default-browser --install chrome >/dev/null
[[ $(<"$install_log") == "browser:chrome" ]] || fail "Chrome Flatpak uses its browser installer"
[[ $(fristad-default-browser) == "chrome" ]] || fail "Chrome becomes the default after its full installer succeeds"
pass "Chrome Flatpak installer restores the complete Fristad setup"

: >"$install_log"
: >"$setup_log"
rm -f "$installed_dir/firefox"
FRISTAD_TEST_REAL_BROWSER_INSTALL=true fristad-default-browser --install firefox >/dev/null
[[ $(<"$install_log") == "pkg:firefox" ]] || fail "Firefox browser installer installs the package"
[[ $(fristad-default-browser) == "firefox" ]] || fail "Firefox becomes the default after its full installer succeeds"
grep -Fxq 'sudo:install -d -m 0755 -o root -g root /usr/lib/firefox/distribution' "$setup_log" ||
  fail "Firefox browser installer creates its distribution directory"
grep -Fxq 'sudo:find /usr/lib/firefox/distribution -mindepth 1 -maxdepth 1 ! -user root -exec rm -rf -- {} +' "$setup_log" ||
  fail "Firefox browser installer drops non-root files from its distribution directory"
grep -Fxq "sudo:install -m 644 -o root -g root -T $ROOT/default/firefox/policies.json /usr/lib/firefox/distribution/policies.json" "$setup_log" ||
  fail "Firefox browser installer copies policies.json without following a destination symlink"
[[ -e $installed_dir/firefox ]] || fail "Firefox browser installer marks firefox installed"
pass "Firefox browser installer restores the complete Fristad setup"

: >"$install_log"
: >"$setup_log"
rm -f "$installed_dir/zen-browser"
FRISTAD_TEST_REAL_BROWSER_INSTALL=true fristad-default-browser --install zen >/dev/null
[[ $(<"$install_log") == "pkg:zen-browser-bin" ]] || fail "Zen browser installer installs the package"
[[ $(fristad-default-browser) == "zen" ]] || fail "Zen becomes the default after its full installer succeeds"
grep -Fxq 'sudo:install -d -m 0755 -o root -g root /opt/zen-browser/distribution' "$setup_log" ||
  fail "Zen browser installer creates its distribution directory"
grep -Fxq 'sudo:find /opt/zen-browser/distribution -mindepth 1 -maxdepth 1 ! -user root -exec rm -rf -- {} +' "$setup_log" ||
  fail "Zen browser installer drops non-root files from its distribution directory"
grep -Fxq "sudo:install -m 644 -o root -g root -T $ROOT/default/firefox/policies.json /opt/zen-browser/distribution/policies.json" "$setup_log" ||
  fail "Zen browser installer copies policies.json without following a destination symlink"
[[ -e $installed_dir/zen-browser ]] || fail "Zen browser installer marks zen-browser installed"
pass "Zen browser installer restores the complete Fristad setup"

fristad-default-browser zen

for entry in "${terminal_cases[@]}"; do
  read -r selection desktop_id <<<"$entry"
  rm -f "$installed_dir/$selection"
  : >"$install_log"
  fristad-default-terminal --install "$selection"
  [[ $(<"$install_log") == "terminal:$selection" ]] || fail "$selection uses the terminal installer"
  [[ $(tail -n 1 "$test_home/.config/xdg-terminals.list") == "$desktop_id" ]] ||
    fail "$selection becomes the default terminal after installation"
done
pass "terminal defaults install every missing terminal before selection"

rm -f "$installed_dir/ghostty"
if FRISTAD_TEST_REAL_TERMINAL_INSTALL=true FRISTAD_TEST_INSTALL_FAIL=true \
  fristad-default-terminal --install ghostty >"$test_tmp/terminal-install-failure" 2>&1; then
  fail "failed terminal installation returns an error"
fi
[[ $(tail -n 1 "$test_home/.config/xdg-terminals.list") == "kitty.desktop" ]] ||
  fail "failed terminal installation preserves the default terminal"
pass "failed terminal installation preserves the current default"

for entry in "${editor_cases[@]}"; do
  read -r selection command installer <<<"$entry"
  rm -f "$installed_dir/$command"
  : >"$install_log"
  fristad-default-editor --install "$selection"
  [[ $(<"$install_log") == "$installer" ]] || fail "$selection uses its editor installer"
  [[ $(fristad-default-editor) == "$command" ]] || fail "$selection becomes the default editor after installation"
done
pass "editor defaults install every missing editor before selection"

previous_editor=$(fristad-default-editor)
rm -f "$installed_dir/helix"
if FRISTAD_TEST_REAL_EDITOR_INSTALL=true FRISTAD_TEST_INSTALL_FAIL=true \
  fristad-default-editor --install helix >"$test_tmp/editor-install-failure" 2>&1; then
  fail "failed editor installation returns an error"
fi
[[ $(fristad-default-editor) == "$previous_editor" ]] || fail "failed editor installation preserves the default editor"
pass "failed editor installation preserves the current default"

: >"$install_log"
: >"$terminal_log"
fristad-default-browser zen
fristad-default-terminal kitty
fristad-default-editor nvim
[[ ! -s $install_log && ! -s $terminal_log ]] || fail "installed defaults skip installation"
pass "installed defaults are selected immediately"

# Picking an editor points every text type at the editor handler in the
# user's mimeapps.list, replacing what was there and keeping everything else.
mimeapps="$test_home/.config/mimeapps.list"
dotfiles_list="$test_tmp/dotfiles-mimeapps.list"
printf '[Added Associations]\ntext/plain=nvim.desktop;\n\n[Default Applications]\nimage/png=omaview.desktop\ntext/plain=nvim.desktop\ntext/x-tex=code.desktop\n' >"$dotfiles_list"
ln -sf "$dotfiles_list" "$mimeapps"
fristad-default-editor vim
handler_types=$(sed -n 's/^MimeType=//p' "$ROOT/applications/fristad-launch-editor.desktop" | tr ';' '\n' | sed '/^$/d')
while read -r type; do
  [[ $(grep -cxF "$type=fristad-launch-editor.desktop" "$mimeapps") == 1 ]] || fail "picking an editor points $type at the editor handler once"
done <<<"$handler_types"
! grep -qxF "text/plain=nvim.desktop" "$mimeapps" || fail "picking an editor replaces the old text/plain default"
! grep -qxF "text/x-tex=code.desktop" "$mimeapps" || fail "picking an editor replaces an app chosen for a text type"
grep -qxF "image/png=omaview.desktop" "$mimeapps" || fail "picking an editor keeps other types' defaults"
grep -qxF "text/plain=nvim.desktop;" "$mimeapps" || fail "picking an editor leaves added associations alone"
[[ -L $mimeapps ]] || fail "picking an editor keeps a symlinked mimeapps.list a symlink"
[[ -f $test_home/.local/share/applications/fristad-launch-editor.desktop ]] || fail "picking an editor installs the editor handler"
pass "picking an editor opens text files in it from every app"

# The migration keeps a type the user pointed elsewhere themselves, and
# replaces Fristad's own past defaults.
rm -f "$mimeapps"
printf '[Default Applications]\ntext/plain=nvim.desktop\ntext/xml=nvim.desktop\ntext/x-tex=code.desktop\n' >"$mimeapps"
fristad-cmd-editor-mimetypes --unless-chosen
grep -qxF "text/plain=fristad-launch-editor.desktop" "$mimeapps" || fail "the migration replaces Neovim, the old default"
grep -qxF "text/x-tex=code.desktop" "$mimeapps" || fail "the migration keeps a type the user chose"
! grep -qxF "text/x-tex=fristad-launch-editor.desktop" "$mimeapps" || fail "the migration doesn't add a second default for a chosen type"
mkdir -p "$test_home/.local/share/applications"
printf '[Default Applications]\ntext/x-java=code.desktop\ntext/x-tcl=nvim.desktop\n' >"$test_home/.local/share/applications/mimeapps.list"
printf '[Default Applications]\n' >"$mimeapps"
fristad-cmd-editor-mimetypes --unless-chosen
! grep -q "^text/x-java=" "$mimeapps" || fail "the migration keeps a choice saved in the older list"
grep -qxF "text/x-tcl=fristad-launch-editor.desktop" "$mimeapps" || fail "the migration replaces Neovim saved in the older list"
rm -f "$test_home/.local/share/applications/mimeapps.list"
pass "the migration keeps the user's own choices"

# Values are ;-separated lists and keys may have spaces around "=", as GLib
# writes and reads them; a choice in ~/.config outranks the older list's.
printf '[Default Applications]\ntext/x-java=code.desktop\n' >"$test_home/.local/share/applications/mimeapps.list"
printf '[Default Applications]\ntext/plain=nvim.desktop;\ntext/xml = code.desktop;\ntext/x-java=fristad-launch-editor.desktop\n' >"$mimeapps"
fristad-cmd-editor-mimetypes --unless-chosen
grep -qxF "text/plain=fristad-launch-editor.desktop" "$mimeapps" || fail "the migration reads a ;-ended old default as Fristad's"
! grep -qxF "text/plain=nvim.desktop;" "$mimeapps" || fail "the migration replaces a ;-ended old default"
grep -qxF "text/xml = code.desktop;" "$mimeapps" || fail "the migration keeps a spaced choice"
! grep -qxF "text/xml=fristad-launch-editor.desktop" "$mimeapps" || fail "the migration adds nothing above a spaced choice"
grep -qxF "text/x-java=fristad-launch-editor.desktop" "$mimeapps" || fail "a choice in ~/.config outranks the older list's"
fristad-default-editor vim
grep -qxF "text/xml=fristad-launch-editor.desktop" "$mimeapps" || fail "picking an editor replaces a spaced line"
[[ $(grep -c "^text/xml *=" "$mimeapps") == 1 ]] || fail "picking an editor leaves one text/xml line"
rm -f "$test_home/.local/share/applications/mimeapps.list"
pass "the migration reads mimeapps.list the way GLib does"

# A CRLF list with a spaced header: one defaults section, and the user's
# choice in it kept.
printf ' [Default Applications] \r\ntext/plain=code.desktop;\r\ntext/xml=nvim.desktop\r\n' >"$mimeapps"
fristad-cmd-editor-mimetypes --unless-chosen
[[ $(grep -c "Default Applications" "$mimeapps") == 1 ]] || fail "a CRLF list keeps one defaults section"
grep -q "^text/plain=code.desktop;" "$mimeapps" || fail "a CRLF list keeps the user's choice"
! grep -qx "text/plain=fristad-launch-editor.desktop" "$mimeapps" || fail "a CRLF list gets no handler line over a choice"
grep -qx "text/xml=fristad-launch-editor.desktop" "$mimeapps" || fail "a CRLF list's old default moves to the handler"
! grep -q "^text/xml=nvim.desktop" "$mimeapps" || fail "a CRLF list's old default line is replaced"
pass "the migration reads CRLF lists and spaced headers"

# A type set twice is whatever its last line says, as GLib reads it.
printf '[Default Applications]\ntext/plain=code.desktop\ntext/plain=nvim.desktop\ntext/css=nvim.desktop\ntext/css=code.desktop\n' >"$mimeapps"
fristad-cmd-editor-mimetypes --unless-chosen
grep -qxF "text/plain=fristad-launch-editor.desktop" "$mimeapps" || fail "a type whose last line is the old default moves to the handler"
! grep -q "^text/plain=code.desktop" "$mimeapps" || fail "an earlier line of a type doesn't count as a choice"
grep -qxF "text/css=code.desktop" "$mimeapps" || fail "a type whose last line is a choice keeps it"
! grep -qxF "text/css=fristad-launch-editor.desktop" "$mimeapps" || fail "a chosen type gets no handler line"
pass "the migration reads a repeated type by its last line"

# A type and its alias are one type: a choice under either name holds both.
printf '[Default Applications]\napplication/xml=code.desktop\napplication/yaml=nvim.desktop\n' >"$mimeapps"
fristad-cmd-editor-mimetypes --unless-chosen
grep -qxF "application/xml=code.desktop" "$mimeapps" || fail "a choice for a type is kept"
! grep -qxF "text/xml=fristad-launch-editor.desktop" "$mimeapps" || fail "its alias gets no handler line over the choice"
grep -qxF "application/x-yaml=fristad-launch-editor.desktop" "$mimeapps" || fail "an old default under an alias moves to the handler"
! grep -q "^application/yaml=nvim.desktop" "$mimeapps" || fail "the old default's alias line is replaced"
pass "the migration treats a type and its aliases as one"

# Among a type's names, the one listed first decides, as GLib reads it.
printf '[Default Applications]\napplication/xml=code.desktop\ntext/xml=omawrite.desktop\n' >"$mimeapps"
fristad-cmd-editor-mimetypes --unless-chosen
grep -qxF "application/xml=code.desktop" "$mimeapps" || fail "the first-listed name's choice is kept"
! grep -qxF "text/xml=fristad-launch-editor.desktop" "$mimeapps" || fail "no handler line over the first-listed choice"
pass "the migration reads a type's names in the order GLib does"

# The desktop's own list is read first: picking an editor clears its text
# types and keeps the rest, while the migration leaves it alone.
desktop_list="$test_home/.config/hyprland-mimeapps.list"
printf '[Default Applications]\nx-scheme-handler/https=fristad-browser.desktop\ntext/plain=code.desktop\n' >"$desktop_list"
fristad-cmd-editor-mimetypes --unless-chosen
grep -qxF "text/plain=code.desktop" "$desktop_list" || fail "the migration leaves the desktop's own list alone"
fristad-default-editor vim
! grep -q "^text/plain" "$desktop_list" || fail "picking an editor clears a text type from the desktop's own list"
grep -qxF "x-scheme-handler/https=fristad-browser.desktop" "$desktop_list" || fail "picking an editor keeps the desktop list's other lines"
rm -f "$desktop_list"
ln -s "$mimeapps" "$desktop_list"
fristad-default-editor vim
grep -qxF "text/plain=fristad-launch-editor.desktop" "$mimeapps" || fail "a desktop list linked to mimeapps.list keeps the handler"
rm -f "$desktop_list"
printf '[Default Applications]\ntext/x-sh=code.desktop\n' >"$desktop_list"
fristad-default-editor vim
! grep -q "^text/x-sh" "$desktop_list" || fail "picking an editor clears an alias from the desktop's own list"
rm -f "$desktop_list"
pass "picking an editor wins over the desktop's own list"

# New installs ship the same types pointed at the handler.
shipped=$(sed -n 's/=fristad-launch-editor\.desktop$//p' "$ROOT/default/applications/mimeapps.list" | sort)
[[ $shipped == $(sort <<<"$handler_types") ]] || fail "the shipped mimeapps.list points the handler's types at it"
pass "new installs open text files in the default editor"

previous_editor=$(fristad-default-editor)
rm -f "$installed_dir/vim"
if FRISTAD_TEST_INSTALL_FAIL=true fristad-default-editor --install vim >"$test_tmp/install-failure" 2>&1; then
  fail "failed default installation returns an error"
fi
[[ $(fristad-default-editor) == "$previous_editor" ]] || fail "failed installation preserves the default"
pass "failed installation preserves the current default"

# Fast-path default terminal query answers directly from xdg-terminals.list
# without invoking xdg-terminal-exec, and falls back when a desktop-specific
# list is present.
cat >"$mock_bin/xdg-terminal-exec" <<SH
#!/bin/bash
printf 'called\n' >>"$test_tmp/xdg-term-calls"
printf 'Alacritty.desktop\n'
SH
printf '#!/bin/bash\nexit 0\n' >"$mock_bin/kitty"
chmod +x "$mock_bin/xdg-terminal-exec" "$mock_bin/kitty"
printf '# comment\nkitty.desktop\n' >"$test_home/.config/xdg-terminals.list"
: >"$test_tmp/xdg-term-calls"
[[ $(XDG_CURRENT_DESKTOP=Hyprland fristad-default-terminal) == "kitty" ]] ||
  fail "default terminal fast path reads kitty from xdg-terminals.list"
[[ ! -s $test_tmp/xdg-term-calls ]] ||
  fail "default terminal fast path avoids spawning xdg-terminal-exec"
printf 'custom.desktop\n' >"$test_home/.config/hyprland-xdg-terminals.list"
[[ $(XDG_CURRENT_DESKTOP=Hyprland fristad-default-terminal) == "alacritty" ]] ||
  fail "default terminal falls back to xdg-terminal-exec for desktop-specific lists"
[[ -s $test_tmp/xdg-term-calls ]] ||
  fail "default terminal invokes xdg-terminal-exec when a desktop-specific list exists"
rm -f "$test_home/.config/hyprland-xdg-terminals.list"
pass "default terminal fast path answers standard configs and falls back cleanly"


# FlatPark is added alongside Flathub, and ArtCraft is installed from FlatPark
# while Chrome, Gradia and Discord stay on Flathub (#39).
flatpak_log="$test_tmp/flatpak-log"
flatpak_installed="$test_tmp/flatpak-installed"
flatpak_list="$test_tmp/flatpak-list"
export FRISTAD_TEST_FLATPAK_LOG="$flatpak_log"
export FRISTAD_TEST_FLATPAK_INSTALLED="$flatpak_installed"
export FRISTAD_TEST_FLATPAK_LIST="$flatpak_list"
rm -f "$FRISTAD_TEST_REMOTES_DIR"/* "$flatpak_installed"

: >"$flatpak_log"
fristad-flatpak-ensure-flatpark
grep -qxF "remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo" "$flatpak_log" ||
  fail "FlatPark setup ensures Flathub for runtimes and Flathub apps" "$(<"$flatpak_log")"
grep -qxF "remote-add --user --if-not-exists flatpark https://dl.flatpark.org/flatpark.flatpakrepo" "$flatpak_log" ||
  fail "FlatPark setup registers the flatpark remote" "$(<"$flatpak_log")"
: >"$flatpak_log"
fristad-flatpak-ensure-flatpark
! grep -q '^remote-add' "$flatpak_log" || fail "ensuring FlatPark twice adds no remotes again: $(<"$flatpak_log")"
pass "FlatPark remote is configured alongside Flathub, idempotently"

: >"$flatpak_log"
fristad-install-artcraft
grep -qxF "install --user -y --noninteractive flatpark ai.storyteller.artcraft-launcher" "$flatpak_log" ||
  fail "ArtCraft Launcher is installed from FlatPark" "$(<"$flatpak_log")"
: >"$flatpak_log"
fristad-install-artcraft
! grep -q '^install' "$flatpak_log" || fail "an installed ArtCraft Launcher is not reinstalled: $(<"$flatpak_log")"
: >"$flatpak_log"
fristad-install-artcraft --all
(( $(grep -c '^install --user -y --noninteractive flatpark ai\.storyteller\.' "$flatpak_log") == 18 )) ||
  fail "installing the full ArtCraft suite uses FlatPark for all 18 apps" "$(<"$flatpak_log")"
! grep -q 'flathub ai\.storyteller' "$flatpak_log" || fail "ArtCraft apps never come from Flathub"
pass "ArtCraft Launcher and suite install from FlatPark"

: >"$flatpak_log"
: >"$flatpak_installed"
: >"$notification_log"
rm -f "$installed_dir/flatpak"
bash "$ROOT/install/user/first-run/flatpak-preinstalls.sh"
for app in com.google.Chrome be.alexandervanhee.gradia com.discordapp.Discord; do
  grep -qxF "install --user -y --noninteractive flathub $app" "$flatpak_log" ||
    fail "first boot installs $app from Flathub" "$(<"$flatpak_log")"
done
grep -qxF "install --user -y --noninteractive flatpark ai.storyteller.artcraft-launcher" "$flatpak_log" ||
  fail "first boot installs ArtCraft Launcher from FlatPark" "$(<"$flatpak_log")"
grep -qi 'alpha' "$notification_log" ||
  fail "first boot notes ArtCraft's alpha maturity"
pass "first boot installs Flathub apps and the FlatPark ArtCraft Launcher"

printf 'com.google.Chrome\tflathub\nbe.alexandervanhee.gradia\tflathub\ncom.discordapp.Discord\tflathub\nai.storyteller.artcraft-launcher\tflatpark\nai.storyteller.photocraft\tflatpark\n' >"$flatpak_list"
: >"$flatpak_log"
fristad-update-flatpaks
grep -qF 'com.google.Chrome' "$flatpak_log" || fail "Flatpak update covers Chrome"
grep -qF 'be.alexandervanhee.gradia' "$flatpak_log" || fail "Flatpak update covers Gradia"
grep -qF 'com.discordapp.Discord' "$flatpak_log" || fail "Flatpak update covers Discord"
grep -qF 'ai.storyteller.artcraft-launcher' "$flatpak_log" || fail "Flatpak update covers ArtCraft Launcher"
grep -qF 'ai.storyteller.photocraft' "$flatpak_log" || fail "Flatpak update covers installed FlatPark apps"
pass "Flatpak updates cover Flathub apps and installed FlatPark apps"

mimeapps="$ROOT/default/applications/mimeapps.list"
for line in \
  'inode/directory=org.gnome.Nautilus.desktop' \
  'image/png=be.alexandervanhee.gradia.desktop' \
  'image/jpeg=org.gnome.Loupe.desktop' \
  'application/zip=org.gnome.FileRoller.desktop' \
  'text/x-log=org.gnome.TextEditor.desktop' \
  'image/vnd.adobe.photoshop=ai.storyteller.photocraft.desktop' \
  'image/x-adobe-dng=ai.storyteller.lightcraft.desktop' \
  'image/vnd.dxf=ai.storyteller.cadcraft.desktop'; do
  grep -qxF "$line" "$mimeapps" || fail "shipped mimeapps.list sets $line"
done
grep -qx 'gnome-calculator' "$ROOT/install/fristad-base.packages" ||
  fail "gnome-calculator is in the base packages (its keybinding depends on it)"
for package in wf-recorder cliphist ghostty loupe file-roller gnome-text-editor mpv; do
  grep -qx "$package" "$ROOT/install/fristad-base.packages" ||
    fail "$package is in the base packages"
done
grep -qF 'command = /bin/bash -l' "$ROOT/default/themed/ghostty.conf.tpl" ||
  fail "Ghostty's theme template names bash explicitly"
grep -qF '@define-color fristad_accent' "$ROOT/install/user/first-run/gnome-theme.sh" ||
  fail "first-run generates a GTK color sheet from the active theme"
pass "shipped defaults cover Nautilus, Gradia, ArtCraft formats and the boring-default gaps"

# First-run sets Ghostty as the default terminal and generates a themed GTK
# color sheet for Nautilus and the other GTK apps without clobbering a user's
# terminal choice.
theme_home="$test_tmp/theme-home"
theme_bin="$test_tmp/theme-bin"
mkdir -p "$theme_home/.config" "$theme_home/.local/state/fristad/current/theme" "$theme_bin"
printf '#!/bin/bash\nexit 0\n' >"$theme_bin/gsettings"
chmod +x "$theme_bin/gsettings"
cat >"$theme_home/.local/state/fristad/current/theme/colors.toml" <<'TOML'
accent = "#7aa2f7"
background = "#1a1b26"
foreground = "#a9b1d6"
muted = "#414868"
selection_background = "#292e42"
selection_foreground = "#c0caf5"
TOML
HOME="$theme_home" XDG_CONFIG_HOME="$theme_home/.config" FRISTAD_PATH="$ROOT" \
  PATH="$theme_bin:$ROOT/bin:$PATH" bash "$ROOT/install/user/first-run/gnome-theme.sh"
grep -qF '@define-color fristad_accent #7aa2f7;' "$theme_home/.local/state/fristad/current/theme/gtk.css" ||
  fail "first-run generates GTK colors from the active theme"
grep -qF 'com.mitchellh.ghostty.desktop' "$theme_home/.config/xdg-terminals.list" ||
  fail "first-run makes Ghostty the default terminal"
import_line="@import url(\"file://$theme_home/.local/state/fristad/current/theme/gtk.css\");"
grep -qxF "$import_line" "$theme_home/.config/gtk-4.0/gtk.css" &&
  grep -qxF "$import_line" "$theme_home/.config/gtk-3.0/gtk.css" ||
  fail "first-run imports the GTK color sheet in GTK 3 and 4"
pass "first-run configures Ghostty+bash and the themed GTK color sheet"
