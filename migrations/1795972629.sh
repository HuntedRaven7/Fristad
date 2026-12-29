echo "Generate themed shutdown icon for the current theme"

[[ ! -f /var/lib/fristad/login/shutdown.png ]] || exit 0

if [[ ! -x /usr/bin/fristad-theme-set-splash-colors || ! -x /usr/bin/fristad-theme-set-splash-icon ]]; then
  echo "Waiting for fristad update with fristad-theme-set-splash"
  exit 75
fi

fristad-theme-set-splash
