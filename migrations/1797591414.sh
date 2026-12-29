echo "Disable spurious PCIe Wi-Fi and ADSP GLINK sleep wakeups on Qualcomm Snapdragon machines"

if ! fristad-hw-aarch64-qualcomm; then
  exit 0
fi

rules_file="/etc/udev/rules.d/90-fristad-qualcomm-sleep-wakeups.rules"
if [[ -f $rules_file ]] &&
  grep -qF 'ATTR{vendor}=="0x17cb"' "$rules_file" &&
  grep -qF 'ATTR{device/rpmsg_name}=="lpass"' "$rules_file"; then
  exit 0
fi

sudo env PATH="$PATH" FRISTAD_PATH="$FRISTAD_PATH" bash -euo pipefail -c '
  source "$FRISTAD_PATH/install/hardware/qualcomm/sleep-wakeups.sh"
'
