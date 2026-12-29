echo "Install missing headers for the Fristad or T2 kernel"

# Fresh ISO installs mark earlier migrations complete, so the kernel migration
# cannot repair headers omitted by those installers. Package installation is
# idempotent when another user has already applied this repair.
for kernel in linux-fristad linux-t2; do
  if fristad-pkg-present "$kernel"; then
    fristad-pkg-add "$kernel-headers"
  fi
done
