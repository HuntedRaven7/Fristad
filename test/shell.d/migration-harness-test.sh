#!/bin/bash

set -euo pipefail

source "$(dirname "$0")/base-test.sh"

harness="$ROOT/scripts/migration-test.py"
[[ -f $harness ]] || fail "migration test harness exists"

output=$(python3 "$harness")
grep -q 'ok - every migration has a fixture assertion' <<<"$output" ||
  fail "migration harness passes on the shipped fixtures" "$output"
(( $(grep -c '^ok - .*fixture state, markers, and idempotency pass$' <<<"$output") >= 1 )) ||
  fail "migration harness checks fixture state and idempotency" "$output"
pass "migration harness passes on the shipped fixtures"

# A scratch copy of the harness proves the coverage gate rejects a new migration
# that lands without a fixture, and that a drifted config prints a diff.
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
mkdir -p "$scratch/bin" "$scratch/scripts" "$scratch/migrations"
cp "$ROOT/bin/fristad-migrate" "$scratch/bin/"
cp "$ROOT/scripts/migration-test.py" "$scratch/scripts/"
cp "$ROOT"/migrations/*.sh "$scratch/migrations/"
mkdir -p "$scratch/test"
cp -a "$ROOT/test/migrations" "$scratch/test/migrations"

printf 'echo "uncovered migration"\n' >"$scratch/migrations/9999999999.sh"

set +e
gate_output=$(python3 "$scratch/scripts/migration-test.py" 2>&1)
gate_status=$?
set -e
(( gate_status != 0 )) || fail "harness fails when a migration has no fixture assertion"
grep -q '9999999999.sh' <<<"$gate_output" || fail "coverage gate names the uncovered migration" "$gate_output"
pass "coverage gate rejects a migration without a fixture assertion"

rm "$scratch/migrations/9999999999.sh"
python3 - "$scratch/test/migrations/manifest.json" <<'PY'
import json
import sys

path = sys.argv[1]
with open(path, encoding="utf-8") as fh:
    manifest = json.load(fh)
manifest["fixtures"][0]["expect"]["home/.config/tmux/tmux.conf"] = "drifted expected state\n"
with open(path, "w", encoding="utf-8") as fh:
    json.dump(manifest, fh)
PY

set +e
diff_output=$(python3 "$scratch/scripts/migration-test.py" 2>&1)
diff_status=$?
set -e
(( diff_status != 0 )) || fail "harness fails on config state drift"
grep -q -- '--- expected/home/.config/tmux/tmux.conf' <<<"$diff_output" ||
  fail "failure output shows a unified diff of config state" "$diff_output"
grep -q -- '+++ actual/home/.config/tmux/tmux.conf' <<<"$diff_output" ||
  fail "failure output names the actual config state" "$diff_output"
pass "config state failure prints a unified diff"
