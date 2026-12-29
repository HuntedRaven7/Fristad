#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

dispatch="$ROOT/bin/omarchy-lifecycle-dispatch"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

operations=(provision-prepare provision-commit provision-verify reset-prepare reset-verify reset-commit reset-rollback update-verify update-takeover luks-slots setup-boot setup-system setup-user post-install pre-remove enable-fingerprint disable-fingerprint)

# -p in the shebang keeps a root caller's exported functions and BASH_ENV out,
# so an ordinary Bash launch with a decoy -p argument is refused before it
# resolves anything.
status=0
output=$(/usr/bin/bash "$dispatch" -p 2>&1) || status=$?
(( status == 126 )) && [[ $output == "Refusing an unsafe Bash startup." ]] ||
  fail "an ordinary Bash launch with a decoy -p is refused" "status $status: $output"
pass "an ordinary Bash launch with a decoy -p is refused"

mkdir -p "$tmp/full/usr/lib/omarchy/mac-boot"
for operation in "${operations[@]}"; do
  printf '#!/bin/bash\necho ran\n' >"$tmp/full/usr/lib/omarchy/mac-boot/$operation"
  chmod 755 "$tmp/full/usr/lib/omarchy/mac-boot/$operation"
done
chmod -R go-w "$tmp/full"

# Fristad ships x86_64 only, where every operation is a no-op even with stale
# platform entrypoints on disk.
require_platform_fixtures "lifecycle dispatch on platform fixtures"
for operation in "${operations[@]}"; do
  output=$(OMARCHY_LIFECYCLE_ROOT="$tmp/full" "$dispatch" "$operation" --flag 2>&1) || fail "x86: $operation is a no-op" "$output"
  [[ -z $output ]] || fail "x86: $operation runs nothing and says nothing" "$output"
  output=$(OMARCHY_LIFECYCLE_ROOT="$tmp/full" "$dispatch" --resolve "$operation" 2>&1) || fail "x86: $operation resolves" "$output"
  [[ -z $output ]] || fail "x86: $operation resolves to nothing" "$output"
done
pass "x86: every operation is a no-op and no platform entrypoint runs"

status=0
output=$(OMARCHY_LIFECYCLE_ROOT="$tmp/full" "$dispatch" unknown-operation 2>&1) || status=$?
(( status == 2 )) && [[ $output == Usage:* ]] || fail "'unknown-operation' is a usage error" "status $status: $output"

status=0
output=$(OMARCHY_LIFECYCLE_ROOT="$tmp/full" "$dispatch" "provision-prepare provision-commit" 2>&1) || status=$?
(( status == 2 )) || fail "two operation names in one argument are a usage error" "status $status: $output"
pass "an operation outside the fixed set is a usage error"

# Root is refused a user operation only where the platform registers it, so an
# installer run with sudo still finishes on x86.
for operation in setup-user post-install pre-remove; do
  OMARCHY_LIFECYCLE_ROOT="$tmp/full" "$dispatch" "$operation" >/dev/null
done
pass "root runs user operations as no-ops on x86"

# Root resolves only the fixed /usr/lib path, whatever fixture root its
# environment names, and runs no code from BASH_ENV or exported functions.
if unshare --user --map-root-user true 2>/dev/null; then
  printf 'touch %q\n' "$tmp/bash-env-ran" >"$tmp/bash-env"
  dirname() { touch "$tmp/function-ran"; echo /nonexistent; }
  export -f dirname
  BASH_ENV="$tmp/bash-env" unshare --user --map-root-user "$dispatch" --resolve provision-commit >/dev/null 2>&1
  unset -f dirname
  [[ ! -e $tmp/bash-env-ran && ! -e $tmp/function-ran ]] || fail "root runs no code from BASH_ENV or exported functions"
  pass "root runs no code from BASH_ENV or exported functions"
else
  skip "no unprivileged user namespace; skipping the root override probe"
fi
