# Search settings and actions (ujust recipes + toggles) by fuzzy name
search-settings *query:
  fristad-update-lock run python3 {{justfile_directory()}}/scripts/evidence.py launcher {{query}}

# List every searchable setting and action as JSON for the launcher
launcher-index:
  fristad-update-lock run python3 {{justfile_directory()}}/scripts/evidence.py launcher --json

# Show the unified Snapper/bootc history timeline from JSON inputs
show-timeline *args:
  fristad-update-lock run python3 {{justfile_directory()}}/scripts/evidence.py timeline timeline {{args}}

# Validate a workspace project document
validate-workspace file:
  fristad-update-lock run python3 {{justfile_directory()}}/scripts/evidence.py timeline workspace validate {{file}}

# Print the restore plan for a workspace project (launches nothing)
restore-workspace file:
  fristad-update-lock run python3 {{justfile_directory()}}/scripts/evidence.py timeline workspace restore {{file}}
