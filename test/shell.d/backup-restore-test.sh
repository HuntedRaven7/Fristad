#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

fake_bin="$test_tmp/bin"
backup_home="$test_tmp/backup-home"
restore_home="$test_tmp/restore-home"
state="$test_tmp/state"
mkdir -p "$fake_bin" "$backup_home/.config/fristad" "$restore_home" "$state"

# Fixture package state: Arch repo, [gems], AUR/paru and Flatpak app IDs.
cat >"$state/pacman-installed" <<'EOF'
bash
fristad-foo
jq
yay-bin
EOF
cat >"$state/pacman-foreign" <<'EOF'
yay-bin
EOF
cat >"$state/pacman-sync" <<'EOF'
core/bash 5.2-1
core/jq 1.7-1
gems/fristad-foo 1.0-1
EOF
cat >"$state/flatpak-installed" <<'EOF'
com.google.Chrome
com.discordapp.Discord
EOF
printf 'Tokyo Night\n' >"$state/theme"

cat >"$fake_bin/pacman" <<'STUB'
#!/bin/bash
case "$1" in
  -Qq) cat "${PACMAN_INSTALLED:?}" ;;
  -Qqm) cat "${PACMAN_FOREIGN:?}" ;;
  -Sl) cat "${PACMAN_SYNC:?}" ;;
  -Q)
    grep -Fxq -- "${@: -1}" "$PACMAN_INSTALLED"
    ;;
  -S)
    printf 'pacman %s\n' "$*" >>"$CALL_LOG"
    shift
    while [[ $1 == -* || $1 == "--" ]]; do shift; done
    printf '%s\n' "$@" >>"$PACMAN_INSTALLED"
    ;;
  *) exit 1 ;;
esac
STUB

cat >"$fake_bin/paru" <<'STUB'
#!/bin/bash
printf 'paru %s\n' "$*" >>"$CALL_LOG"
shift
while [[ $1 == -* || $1 == "--" ]]; do shift; done
printf '%s\n' "$@" >>"$PACMAN_INSTALLED"
STUB

cat >"$fake_bin/flatpak" <<'STUB'
#!/bin/bash
case "$1" in
  list) cat "${FLATPAK_INSTALLED:?}" ;;
  install)
    printf 'flatpak %s\n' "$*" >>"$CALL_LOG"
    for app in "$@"; do
      [[ $app == *.* ]] && printf '%s\n' "$app" >>"$FLATPAK_INSTALLED"
    done
    ;;
  *) exit 1 ;;
esac
STUB

cat >"$fake_bin/fristad-theme-current" <<'STUB'
#!/bin/bash
cat "${THEME_FILE:?}"
STUB

cat >"$fake_bin/fristad-theme-set" <<'STUB'
#!/bin/bash
printf 'fristad-theme-set %s\n' "$*" >>"$CALL_LOG"
printf '%s\n' "$1" >"$THEME_FILE"
STUB

cat >"$fake_bin/fristad-flatpak-ensure-flathub" <<'STUB'
#!/bin/bash
printf 'fristad-flatpak-ensure-flathub\n' >>"$CALL_LOG"
STUB

cat >"$fake_bin/fristad-version" <<'STUB'
#!/bin/bash
printf '1.2.3\n'
STUB

cat >"$fake_bin/sudo" <<'STUB'
#!/bin/bash
exec "$@"
STUB

