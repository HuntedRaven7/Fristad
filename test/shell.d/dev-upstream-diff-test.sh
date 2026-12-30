#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

# A scratch checkout: the real rename script, an upstream commit with Omarchy
# names, and a Fristad commit on top that changes one of the two files.
repo="$test_tmp/repo"
mkdir -p "$repo/scripts" "$repo/bin"
cp "$ROOT/scripts/rename-omarchy-to-fristad.sh" "$repo/scripts/"
git -C "$repo" init -q
git -C "$repo" config user.email test@example.invalid
git -C "$repo" config user.name test
git -C "$repo" remote add upstream https://example.invalid/upstream.git

printf '#!/bin/bash\necho omarchy one\n' >"$repo/bin/omarchy-same"
printf '#!/bin/bash\necho omarchy two\n' >"$repo/bin/omarchy-changed"
printf 'only upstream\n' >"$repo/bin/omarchy-gone"
git -C "$repo" add -A
git -C "$repo" commit -q -m upstream
git -C "$repo" update-ref refs/remotes/upstream/quattro HEAD

git -C "$repo" rm -q -r --cached bin
rm -rf "$repo/bin"
mkdir "$repo/bin"
printf '#!/bin/bash\necho fristad one\n' >"$repo/bin/fristad-same"
printf '#!/bin/bash\necho fristad two, edited\n' >"$repo/bin/fristad-changed"
printf 'only fristad\n' >"$repo/bin/fristad-new"
git -C "$repo" add -A
git -C "$repo" commit -q -m fristad

stat=$(cd "$repo" && "$ROOT/bin/fristad-dev-upstream-diff" --stat bin)

grep -qE '^same +bin/fristad-same$' <<<"$stat" || fail "unchanged file is reported same after the rebrand" "$stat"
grep -qE '^differs +bin/fristad-changed$' <<<"$stat" || fail "edited file is reported as differing" "$stat"
grep -qE '^upstream-only +bin/fristad-gone$' <<<"$stat" || fail "file missing in Fristad is upstream-only, under its Fristad name" "$stat"
grep -qE '^fristad-only +bin/fristad-new$' <<<"$stat" || fail "file missing upstream is fristad-only" "$stat"
pass "stat classifies files across the rename"

diff_out=$(cd "$repo" && "$ROOT/bin/fristad-dev-upstream-diff" bin/fristad-changed)
grep -q '^-echo fristad two, edited$' <<<"$diff_out" || fail "diff shows the Fristad side" "$diff_out"
grep -q '^+echo fristad two$' <<<"$diff_out" || fail "diff shows the rebranded upstream side" "$diff_out"
pass "diff compares against the rebranded upstream copy"

if (cd "$repo" && "$ROOT/bin/fristad-dev-upstream-diff" --ref upstream/missing bin/fristad-same) >/dev/null 2>&1; then
  fail "unknown ref is an error"
fi
pass "unknown ref fails"
