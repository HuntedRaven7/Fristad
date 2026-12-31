# Show parity scoreboard: candidate vs reference manifest (#86)
show-parity-scoreboard reference candidate *args:
  fristad-update-lock run python3 {{justfile_directory()}}/scripts/evidence.py scoreboard parity {{reference}} {{candidate}} {{args}}

# Show freshness scoreboard: days behind a reference manifest (#86)
show-freshness-scoreboard reference candidate *args:
  fristad-update-lock run python3 {{justfile_directory()}}/scripts/evidence.py scoreboard freshness {{reference}} {{candidate}} {{args}}

# Write an update receipt, e.g. `ujust create-update-receipt ~/.local/state/fristad/receipts/latest.json fristad stable` (#87)
create-update-receipt output variant channel *args:
  fristad-update-lock run python3 {{justfile_directory()}}/scripts/evidence.py receipt create --output {{output}} --variant {{variant}} --channel {{channel}} {{args}}

# Show an update receipt (#87)
show-update-receipt path *args:
  fristad-update-lock run python3 {{justfile_directory()}}/scripts/evidence.py receipt show {{path}} {{args}}

# Scan user config for drift from shipped defaults (#87)
scan-config-drift *args:
  fristad-update-lock run python3 {{justfile_directory()}}/scripts/evidence.py receipt drift-scan {{args}}

# Revert config drift from shipped defaults; dry run unless --apply is passed (#87)
revert-config-drift *args:
  fristad-update-lock run python3 {{justfile_directory()}}/scripts/evidence.py receipt drift-revert {{args}}
