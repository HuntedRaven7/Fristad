# Pick a bundled or installed theme
theme:
  @fristad-theme-switcher

# Apply a theme by name
theme-set name:
  @fristad-theme-set "{{name}}"

# List available themes
theme-list:
  @fristad-theme-list

# Install an extra theme from a git repository
theme-install url:
  @fristad-theme-install "{{url}}"

# Update extra themes installed from git
theme-update:
  @fristad-theme-update
