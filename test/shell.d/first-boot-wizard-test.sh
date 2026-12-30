#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

# Fixture-based: HOME, PATH and every side-effecting command stay inside a
# scratch directory, so the live session and host packages are never touched.

TEST_TMP=$(mktemp -d)
trap 'rm -rf "$TEST_TMP"' EXIT

write_stub() {
  local name="$1"
  cat >"$FIXTURE/bin/$name"
  chmod +x "$FIXTURE/bin/$name"
}

setup_fixture() {
  local name="$1"
  FIXTURE="$TEST_TMP/$name"
  mkdir -p "$FIXTURE/home" "$FIXTURE/bin" "$FIXTURE/answers"
  export HOME="$FIXTURE/home"
  export FRISTAD_PATH="$ROOT"
  export PATH="$FIXTURE/bin:$ROOT/bin:$PATH"
  export GUM_COUNTER="$FIXTURE/gum.counter"
  export GUM_ANSWERS="$FIXTURE/answers"
  export GUM_LOG="$FIXTURE/gum.log"
  export FLATPAK_INSTALLED="$FIXTURE/flatpak.installed"
  export FLATPAK_LOG="$FIXTURE/flatpak.log"
  export CALLS="$FIXTURE/calls.log"
  export SETSID_LOG="$FIXTURE/setsid.log"
  export NOTIFY_LOG="$FIXTURE/notify.log"
  export LAUNCH_LOG="$FIXTURE/launch.log"
  export CHANNEL_CURRENT=stable
  export MISSING_EDITOR=""
  export ONLINE=1
  export FLATPAK_FAIL=0
  printf '1\n' >"$GUM_COUNTER"
  : >"$GUM_LOG" ; : >"$FLATPAK_INSTALLED" ; : >"$FLATPAK_LOG"
  : >"$CALLS" ; : >"$SETSID_LOG" ; : >"$NOTIFY_LOG" ; : >"$LAUNCH_LOG"

  write_stub gum <<'STUB'
#!/bin/bash
n=$(<"$GUM_COUNTER")
printf '%s\n' "$((n + 1))" >"$GUM_COUNTER"
printf '%s\n' "$*" >>"$GUM_LOG"
file="$GUM_ANSWERS/$n"
[[ -f $file ]] || exit 130
mapfile -t lines <"$file"
status=${lines[0]:-130}
if (( ${#lines[@]} > 1 )); then
  printf '%s\n' "${lines[@]:1}"
fi
exit "$status"
STUB

  write_stub flatpak <<'STUB'
#!/bin/bash
case "$1" in
  info)
    grep -qxF "$2" "$FLATPAK_INSTALLED"
    ;;
  install)
    printf '%s\n' "$*" >>"$FLATPAK_LOG"
    app=${@: -1}
    if (( FLATPAK_FAIL )); then
      exit 1
    fi
    grep -qxF "$app" "$FLATPAK_INSTALLED" || printf '%s\n' "$app" >>"$FLATPAK_INSTALLED"
    ;;
  *)
    exit 1
    ;;
esac
STUB

  write_stub nm-online <<'STUB'
#!/bin/bash
(( ONLINE ))
STUB

  write_stub setsid <<'STUB'
#!/bin/bash
printf '%s\n' "$*" >>"$SETSID_LOG"
STUB

  write_stub fristad-notification-send <<'STUB'
#!/bin/bash
printf '%s\n' "$*" >>"$NOTIFY_LOG"
STUB

  write_stub fristad-launch-floating-terminal-with-presentation <<'STUB'
#!/bin/bash
printf '%s\n' "$*" >>"$LAUNCH_LOG"
STUB

  write_stub fristad-cmd-missing <<'STUB'
#!/bin/bash
[[ -n $MISSING_EDITOR && $1 == "$MISSING_EDITOR" ]]
STUB

  write_stub fristad-channel-current <<'STUB'
#!/bin/bash
printf '%s\n' "$CHANNEL_CURRENT"
STUB

  local internal
  for internal in fristad-theme-set fristad-flatpak-ensure-flathub \
    fristad-mise-default-tools fristad-setup-gaming fristad-channel-set \
    fristad-default-browser; do
    write_stub "$internal" <<'STUB'
#!/bin/bash
printf '%s%s%s\n' "${0##*/}" "${*:+ }" "$*" >>"$CALLS"
if [[ ${0##*/} == "fristad-channel-set" ]] && (( ONLINE == 0 )); then
  exit 1
fi
STUB
  done
}

write_answer() {
  local n="$1" status="$2"
  shift 2
  {
    printf '%s\n' "$status"
    if (( $# )); then
      printf '%s\n' "$@"
    fi
  } >"$FIXTURE/answers/$n"
}

state_has() {
  local state_file="$HOME/.local/state/fristad/first-boot.toml"
  grep -qxF "$1" "$state_file" || fail "state contains: $1" "$(cat "$state_file" 2>/dev/null || true)"
}

FLATPAK_LABELS=(
  "com.google.Chrome — Google Chrome (default browser)"
  "be.alexandervanhee.gradia — Gradia (screenshots)"
  "com.discordapp.Discord — Discord (chat)"
)

# 1. Online first run applies every bundled choice and installs the Flatpaks.
setup_fixture online
write_answer 1 0
write_answer 2 0 "Nord"
write_answer 3 0 "${FLATPAK_LABELS[@]}"
write_answer 4 0
write_answer 5 1
write_answer 6 0 stable
write_answer 7 0
write_answer 8 0 nvim

"$ROOT/bin/fristad-first-boot-wizard" >"$FIXTURE/output" 2>&1 ||
  fail "wizard completes online" "$(cat "$FIXTURE/output")"
[[ $(<"$GUM_COUNTER") == "9" ]] || fail "wizard asks all eight prompts" "counter=$(<"$GUM_COUNTER") output=$(cat "$FIXTURE/output") calls=$(cat "$CALLS") gum=$(cat "$GUM_LOG")"
grep -qxF 'fristad-theme-set Nord' "$CALLS" || fail "wizard applies the chosen theme" "$(cat "$CALLS")"
grep -qxF 'fristad-mise-default-tools enable' "$CALLS" || fail "wizard enables dev tools" "$(cat "$CALLS")"
grep -qxF 'fristad-default-browser chrome' "$CALLS" || fail "wizard confirms Chrome as default browser" "$(cat "$CALLS")"
if grep -q 'fristad-setup-gaming\|fristad-channel-set' "$CALLS"; then
  fail "wizard does not run declined gaming or unchanged channel"
fi
for app in com.google.Chrome be.alexandervanhee.gradia com.discordapp.Discord; do
  grep -q " $app" "$FLATPAK_LOG" || fail "wizard installs $app" "$(cat "$FLATPAK_LOG")"
done
[[ $(<"$FIXTURE/home/.local/state/fristad/defaults/editor") == "nvim" ]] ||
  fail "wizard wires the editor choice to fristad-default-editor"
grep -qxF 'text/plain=fristad-launch-editor.desktop' "$FIXTURE/home/.config/mimeapps.list" ||
  fail "wizard wires mimeapps to the chosen editor"
state_has 'status = "completed"'
state_has 'theme = "Nord"'
state_has 'flatpaks = ["com.google.Chrome", "be.alexandervanhee.gradia", "com.discordapp.Discord"]'
state_has 'flatpaks_pending = []'
state_has 'dev_tools = true'
state_has 'gaming = false'
state_has 'channel = "stable"'
state_has 'browser = "chrome"'
state_has 'editor = "nvim"'
[[ -f $FIXTURE/home/.local/state/fristad/done/first-boot-wizard ]] ||
  fail "wizard marks itself done"
pass "online first run applies bundled choices, Flatpaks and records state"

"$ROOT/bin/fristad-first-boot-wizard" >"$FIXTURE/output" 2>&1 ||
  fail "completed wizard is a no-op on the next login" "$(cat "$FIXTURE/output")"
[[ $(<"$GUM_COUNTER") == "9" ]] || fail "completed wizard does not prompt again"
pass "completed wizard runs only once"

# 2. Offline run applies bundled choices, queues Flatpaks, and drains on network.
setup_fixture offline
ONLINE=0
MISSING_EDITOR=helix
write_answer 1 0
write_answer 2 0 "Nord"
write_answer 3 0 "${FLATPAK_LABELS[@]}"
write_answer 4 0
write_answer 5 0
write_answer 6 0 testing
write_answer 7 0
write_answer 8 0 helix

"$ROOT/bin/fristad-first-boot-wizard" >"$FIXTURE/output" 2>&1 ||
  fail "wizard completes offline" "$(cat "$FIXTURE/output")"
grep -qxF 'fristad-theme-set Nord' "$CALLS" || fail "bundled theme works offline" "$(cat "$CALLS")"
grep -qxF 'fristad-mise-default-tools enable' "$CALLS" || fail "dev tools work offline" "$(cat "$CALLS")"
grep -qxF 'fristad-setup-gaming' "$CALLS" || fail "gaming delegates to fristad-setup-gaming" "$(cat "$CALLS")"
grep -qxF 'fristad-channel-set testing' "$CALLS" || fail "channel switch delegates to fristad-channel-set" "$(cat "$CALLS")"
[[ ! -s $FLATPAK_LOG ]] || fail "offline wizard does not attempt Flatpak installs" "$(cat "$FLATPAK_LOG")"
grep -qF -- '--drain-flatpaks' "$SETSID_LOG" || fail "offline wizard arms the network drainer" "$(cat "$SETSID_LOG")"
state_has 'flatpaks_pending = ["com.google.Chrome", "be.alexandervanhee.gradia", "com.discordapp.Discord"]'
state_has 'channel = "stable"'
state_has 'channel_pending = "testing"'
state_has 'editor = "nvim"'
[[ $(<"$FIXTURE/home/.local/state/fristad/defaults/editor") == "nvim" ]] ||
  fail "unavailable editor falls back to Neovim"
pass "offline wizard applies bundled choices and queues Flatpaks"

: >"$CALLS"
: >"$FLATPAK_LOG"
ONLINE=1
FLATPAK_FAIL=0
"$ROOT/bin/fristad-first-boot-wizard" --drain-flatpaks >"$FIXTURE/output" 2>&1 ||
  fail "pending queue drains once online" "$(cat "$FIXTURE/output")"
[[ ! -e $FIXTURE/home/.local/state/fristad/first-boot/flatpak.pending ]] ||
  fail "drained queue is cleared"
state_has 'flatpaks_pending = []'
grep -qxF 'fristad-default-browser chrome' "$CALLS" ||
  fail "drain sets Chrome as default once installed" "$(cat "$CALLS")"
for app in com.google.Chrome be.alexandervanhee.gradia com.discordapp.Discord; do
  grep -q " $app" "$FLATPAK_LOG" || fail "drain installs $app" "$(cat "$FLATPAK_LOG")"
done
pass "queued Flatpaks install when network appears"

# 3. Skipping, status and re-running.
setup_fixture skip
"$ROOT/bin/fristad-first-boot-wizard" --skip >"$FIXTURE/output" 2>&1 ||
  fail "wizard can be skipped" "$(cat "$FIXTURE/output")"
state_has 'status = "skipped"'
[[ -f $FIXTURE/home/.local/state/fristad/done/first-boot-wizard ]] ||
  fail "skip marks the wizard done"
[[ $("$ROOT/bin/fristad-first-boot-wizard" --status) == *"skipped"* ]] ||
  fail "status reports skipped"
[[ ! -s $CALLS ]] || fail "skip applies no choices" "$(cat "$CALLS")"
pass "wizard is skippable and reports its status"

write_answer 1 0
write_answer 2 130
status=0
"$ROOT/bin/fristad-first-boot-wizard" --rerun >"$FIXTURE/output" 2>&1 || status=$?
(( status == 130 )) || fail "cancelling the wizard exits 130" "$(cat "$FIXTURE/output")"
[[ -f $FIXTURE/home/.local/state/fristad/done/first-boot-wizard ]] ||
  fail "cancelling a re-run keeps the earlier done marker"
pass "cancelling a re-run leaves the previous state intact"

# 4. First-login hook launches the wizard once and welcome.sh invokes the hook.
setup_fixture hook
bash "$ROOT/install/user/first-run/first-boot-wizard.sh" >"$FIXTURE/output" 2>&1 ||
  fail "first-login hook launches the wizard" "$(cat "$FIXTURE/output")"
grep -qxF 'fristad-first-boot-wizard' "$LAUNCH_LOG" ||
  fail "first-login hook opens a terminal on the wizard" "$(cat "$LAUNCH_LOG")"
: >"$LAUNCH_LOG"
fristad-done mark first-boot-wizard
bash "$ROOT/install/user/first-run/first-boot-wizard.sh" >"$FIXTURE/output" 2>&1 ||
  fail "first-login hook is idempotent" "$(cat "$FIXTURE/output")"
[[ ! -s $LAUNCH_LOG ]] || fail "first-login hook does not relaunch after completion"

rm -f "$FIXTURE/home/.local/state/fristad/done/first-boot-wizard"
bash "$ROOT/install/user/first-run/welcome.sh" >"$FIXTURE/output" 2>&1 ||
  fail "welcome invokes the wizard hook" "$(cat "$FIXTURE/output")"
grep -qxF 'fristad-first-boot-wizard' "$LAUNCH_LOG" ||
  fail "welcome launches the wizard on first login" "$(cat "$LAUNCH_LOG")"
grep -qF 'fristad-menu-keybindings' "$NOTIFY_LOG" ||
  fail "welcome keeps the keybindings invitation" "$(cat "$NOTIFY_LOG")"
pass "first-login hook launches the wizard once"

# 5. Choices collected by the setup TUI are applied without prompting.
setup_fixture preset
mkdir -p "$HOME/.local/state/fristad/setup"
cat >"$HOME/.local/state/fristad/setup/choices.toml" <<'CHOICES'
version = 1
theme = "Nord"
flatpaks = "com.google.Chrome com.discordapp.Discord not.Allowed"
dev_tools = false
gaming = true
channel = "testing"
browser = "chrome"
editor = "helix"
CHOICES
"$ROOT/bin/fristad-first-boot-wizard" >"$FIXTURE/output" 2>&1 ||
  fail "wizard applies setup choices" "$(cat "$FIXTURE/output")"
[[ $(<"$GUM_COUNTER") == "1" ]] || fail "preset run never prompts" "$(cat "$GUM_LOG")"
grep -qxF 'fristad-theme-set Nord' "$CALLS" || fail "preset applies the theme" "$(cat "$CALLS")"
grep -qxF 'fristad-mise-default-tools disable' "$CALLS" || fail "preset honors dev tools off" "$(cat "$CALLS")"
grep -qxF 'fristad-setup-gaming' "$CALLS" || fail "preset runs gaming setup" "$(cat "$CALLS")"
grep -qxF 'fristad-channel-set testing' "$CALLS" || fail "preset switches channel" "$(cat "$CALLS")"
state_has 'flatpaks = ["com.google.Chrome", "com.discordapp.Discord"]'
state_has 'editor = "helix"'
[[ ! -e $HOME/.local/state/fristad/setup/choices.toml ]] || fail "preset is consumed"
pass "setup TUI choices apply without prompting"