chmod +x "$fake_bin"/*

export PATH="$fake_bin:$ROOT/bin:$PATH"
export FRISTAD_PATH="$ROOT"
export PACMAN_INSTALLED="$state/pacman-installed"
export PACMAN_FOREIGN="$state/pacman-foreign"
export PACMAN_SYNC="$state/pacman-sync"
export FLATPAK_INSTALLED="$state/flatpak-installed"
export THEME_FILE="$state/theme"

# User config with ordinary files and things a backup must leave out.
mkdir -p "$backup_home/.config/fristad/themed" "$backup_home/.config/hypr"
printf '{"theme":"tokyo-night"}\n' >"$backup_home/.config/fristad/shell.json"
printf 'accent={{ accent }}\n' >"$backup_home/.config/fristad/themed/test.tpl"
printf 'input {}\n' >"$backup_home/.config/hypr/hyprland.conf"
printf 'API_KEY=do-not-back-me-up\n' >"$backup_home/.config/fristad/.env"
printf 'PRIVATE KEY\n' >"$backup_home/.config/fristad/server.key"
printf 'ghp_secret_token\n' >"$backup_home/.config/fristad/credentials.txt"
mkdir -p "$backup_home/.config/fristad/cache" "$backup_home/.config/fristad/logs"
printf 'cached data\n' >"$backup_home/.config/fristad/cache/blob"
printf 'log line\n' >"$backup_home/.config/fristad/logs/latest.log"
printf '' >"$backup_home/.config/fristad/session.lock"
printf '' >"$backup_home/.config/fristad/SingletonSocket"

archive="$test_tmp/backup.tar.gz"
HOME="$backup_home" CALL_LOG="$test_tmp/backup-calls" \
  fristad-backup --output "$archive" --force >"$test_tmp/backup.out" 2>"$test_tmp/backup.err" ||
  fail "fristad-backup creates an archive" "$(cat "$test_tmp/backup.err")"
pass "fristad-backup creates an archive"

tar -xOzf "$archive" manifest.json >"$test_tmp/manifest.json"
jq -e '
  .format_version == 1 and
  .theme == "Tokyo Night" and
  .fristad_version == "1.2.3" and
  (.packages.pacman == ["bash", "jq"]) and
  (.packages.gems == ["fristad-foo"]) and
  (.packages.paru == ["yay-bin"]) and
  (.packages.flatpak == ["com.discordapp.Discord", "com.google.Chrome"]) and
  (.flatpak_ids == ["com.discordapp.Discord", "com.google.Chrome"]) and
  (.excluded | length > 0)
' "$test_tmp/manifest.json" >/dev/null ||
  fail "manifest records format version, theme, Fristad version and packages by source" "$(cat "$test_tmp/manifest.json")"
pass "manifest records format version, theme, Fristad version and packages by source"

tar -tzf "$archive" | grep -Fx 'config/fristad/shell.json' >/dev/null ||
  fail "archive contains Fristad config"
tar -tzf "$archive" | grep -Fx 'config/hypr/hyprland.conf' >/dev/null ||
  fail "archive contains relevant app configs"
for secret in '.env' 'server.key' 'credentials.txt' 'cache/blob' 'logs/latest.log' 'session.lock' 'SingletonSocket'; do
  if grep -Fq -- "config/fristad/$secret" < <(tar -tzf "$archive"); then
    fail "backup excludes secret or cache file $secret"
  fi
done
pass "backup excludes secrets, caches, logs and locks by default"

status=0
HOME="$backup_home" fristad-backup --output "$archive" >/dev/null 2>&1 || status=$?
(( status != 0 )) || fail "backup refuses to overwrite an existing archive without --force"
pass "backup refuses to overwrite an existing archive without --force"

secrets_archive="$test_tmp/with-secrets.tar.gz"
HOME="$backup_home" CALL_LOG="$test_tmp/backup-calls" fristad-backup \
  --output "$secrets_archive" --include-secrets --force >/dev/null
grep -Fxq 'config/fristad/server.key' < <(tar -tzf "$secrets_archive") ||
  fail "--include-secrets opts in to secret-looking filenames"
pass "--include-secrets opts in to secret-looking filenames"

# A fresh machine: empty package DBs, no Flatpaks, no theme.
: >"$state/pacman-installed"
: >"$state/pacman-foreign"
: >"$state/flatpak-installed"
printf 'Unknown\n' >"$state/theme"
: >"$test_tmp/restore-calls"

HOME="$restore_home" CALL_LOG="$test_tmp/restore-calls" \
  fristad-restore "$archive" --dry-run >"$test_tmp/dry-run.out" 2>&1 ||
  fail "restore --dry-run succeeds"
[[ ! -s $test_tmp/restore-calls ]] || fail "restore --dry-run makes no changes" "$(cat "$test_tmp/restore-calls")"
grep -q 'Dry run' "$test_tmp/dry-run.out" || fail "restore --dry-run says no changes were made"
[[ ! -e $restore_home/.config/fristad/shell.json ]] || fail "restore --dry-run leaves config untouched"
pass "restore --dry-run plans without changing anything"

HOME="$restore_home" CALL_LOG="$test_tmp/restore-calls" \
  fristad-restore "$archive" >"$test_tmp/restore.out" 2>"$test_tmp/restore.err" ||
  fail "restore installs packages, config and theme" "$(cat "$test_tmp/restore.err")"
grep -Fxq 'pacman -S --noconfirm --needed -- bash jq fristad-foo' "$test_tmp/restore-calls" ||
  fail "restore installs Arch and Gems packages" "$(cat "$test_tmp/restore-calls")"
grep -Fxq 'paru -S --noconfirm --needed -- yay-bin' "$test_tmp/restore-calls" ||
  fail "restore installs paru packages"
grep -Fxq 'fristad-flatpak-ensure-flathub' "$test_tmp/restore-calls" ||
  fail "restore ensures Flathub before Flatpak installs"
grep -Fxq 'flatpak install --user -y --noninteractive flathub com.discordapp.Discord com.google.Chrome' "$test_tmp/restore-calls" ||
  fail "restore installs Flatpak app IDs"
grep -Fxq 'fristad-theme-set Tokyo Night' "$test_tmp/restore-calls" ||
  fail "restore applies the backed-up theme"
cmp -s "$backup_home/.config/fristad/shell.json" "$restore_home/.config/fristad/shell.json" ||
  fail "restore lays down Fristad config"
cmp -s "$backup_home/.config/hypr/hyprland.conf" "$restore_home/.config/hypr/hyprland.conf" ||
  fail "restore lays down app config"
[[ ! -e $restore_home/.config/fristad/.env ]] || fail "restore does not bring back excluded secrets"
pass "restore installs packages by source, config and theme"

: >"$test_tmp/restore-calls"
HOME="$restore_home" CALL_LOG="$test_tmp/restore-calls" fristad-restore "$archive" >"$test_tmp/restore-again.out" 2>&1 ||
  fail "a second restore succeeds"
[[ ! -s $test_tmp/restore-calls ]] || fail "a second restore is idempotent" "$(cat "$test_tmp/restore-calls")"
pass "restore is idempotent on a restored system"

# --no-packages only restores config and theme.
: >"$state/pacman-installed"
: >"$state/flatpak-installed"
printf 'Unknown\n' >"$state/theme"
: >"$test_tmp/restore-calls"
HOME="$restore_home" CALL_LOG="$test_tmp/restore-calls" fristad-restore "$archive" --no-packages >/dev/null
if grep -E '^(pacman |paru |flatpak install)' "$test_tmp/restore-calls"; then
  fail "--no-packages does not call package installers"
fi
[[ $(cat "$state/theme") == "Tokyo Night" ]] || fail "--no-packages still restores the theme"
pass "--no-packages restores config and theme only"

# Reject archives that try to escape their extraction directory.
mkdir -p "$test_tmp/evil"
printf '{"format_version":1}\n' >"$test_tmp/evil/manifest.json"
python3 - "$test_tmp/evil" "$test_tmp/evil.tar.gz" <<'PY'
import sys, tarfile
from pathlib import Path
src, out = Path(sys.argv[1]), sys.argv[2]
with tarfile.open(out, 'w:gz') as tar:
  tar.add(src / 'manifest.json', arcname='manifest.json')
  info = tarfile.TarInfo('../escape')
  info.size = 4
  import io
  tar.addfile(info, io.BytesIO(b'pwn!'))
PY
status=0
HOME="$restore_home" fristad-restore "$test_tmp/evil.tar.gz" >/dev/null 2>&1 || status=$?
(( status != 0 )) || fail "restore rejects path traversal in an archive"
pass "restore rejects path traversal in an archive"

printf '{"format_version":99}\n' >"$test_tmp/evil/manifest.json"
tar -czf "$test_tmp/future.tar.gz" -C "$test_tmp/evil" manifest.json
status=0
HOME="$restore_home" fristad-restore "$test_tmp/future.tar.gz" >/dev/null 2>&1 || status=$?
(( status != 0 )) || fail "restore rejects an unsupported manifest version"
pass "restore rejects an unsupported manifest version"
