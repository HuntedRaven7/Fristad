# Update Fristad and system packages (the intended update path)
update *args:
  @fristad-update {{args}}

# Check whether Fristad or Arch updates are available
update-check:
  @fristad-update-available
