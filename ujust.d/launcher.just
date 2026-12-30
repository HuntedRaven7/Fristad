# Search settings and actions (ujust recipes + toggles) by fuzzy name
search-settings *query:
  fristad-evidence launcher {{query}}

# List every searchable setting and action as JSON for the launcher
launcher-index:
  fristad-evidence launcher --json

# Show the unified Snapper/bootc history timeline from JSON inputs
show-timeline *args:
  fristad-evidence timeline timeline {{args}}

# Validate a workspace project document
validate-workspace file:
  fristad-evidence timeline workspace validate {{file}}

# Print the restore plan for a workspace project (launches nothing)
restore-workspace file:
  fristad-evidence timeline workspace restore {{file}}
