echo "Remove the retired Direct Boot EFI entry so the machine boots through Limine"

# Setup > Direct Boot needed EFI and efibootmgr, and never ran on Apple Silicon.
[[ -d /sys/firmware/efi ]] || exit 0
omarchy-cmd-present efibootmgr || exit 0

# Setup > Direct Boot labeled its entry exactly "Omarchy"; Limine's own is
# "Limine". efibootmgr 18 follows each label with a tab and the device path.
efi_labels=$(efibootmgr | cut -f1)

for boot_num in $(sed -nE 's/^Boot([0-9A-Fa-f]+)\*?[[:space:]]+Omarchy[[:space:]]*$/\1/p' <<<"$efi_labels"); do
  sudo efibootmgr --bootnum "$boot_num" --delete-bootnum >/dev/null
done
