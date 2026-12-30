#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

# The bootstrapper's whole job is to refuse anything that does not verify, so
# this builds a throwaway signing key and a file:// "release" and checks each
# way it can go wrong.

if ! command -v gpg >/dev/null; then
  echo "skip - gpg not installed"
  exit 0
fi

TEST_TMP=$(mktemp -d)
trap 'rm -rf "$TEST_TMP"' EXIT

BOOTSTRAP="$ROOT/setup/bootstrap.sh"
BIN=fristad-setup_linux_amd64

new_key() {
  local home=$1 name=$2
  mkdir -m 700 "$home"
  gpg --homedir "$home" --batch --quiet --passphrase '' --quick-generate-key "$name" ed25519 sign never 2>/dev/null
  gpg --homedir "$home" --with-colons --fingerprint "$name" | awk -F: '$1 == "fpr" { print $10; exit }'
}

FPR=$(new_key "$TEST_TMP/good" "good@example.test")
OTHER_FPR=$(new_key "$TEST_TMP/other" "other@example.test")
gpg --homedir "$TEST_TMP/good" --armor --export "$FPR" >"$TEST_TMP/key.asc"
: >"$TEST_TMP/tty"

release() {
  local dir=$1 signer=$2
  mkdir -p "$dir"
  printf '#!/bin/bash\necho setup-ran\n' >"$dir/$BIN"
  (cd "$dir" && sha256sum "$BIN" >"$BIN.sha256")
  gpg --homedir "$TEST_TMP/$signer" --batch --quiet --detach-sign -o "$dir/$BIN.sig" "$dir/$BIN" 2>/dev/null
}

run_bootstrap() {
  local dir=$1 fpr=$2
  FRISTAD_SETUP_BASE="file://$dir" FRISTAD_SETUP_KEY_URL="file://$TEST_TMP/key.asc" \
    FRISTAD_SETUP_KEY_FPR=$fpr FRISTAD_SETUP_TTY="$TEST_TMP/tty" \
    bash "$BOOTSTRAP" 2>&1
}

release "$TEST_TMP/ok" good
out=$(run_bootstrap "$TEST_TMP/ok" "$FPR") || fail "verified release runs" "$out"
[[ $out == *setup-ran* ]] || fail "verified release executes the binary" "$out"
pass "bootstrapper runs a binary whose checksum and signature verify"

release "$TEST_TMP/tampered" good
printf '#!/bin/bash\necho evil\n' >"$TEST_TMP/tampered/$BIN"
if out=$(run_bootstrap "$TEST_TMP/tampered" "$FPR"); then fail "tampered binary is refused" "$out"; fi
[[ $out == *"checksum mismatch"* && $out != *evil* ]] || fail "tampered binary reports a checksum mismatch" "$out"
pass "bootstrapper refuses a binary that does not match its checksum"

# A matching checksum is not enough: an attacker can publish both files.
release "$TEST_TMP/forged" other
if out=$(run_bootstrap "$TEST_TMP/forged" "$FPR"); then fail "binary signed by another key is refused" "$out"; fi
[[ $out == *"not from the Gems signing key"* && $out != *setup-ran* ]] || fail "forged signature is reported" "$out"
pass "bootstrapper refuses a binary signed by a different key"

if out=$(run_bootstrap "$TEST_TMP/ok" "$OTHER_FPR"); then fail "unpinned key is refused" "$out"; fi
[[ $out == *"does not match the pinned fingerprint"* ]] || fail "key mismatch is reported" "$out"
pass "bootstrapper refuses a signing key that is not the pinned one"
