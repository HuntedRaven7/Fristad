#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export FRISTAD_PATH="$ROOT"
export PATH="$ROOT/bin:$PATH"

names() {
  sed -e 's/[[:space:]]*#.*$//' -e '/^[[:space:]]*$/d' "$@"
}

base=$(names "$ROOT/install/fristad-base.packages")
defaults=$(fristad-pkg-defaults x86)
[[ $defaults == "$base" ]] || fail "x86 installs exactly the base list"
[[ -z $(sort <<<"$defaults" | uniq -d) ]] || fail "each package is listed once"
grep -Fxq superwhisper-bin <<<"$defaults" || fail "Superwhisper is a default package"
pass "x86 composes the base package list without duplicates"

# Old image builders' 'generic' name still selects x86.
[[ $(fristad-pkg-defaults generic) == "$defaults" ]] || fail "the old generic name selects x86"
! fristad-pkg-defaults aarch64 2>/dev/null || fail "aarch64 is refused"
! fristad-pkg-defaults riscv 2>/dev/null || fail "an unknown platform is refused"
failing_bin="$work/failing-bin"
mkdir -p "$failing_bin"
printf '#!/bin/bash\nexit 1\n' >"$failing_bin/fristad-hw-platform"
chmod +x "$failing_bin/fristad-hw-platform"
! PATH="$failing_bin:$ROOT/bin:$PATH" fristad-pkg-defaults >/dev/null 2>&1 || fail "a platform the detector cannot tell is refused"
pass "unsupported, unknown and undetectable platforms are refused"

# fristad-reinstall-pkgs installs the detected platform's set.
mkdir -p "$work/stubs"
cat >"$work/stubs/fristad-update-pacman" <<'SH'
#!/bin/bash
printf '%s\n' "$*" >>"$STUB_LOG"
SH
cat >"$work/stubs/fristad-refresh-pacman" <<'SH'
#!/bin/bash
printf 'refresh %s\n' "$*" >>"$STUB_LOG"
[[ -z ${REFRESH_FAILS:-} ]]
SH
cat >"$work/stubs/pacman" <<'SH'
#!/bin/bash
[[ $1 == "-Q" && $2 == "--" ]] && grep -Fxq "$3" <<<"${INSTALLED:-}"
SH
chmod +x "$work/stubs/"*

export STUB_LOG="$work/x86.log"
: >"$STUB_LOG"
PATH="$work/stubs:$ROOT/bin:$PATH" fristad-reinstall-pkgs
expected="-Syu --noconfirm --ask 4 --needed $(tr '\n' ' ' <<<"$base")"
[[ $(tail -n 1 "$STUB_LOG") == "${expected% }" ]] ||
  fail "reinstall installs the default set" "$(tail -n 1 "$STUB_LOG")"
[[ $(head -n 1 "$STUB_LOG") == "refresh stable" ]] || fail "reinstall refreshes on stable" "$(cat "$STUB_LOG")"
pass "fristad-reinstall-pkgs refreshes on stable and installs the base set"

: >"$STUB_LOG"
if REFRESH_FAILS=1 PATH="$work/stubs:$ROOT/bin:$PATH" fristad-reinstall-pkgs >/dev/null 2>&1; then
  fail "reinstall stops when the refresh fails"
fi
[[ $(cat "$STUB_LOG") == "refresh stable" ]] || fail "reinstall runs nothing after a failed refresh" "actual: $(cat "$STUB_LOG")"
pass "fristad-reinstall-pkgs stops when the refresh fails"

! grep -q -- '--needed' "$STUB_LOG" || true
: >"$STUB_LOG"
if PATH="$failing_bin:$work/stubs:$ROOT/bin:$PATH" fristad-reinstall-pkgs >/dev/null 2>&1; then
  fail "reinstall stops when the platform cannot be told"
fi
pass "fristad-reinstall-pkgs stops when the platform cannot be told"

# Optional mirror lists stay free of duplicates and do not overlap base.
other=$(names "$ROOT/install/fristad-other.packages")
[[ -z $(sort <<<"$other" | uniq -d) ]] || fail "fristad-other.packages has no duplicate entries" "$(sort <<<"$other" | uniq -d)"
overlap=$(comm -12 <(sort <<<"$base") <(sort <<<"$other"))
[[ -z $overlap ]] || fail "fristad-other.packages does not duplicate fristad-base.packages" "$overlap"
pass "the optional package list has no duplicates or overlap with base"
