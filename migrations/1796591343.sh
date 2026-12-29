echo "Hold the ASUS Zenbook A16 (UX3607OA) NVMe link at PCIe Gen3 so the disk stops dropping off under load"

# See install/hardware/asus/fix-asus-zenbook-a16-nvme.sh. Rerunning the leaf
# rewrites the same unit, so another user having applied it already is harmless.
if ! fristad-hw-aarch64-qualcomm || ! fristad-hw-match "UX3607OA"; then
  exit 0
fi

sudo env PATH="$PATH" FRISTAD_PATH="$FRISTAD_PATH" bash -euo pipefail -c '
  source "$FRISTAD_PATH/install/hardware/asus/fix-asus-zenbook-a16-nvme.sh"
'
sudo systemctl start fristad-zenbook-a16-nvme-gen3.service
