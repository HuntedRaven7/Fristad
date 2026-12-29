# Boot keyboards that leave Fn-lock to Linux (ASUS laptops and keyboards, Apple
# and Apple-style keyboards such as the Lofree Flow84) with media keys on the
# top row; Fn gives F1-F12. Set up already, by Fristad or an administrator, it
# stays as it is. Apple Silicon is left alone: the fristad-mac package owns its
# keyboard mode. Setup's last step builds the boot image, so none is built here.
modprobe_dir="${FRISTAD_MODPROBE_DIR:-/etc/modprobe.d}"
fn_option='^[[:space:]]*options[[:space:]]+(hid_apple[[:space:]].*fnmode|(hid_asus|asus_wmi)[[:space:]].*fnlock_default)='
if ! fristad-hw-aarch64-apple && ! grep -qsE "$fn_option" "$modprobe_dir"/*.conf; then
  fristad-device-keyboard-toprow mediakeys --no-rebuild
fi
