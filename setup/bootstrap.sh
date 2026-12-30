#!/bin/bash

# Fristad setup bootstrapper. This script is the only shell that runs: it
# downloads the setup binary, refuses unless its checksum and its signature
# from the Gems signing key both verify, then runs it. Read it before piping it.
#   curl -fsSL https://raw.githubusercontent.com/HuntedRaven7/Fristad/main/setup/bootstrap.sh | bash

set -euo pipefail

# The overrides exist for the test; the pinned fingerprint is what you trust.
TTY=${FRISTAD_SETUP_TTY:-/dev/tty}
BASE=${FRISTAD_SETUP_BASE:-https://github.com/HuntedRaven7/Fristad/releases/latest/download}
KEY_URL=${FRISTAD_SETUP_KEY_URL:-https://edward.tarxz.zip/gems/repo.gpg.asc}
FPR=${FRISTAD_SETUP_KEY_FPR:-652ACCB51DC2BF37158B7E350ECBDB17AEE9F8E7}
BIN=fristad-setup_linux_amd64

die() { echo "fristad-setup: $*" >&2; exit 1; }

(( EUID != 0 )) || die "run as your owner user, not root"
[[ $(uname -m) == "x86_64" ]] || die "Fristad supports x86_64 only"
{ : <"$TTY"; } 2>/dev/null || die "setup is interactive and needs a terminal"
for tool in curl gpg sha256sum; do
  command -v "$tool" >/dev/null || die "$tool is required"
done

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export GNUPGHOME=$work/gnupg
mkdir -m 700 "$GNUPGHOME"
cd "$work"

curl -fsSL "$KEY_URL" -o key.asc || die "could not download the signing key"
[[ $(gpg --show-keys --with-colons key.asc | awk -F: '$1 == "fpr" { print $10 }' | head -n1) == "$FPR" ]] ||
  die "signing key does not match the pinned fingerprint $FPR"
gpg --batch --quiet --import key.asc

for file in "$BIN" "$BIN.sha256" "$BIN.sig"; do
  curl -fsSL "$BASE/$file" -o "$file" || die "could not download $file"
done

sha256sum --check --status "$BIN.sha256" || die "checksum mismatch; refusing to run"
gpg --batch --status-fd 1 --verify "$BIN.sig" "$BIN" 2>/dev/null | grep -q "^\[GNUPG:\] VALIDSIG .* $FPR\$" ||
  die "signature is not from the Gems signing key; refusing to run"

chmod +x "$BIN"
"./$BIN" <"$TTY"
