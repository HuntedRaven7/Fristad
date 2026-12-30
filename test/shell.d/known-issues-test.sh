#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

cat >"$test_tmp/issues.json" <<'JSON'
{"entries": [
  {"id": "nvidia", "title": "NVIDIA flicker", "summary": "s", "applies": {"gpu": "nvidia", "since": "2027.01", "fixed": "2027.03"}},
  {"id": "all", "title": "Everyone", "summary": "s"},
  {"id": "fw", "title": "Framework only", "summary": "s", "applies": {"dmi": "framework", "channel": "testing"}}
]}
JSON

# $1 version, $2 channel, $3 gpu, $4 dmi: titles of the entries that apply.
matching() {
  FRISTAD_KNOWN_ISSUES_VERSION=$1 FRISTAD_KNOWN_ISSUES_CHANNEL=$2 \
    FRISTAD_KNOWN_ISSUES_PLATFORM=x86 FRISTAD_KNOWN_ISSUES_GPU=$3 \
    FRISTAD_KNOWN_ISSUES_DMI=$4 FRISTAD_KNOWN_ISSUES_CPU="" \
    "$ROOT/bin/fristad-known-issues" --file "$test_tmp/issues.json" --json |
    python3 -c 'import json,sys; print(",".join(e["id"] for e in json.load(sys.stdin)))'
}

[[ $(matching 2027.02-1 stable "NVIDIA Corp" "Dell XPS") == "nvidia,all" ]] || fail "version range and hardware both match"
[[ $(matching 2027.03-1 stable "NVIDIA Corp" "Dell XPS") == "all" ]] || fail "an entry stops applying at its fixed version"
[[ $(matching 2026.12-1 stable "NVIDIA Corp" "Dell XPS") == "all" ]] || fail "an entry does not apply before its since version"
[[ $(matching 2027.02-1 stable "AMD" "Dell XPS") == "all" ]] || fail "an entry does not apply on other hardware"
[[ $(matching "dev (abc1234)" stable "NVIDIA Corp" "Dell XPS") == "all" ]] || fail "a dev checkout matches no version range"
[[ $(matching 2027.02-1 testing "AMD" "Framework Laptop 16") == "all,fw" ]] || fail "dmi and channel selectors match together"
[[ $(matching 2027.02-1 stable "AMD" "Framework Laptop 16") == "all" ]] || fail "every selector must match"
pass "known issues match by version range and hardware"

out=$(FRISTAD_KNOWN_ISSUES_VERSION=2027.05-1 FRISTAD_KNOWN_ISSUES_CHANNEL=stable FRISTAD_KNOWN_ISSUES_PLATFORM=x86 \
  FRISTAD_KNOWN_ISSUES_GPU=AMD FRISTAD_KNOWN_ISSUES_DMI=Dell FRISTAD_KNOWN_ISSUES_CPU="" \
  "$ROOT/bin/fristad-known-issues" --file "$ROOT/default/fristad/known-issues.json" --notice)
[[ -z $out ]] || fail "the shipped file parses and prints nothing in notice mode when nothing applies" "$out"
pass "the shipped known-issues file is valid"
