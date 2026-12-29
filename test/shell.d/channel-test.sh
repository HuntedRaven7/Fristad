#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT
stub_bin="$test_tmp/bin"
mkdir -p "$stub_bin"

cat >"$stub_bin/pacman" <<'SH'
#!/bin/bash
[[ $1 == "-Qq" ]] || exit 1
shift
case "${TEST_PACKAGES:-fristad}" in
  fristad) [[ $* == "fristad fristad-settings" ]] ;;
  pre-rename) [[ $* == "fristad fristad-settings" ]] ;;
  *) exit 1 ;;
esac
SH
chmod +x "$stub_bin/pacman"

cat >"$stub_bin/fristad-version-channel" <<'SH'
#!/bin/bash
printf '%s\n' "${TEST_VERSION_CHANNEL:-unknown}"
SH
chmod +x "$stub_bin/fristad-version-channel"

current_channel() {
  TEST_PACKAGES="${1:-fristad}" TEST_VERSION_CHANNEL="${2:-unknown}" \
    PATH="$stub_bin:$ROOT/bin:$PATH" \
    "$ROOT/bin/fristad-channel-current"
}

[[ $(current_channel fristad stable) == "stable" ]] || fail "current channel detects stable"
[[ $(current_channel fristad testing) == "testing" ]] || fail "current channel detects testing"
[[ $(current_channel fristad rc) == "unknown" ]] || fail "current channel rejects retired channels"
[[ $(current_channel pre-rename stable) == "stable" ]] || fail "current channel supports a pre-rename install"
[[ $(current_channel none stable) == "unknown" ]] || fail "current channel is unknown without core packages"
pass "current channel reports stable, testing, or unknown"

version_channel() {
  FRISTAD_PACMAN_CONF="$1" "$ROOT/bin/fristad-version-channel"
}

cat >"$test_tmp/stable.conf" <<'CONF'
[gems]
Server = https://quinn.tarxz.zip/gems/arch/stable/$repo.db
CONF
cat >"$test_tmp/testing.conf" <<'CONF'
[gems]
Server = https://quinn.tarxz.zip/gems/arch/testing/$repo.db
CONF
cat >"$test_tmp/flat.conf" <<'CONF'
[gems]
Server = https://quinn.tarxz.zip/gems/arch/$repo.db
CONF

[[ $(version_channel "$test_tmp/stable.conf") == "stable" ]] || fail "version channel detects Gems stable"
[[ $(version_channel "$test_tmp/testing.conf") == "testing" ]] || fail "version channel detects Gems testing"
[[ $(version_channel "$test_tmp/flat.conf") == "unknown" ]] || fail "version channel ignores a repo without a channel"
pass "version channel detects Gems stable and testing from pacman.conf"
