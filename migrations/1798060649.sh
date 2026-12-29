echo "Disable Wi-Fi power save on Qualcomm QCC2072"

fristad-hw-pci 17cb:1112 || exit 0
[[ -x /usr/bin/fristad-network-wifi-powersave ]] || exit 0

if grep -qF '0x17cb:0x1112' /usr/bin/fristad-network-wifi-powersave; then
  echo "Waiting for updated fristad-network-wifi-powersave before disabling QCC2072 Wi-Fi power save"
  exit 75
fi

sudo /usr/bin/fristad-network-wifi-powersave auto
