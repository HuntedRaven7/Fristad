# Apply the detected x86_64 hardware profile's fixups.
#
# Sourced by run_logged from all.sh at install, on an image's first boot (where
# all.sh is queued as deferred steps), and whenever fristad-apply-hardware is
# rerun after a hardware change. fristad-hw-profile compares the detected
# profile with the last applied one and only runs fixups on a change, so this
# leaf is idempotent.

fristad-hw-profile --apply
