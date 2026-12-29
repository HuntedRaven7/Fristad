#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

# The hardware install step persists the wireless regulatory domain from the
# machine's timezone without touching the radios until the reboot. Region and
# language setup were cut in Fristad, so only this hardware step remains.

tmp=$(cd -- "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$tmp"' EXIT

root=$tmp/root
fristad=$tmp/fristad
stub_bin=$tmp/bin
conf=$root/etc/conf.d/wireless-regdom
calls=$tmp/calls
mkdir -p "$stub_bin" "$fristad/bin" "$fristad/install/hardware"

ln -s "$ROOT/bin/fristad-cmd-present" "$fristad/bin/fristad-cmd-present"
sed -e "s|/etc/|$root/etc/|g" -e "s|/usr/share/zoneinfo|$root/usr/share/zoneinfo|g" \
  "$ROOT/install/hardware/set-wireless-regdom.sh" >"$fristad/install/hardware/set-wireless-regdom.sh"

cat >"$stub_bin/timedatectl" <<SH
#!/bin/bash
[[ \$1 == set-timezone && -f "$root/usr/share/zoneinfo/\$2" ]] || exit 1
ln -sfn "../usr/share/zoneinfo/\$2" "$root/etc/localtime"
SH
printf '#!/bin/bash\nexec "$@"\n' >"$stub_bin/sudo"
cat >"$stub_bin/set-wireless-regdom" <<SH
#!/bin/bash

unset WIRELESS_REGDOM
. "$conf"
[ -n "\${WIRELESS_REGDOM}" ] && iw reg set \${WIRELESS_REGDOM}
SH
cat >"$stub_bin/iw" <<SH
#!/bin/bash
echo "iw \$*" >>"$calls"
SH
chmod +x "$stub_bin"/*

fresh_root() {
  rm -rf "$root" "$calls"
  mkdir -p "$root/etc/conf.d" "$root/usr/share/zoneinfo/America"
  printf '#\n# Wireless regulatory domain configuration\n#\n#WIRELESS_REGDOM="US"\n' >"$conf"
  : >"$root/usr/share/zoneinfo/UTC"
  : >"$root/usr/share/zoneinfo/America/New_York"
  printf 'US\t+404251-0740023\tAmerica/New_York\tEastern (most areas)\n' \
    >"$root/usr/share/zoneinfo/zone.tab"
  ln -s ../usr/share/zoneinfo/UTC "$root/etc/localtime"
  : >"$calls"
}

export PATH="$stub_bin:$fristad/bin:$PATH"
export FRISTAD_PATH=$fristad

regdom_lines() {
  grep '^WIRELESS_REGDOM=' "$conf" || true
}

fresh_root
ln -sfn ../usr/share/zoneinfo/America/New_York "$root/etc/localtime"
bash "$fristad/install/hardware/set-wireless-regdom.sh"
[[ $(regdom_lines) == 'WIRELESS_REGDOM="US"' ]] || fail "an up-front install persists its timezone's country" "$(cat "$conf")"
[[ ! -s $calls ]] || fail "an up-front install leaves the radios alone" "$(cat "$calls")"
pass "an up-front install persists its timezone's country and leaves the radios to the reboot"

fresh_root
bash "$fristad/install/hardware/set-wireless-regdom.sh"
[[ -z $(regdom_lines) ]] || fail "the UTC placeholder names no country" "$(cat "$conf")"
pass "a deferred install's hardware step sets nothing from the UTC placeholder"
