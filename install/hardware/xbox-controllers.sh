# Bluetooth Xbox controllers work out of the box: linux-fristad ships xpadneo prebuilt and signed, so it loads under Secure Boot too.
# Any other kernel, beside it or instead, keeps the menu installer and DKMS.

fristad-pkg-present xpadneo-dkms && return 0
[[ $(pacman -Qqo /usr/lib/modules/*/modules.builtin 2>/dev/null | sort -u) == "linux-fristad" ]] || return 0

# A kernel pinned with IgnorePkg would leave the module package unable to update; case matches as pacman's fnmatch does.
while read -r pattern; do
  # shellcheck disable=SC2254,SC2194 # pacman IgnorePkg entries are globs
  case linux-fristad in $pattern) return 0 ;; esac
done < <(LC_ALL=C pacman-conf IgnorePkg 2>/dev/null || true)

FRISTAD_PKG_DEFER=1 fristad-pkg-add linux-fristad-xpadneo xpadneo
