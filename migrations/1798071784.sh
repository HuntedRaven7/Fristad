echo "Disable Wi-Fi power save on Intel BE211"

fristad-hw-pci 8086:e440 || exit 0
[[ -x /usr/bin/fristad-network-wifi-powersave ]] || exit 0

if grep -qF '0x8086:0xe440' /usr/bin/fristad-network-wifi-powersave; then
  echo "Waiting for updated fristad-network-wifi-powersave before disabling BE211 Wi-Fi power save"
  exit 75
fi

sudo /usr/bin/fristad-network-wifi-powersave auto
