#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

homebrew_dir=$ROOT/system_files/usr/share/fristad/homebrew

# Every COPY source in the Containerfile exists, so renaming a tree cannot
# silently break the published layer.
while read -r _ source _; do
  [[ $source == --* ]] && continue
  compgen -G "$ROOT/${source%/}" >/dev/null || fail "Containerfile COPY source exists: $source"
done < <(grep '^COPY ' "$ROOT/common/Containerfile")
pass "every Containerfile COPY source exists"

# Brew PATH policy: appended after the system tools, owner only, inert without brew.
prefix=$test_tmp/brew
mkdir -p "$prefix/bin"
printf '#!/bin/sh\n' >"$prefix/bin/brew"
chmod +x "$prefix/bin/brew"
env_path=$(PATH=/usr/bin:/bin FRISTAD_BREW_PREFIX=$prefix sh -c ". '$ROOT/default/bash/brew-env'; printf %s \"\$PATH\"")
[[ $env_path == "/usr/bin:/bin:$prefix/bin:$prefix/sbin" ]] || fail "brew goes after the system directories on PATH" "$env_path"
env_path=$(PATH=/usr/bin:/bin FRISTAD_BREW_PREFIX=$test_tmp/none sh -c ". '$ROOT/default/bash/brew-env'; printf '%s|%s' \"\$PATH\" \"\${HOMEBREW_PREFIX:-}\"")
[[ $env_path == "/usr/bin:/bin|" ]] || fail "no brew leaves PATH and HOMEBREW_PREFIX alone" "$env_path"
if [[ $EUID != 0 ]]; then
  # A prefix some other account owns must not be wired into this user's shell.
  env_path=$(PATH=/usr/bin:/bin FRISTAD_BREW_PREFIX=/usr sh -c ". '$ROOT/default/bash/brew-env'; printf '%s|%s' \"\$PATH\" \"\${HOMEBREW_PREFIX:-}\"")
  [[ $env_path == "/usr/bin:/bin|" ]] || fail "a brew owned by another user is ignored" "$env_path"
fi
pass "brew-env appends after system tools and only for the owner"

# Shipped Brewfile policy: core formulae only, bottles only, nothing brew must not build.
for file in "$homebrew_dir"/*.Brewfile; do
  name=$(basename "$file")
  grep -q '^# description: ' "$file" || fail "$name starts with a description"
  while IFS= read -r line; do
    [[ -z $line || $line == "#"* ]] && continue
    [[ $line =~ ^brew\ \"([a-z0-9@._+-]+)\",\ args:\ \[\"force-bottle\"\]$ ]] ||
      fail "$name line is a core formula with force-bottle: $line"
    [[ ${BASH_REMATCH[1]} != gcc && ${BASH_REMATCH[1]} != glibc ]] || fail "$name has no gcc or glibc"
    # Dual-track delivery: herdr/pi/cliamp are pacman packages on the
    # mutable track and brew preinstalls in the bootc image, where
    # build_files/scripts/10-install-packages.sh filters them out of the
    # pacman set. Any other Brewfile entry duplicating the base list is
    # still a policy violation.
    case ${BASH_REMATCH[1]} in
      herdr|pi-coding-agent|cliamp)
        grep -q "${BASH_REMATCH[1]}" "$ROOT/build_files/scripts/10-install-packages.sh" ||
          fail "$name dual-track package is filtered from bootc pacman set: ${BASH_REMATCH[1]}"
        ;;
      *)
        if grep -qxF "${BASH_REMATCH[1]}" "$ROOT/install/fristad-base.packages"; then
          fail "$name duplicates a pacman base package: ${BASH_REMATCH[1]}"
        fi
        ;;
    esac
  done <"$file"
  [[ $name == preinstall.Brewfile ]] || grep -q "\"install.brew.${name%.Brewfile}\"" "$ROOT/default/fristad/fristad-menu.jsonc" ||
    fail "$name has an Install > Homebrew menu row"
done
pass "shipped Brewfiles follow the bottles-only core-formulae policy and have menu rows"

# Installer pin: a full commit and a sha256, never a branch.
grep -qE '^commit=[0-9a-f]{40}$' "$homebrew_dir/installer.pin" || fail "installer.pin pins a full commit"
grep -qE '^sha256=[0-9a-f]{64}$' "$homebrew_dir/installer.pin" || fail "installer.pin pins a sha256"
pass "Homebrew installer is pinned"

# fristad-install-bundle lists bundles and refuses unknown or path-like names.
listing=$(FRISTAD_HOMEBREW_DIR=$homebrew_dir fristad-install-bundle)
grep -q $'^cli\t' <<<"$listing" || fail "install-bundle lists the cli bundle" "$listing"
if FRISTAD_HOMEBREW_DIR=$homebrew_dir fristad-install-bundle ../cli 2>/dev/null; then
  fail "install-bundle rejects a path-like bundle name"
fi
pass "install-bundle lists bundles and rejects bad names"

# The bootc Flatpak declarations list the same apps the mutable first-run installs.
declared=$(sed -n 's/^\[Flatpak Preinstall \(.*\)\]$/\1/p' "$ROOT/system_files/usr/share/flatpak/preinstall.d/fristad.preinstall" | sort)
installed=$(grep -o 'for app in .*; do' "$ROOT/install/user/first-run/flatpak-preinstalls.sh" | sed 's/for app in //; s/; do//' | tr ' ' '\n' | sort)
[[ $declared == "$installed" ]] || fail "Flatpak preinstall file matches first-run installs" "declared: $declared
installed: $installed"
for app in $declared; do
  grep -qxF "  $app" <(sed -n '/^apps=(/,/^)/p' "$ROOT/bin/fristad-update-flatpaks") || fail "fristad-update-flatpaks updates $app"
done
pass "Flatpak preinstall declarations match first-run and update lists"
