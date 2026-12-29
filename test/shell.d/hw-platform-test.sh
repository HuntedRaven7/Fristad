#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

detector="$ROOT/bin/omarchy-hw-platform"
test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

# -p in the shebang keeps exported functions and BASH_ENV out, so an ordinary
# Bash launch with a decoy -p argument is refused before it reads anything.
if /usr/bin/bash "$detector" -p >/dev/null 2>"$test_tmp/error"; then
  fail "omarchy-hw-platform refuses an ordinary Bash launch"
fi
grep -Fq "Refusing an unsafe Bash startup" "$test_tmp/error" || fail "omarchy-hw-platform explains the refusal" "$(cat "$test_tmp/error")"
pass "the detector refuses an ordinary Bash launch with a decoy -p"

# A privileged caller reads the live CPU architecture, never the environment's
# PATH or fixture roots.
root_runner=()
if (( EUID != 0 )); then
  root_runner=(unshare --user --map-root-user)
fi
if (( EUID == 0 )) || unshare --user --map-root-user true 2>/dev/null; then
  live=$("${root_runner[@]}" "$detector") || fail "root detects the live platform"
  [[ $live == "x86" ]] || fail "root detects x86" "live: $live"
  overridden=$(PATH="$test_tmp/bin:/usr/bin" "${root_runner[@]}" "$detector") || fail "root detects the live platform with PATH overridden"
  [[ $overridden == "$live" ]] || fail "root ignores PATH when detecting the platform"
  pass "root ignores fixture roots and PATH when detecting the platform"
else
  skip "no unprivileged user namespace; skipping the root override probe"
fi

# Non-x86 CPU architectures are refused instead of guessed.
mkdir -p "$test_tmp/bin"
cat >"$test_tmp/bin/uname" <<'SH'
#!/bin/bash
echo aarch64
SH
chmod +x "$test_tmp/bin/uname"
if PATH="$test_tmp/bin:$ROOT/bin:$PATH" "$detector" 2>"$test_tmp/error"; then
  fail "a non-x86 CPU is refused"
fi
grep -Fq "unsupported CPU architecture" "$test_tmp/error" || fail "the refusal explains why" "$(cat "$test_tmp/error")"
pass "a non-x86 CPU is refused with an explanation"

# omarchy-hw-x86 answers from the CPU alone.
rm -f "$test_tmp/bin/uname"
PATH="$ROOT/bin:$PATH" "$ROOT/bin/omarchy-hw-x86"
pass "omarchy-hw-x86 reports the live x86_64 CPU"
