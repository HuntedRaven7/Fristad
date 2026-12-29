#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

# The greetd login screen and the initramfs unlock splash share Splash.qml,
# Logo.qml and SplashColors.qml. They must show Fristad's own mark in the
# active theme's palette, resolve a sensible default bundled theme on fresh
# installs, and ship no upstream logo or wordmark.

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

# --- Greeter palette and Fristad mark wiring ---
grep -qF 'path: "/var/lib/fristad/login/colors"' "$ROOT/default/splash/ui/greeter.qml" ||
  fail "greeter.qml reads the active theme's splash palette"
grep -qF 'readonly property var colors: theme.colors' "$ROOT/default/splash/ui/greeter.qml" ||
  fail "greeter.qml exposes the theme palette to Splash.qml"
grep -qF 'Splash {' "$ROOT/default/splash/ui/greeter.qml" ||
  fail "greeter.qml renders the shared Fristad Splash screen"
grep -qF 'color: window.colors.accent' "$ROOT/default/splash/ui/Splash.qml" ||
  fail "Splash.qml tints the Fristad logo from the active theme accent"
pass "greetd login screen draws the shared Fristad Splash in the active theme palette"

# SplashColors.qml's built-in defaults must be the chosen default theme's
# (Tokyo Night's) splash palette, which is what first boot shows before
# fristad-theme-set-splash-colors has written /var/lib/fristad/login/colors.
default_colors=$(python3 - "$ROOT" <<'PY'
import re, sys
from pathlib import Path
root = Path(sys.argv[1])
toml = (root / "themes/tokyo-night/colors.toml").read_text()
def key(name):
  match = re.search(rf'^{name} = "(#[0-9a-fA-F]{{6}})"', toml, re.M)
  assert match, f"missing {name} in tokyo-night/colors.toml"
  return match.group(1)
print(" ".join(key(k) for k in ("background", "splash_foreground", "splash_accent", "red")))
PY
)
qml=$(<"$ROOT/default/splash/ui/SplashColors.qml")
for entry in $default_colors; do
  grep -qF "\"$entry\"" <<<"$qml" || fail "SplashColors.qml defaults include Tokyo Night's $entry"
done
[[ $(<"$ROOT/default/regions/global/theme") == "Tokyo Night" ]] ||
  fail "the global default bundled theme is Tokyo Night"
[[ $(FRISTAD_PATH="$ROOT" "$ROOT/bin/fristad-theme-default") == "Tokyo Night" ]] ||
  fail "fristad-theme-default resolves the bundled default theme"
pass "SplashColors.qml defaults and fristad-theme-default match Tokyo Night"

# --- Grep proof: no upstream logo or wordmark in shipped brand assets ---
if grep -rIniE 'omarch|omacom' "$ROOT/assets" "$ROOT/default/plymouth" "$ROOT/default/splash"; then
  fail "no upstream name in shipped logo, Plymouth or splash assets"
fi
brand_strings=$(find "$ROOT/assets" "$ROOT/default/plymouth" "$ROOT/default/splash" -type f -print0 | xargs -0 strings)
if grep -qiE 'omarch|omacom' <<<"$brand_strings"; then
  fail "no upstream name in shipped logo, Plymouth or splash binaries"
fi
if grep -rFl 'M720 120h-15' "$ROOT/default" "$ROOT/assets"; then
  fail "no upstream wordmark path remains in shipped QML"
fi
pass "shipped brand assets and QML carry no upstream logo or wordmark"

grep -qF '<title>Fristad mark</title>' "$ROOT/assets/fristad-mark.svg" ||
  fail "Fristad's original mark ships as SVG"
grep -qF '15x15 Fristad F emblem' "$ROOT/default/splash/ui/Logo.qml" ||
  fail "Logo.qml draws Fristad's own mark"
pass "Fristad's mark is the shipped identity on the greeter and boot splash"

# --- Logo.qml renders the Fristad F emblem in the active theme's five bands ---
qml_test_runner=""
for candidate in /usr/lib/qt6/bin/qmltestrunner /usr/lib/qt6/qmltestrunner; do
  if [[ -x $candidate ]]; then
    qml_test_runner=$candidate
    break
  fi
done

if [[ -n $qml_test_runner ]]; then
  qml_fixture="$test_tmp/qml"
  mkdir -p "$qml_fixture"
  cp "$ROOT/default/splash/ui/Logo.qml" "$qml_fixture/"
  icon="$test_tmp/icon.png"
  "$ROOT/bin/fristad-theme-set-splash-icon" a8cd76 "$icon"

  # Sample the five shutdown-icon bands at the same rows the existing
  # theme-set-splash test uses, so a greeter/logo change that drifts from the
  # themed shutdown icon is caught here too.
  read -r -a icon_bands <<<"$(python3 - "$icon" <<'PY'
import struct, sys, zlib
with open(sys.argv[1], "rb") as fh:
  assert fh.read(8) == b"\x89PNG\r\n\x1a\n"
  idat = bytearray()
  while hdr := fh.read(8):
    ln, tag = struct.unpack(">I4s", hdr)
    data = fh.read(ln)
    fh.read(4)
    if tag == b"IDAT":
      idat.extend(data)
  raw = zlib.decompress(bytes(idat))
def pixel(x, y):
  off = y * (1 + 180 * 3) + 1 + x * 3
  return "#%02x%02x%02x" % tuple(raw[off:off + 3])
print(" ".join(pixel(6, y) for y in (6, 54, 78, 114, 138)))
PY
)"

  cat >"$qml_fixture/tst_greeter_logo.qml" <<EOF
import QtQuick
import QtTest

Item {
  width: 810
  height: 190
  property bool saved: false

  Rectangle {
    id: canvas
    anchors.fill: parent
    color: "#1a1b26"

    Logo {
      id: logo
      anchors.fill: parent
      color: "#a8cd76"
    }
  }

  TestCase {
    name: "GreeterLogo"
    when: windowShown

    function test_fristad_emblem_in_theme_bands() {
      waitForRendering(canvas)
      const img = grabImage(canvas)
      // The Fristad F emblem's solid left column (x=15) across the five
      // bands, matching fristad-theme-set-splash-icon's shutdown.png.
      const bands = [25, 55, 85, 125, 155].map(y => String(img.pixel(15, y)).toLowerCase())
      compare(bands.join(" "), "${icon_bands[*]}")
      // The emblem's open centre stays at the theme's background, which a
      // solid upstream wordmark bar would not.
      compare(String(img.pixel(60, 85)).toLowerCase(), "#1a1b26")
      canvas.grabToImage(function(result) { saved = result.saveToFile("${test_tmp}/logo.png") })
      tryCompare(canvas.parent, "saved", true)
    }
  }
}
EOF
  qml_out=$(QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME= QT_QUICK_BACKEND=software \
    "$qml_test_runner" -import "$qml_fixture" -input "$qml_fixture/tst_greeter_logo.qml" -o -,txt 2>&1) ||
    fail "Logo.qml renders Fristad's emblem in the theme's five bands" "$qml_out"
  pass "Logo.qml renders Fristad's emblem in the active theme's five bands"
else
  skip "Qt6 qmltestrunner not found; skipping Logo.qml render check"
fi

qmllint_bin=""
for candidate in /usr/lib/qt6/bin/qmllint; do
  [[ -x $candidate ]] && qmllint_bin=$candidate && break
done
command -v qmllint >/dev/null 2>&1 && qmllint_bin=${qmllint_bin:-$(command -v qmllint)}
if [[ -n $qmllint_bin ]]; then
  lint_out=$("$qmllint_bin" -I /usr/lib/qt6/qml "$ROOT"/default/splash/ui/*.qml 2>&1) ||
    fail "splash and greeter QML passes qmllint" "$lint_out"
  pass "splash and greeter QML passes qmllint"
fi

# --- Default theme resolution with hardware availability semantics ---
fixture_root="$test_tmp/fristad"
mkdir -p "$fixture_root/default/regions/global" "$fixture_root/themes/tokyo-night" \
  "$fixture_root/themes/anduril-bluechip"
printf 'Tokyo Night\n' >"$fixture_root/default/regions/global/theme"
: >"$fixture_root/themes/tokyo-night/colors.toml"
printf 'anduril,bluechip\n' >"$fixture_root/themes/anduril-bluechip/hardware"
: >"$fixture_root/themes/anduril-bluechip/colors.toml"

# No matching device tree (x86, or no proc fixture): hardware-gated theme is
# unavailable and the global choice wins.
[[ $(FRISTAD_PATH="$fixture_root" "$ROOT/bin/fristad-theme-default") == "Tokyo Night" ]] ||
  fail "fristad-theme-default skips a hardware theme without a matching device tree"

# With a matching compatible string, the hardware-specific theme wins.
fake_platform "$test_tmp/hw" aarch64
printf 'anduril,bluechip\0other,board\0' >"$test_tmp/hw/proc/device-tree/compatible"
[[ $(FRISTAD_PROC_ROOT="$test_tmp/hw/proc" FRISTAD_PATH="$fixture_root" "$ROOT/bin/fristad-theme-default") == "anduril-bluechip" ]] ||
  fail "fristad-theme-default picks a matching hardware theme"

# A hardware theme with no colors.toml cannot be chosen.
rm "$fixture_root/themes/anduril-bluechip/colors.toml"
[[ $(FRISTAD_PROC_ROOT="$test_tmp/hw/proc" FRISTAD_PATH="$fixture_root" "$ROOT/bin/fristad-theme-default") == "Tokyo Night" ]] ||
  fail "fristad-theme-default requires the chosen theme to be bundled"

# An unbundled global default fails loudly instead of seeding a broken theme.
printf 'Not Installed\n' >"$fixture_root/default/regions/global/theme"
if FRISTAD_PATH="$fixture_root" "$ROOT/bin/fristad-theme-default" >/dev/null 2>&1; then
  fail "fristad-theme-default rejects an unbundled default theme"
fi
pass "fristad-theme-default honors hardware availability and bundled-theme resolution"
