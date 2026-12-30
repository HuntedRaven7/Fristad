# Show parity scoreboard: candidate vs reference manifest (#86)
show-parity-scoreboard reference candidate *args:
  fristad-evidence scoreboard parity {{reference}} {{candidate}} {{args}}

# Show freshness scoreboard: days behind a reference manifest (#86)
show-freshness-scoreboard reference candidate *args:
  fristad-evidence scoreboard freshness {{reference}} {{candidate}} {{args}}

# Write an update receipt, e.g. `ujust create-update-receipt ~/.local/state/fristad/receipts/latest.json fristad stable` (#87)
create-update-receipt output variant channel *args:
  fristad-evidence receipt create --output {{output}} --variant {{variant}} --channel {{channel}} {{args}}

# Show an update receipt (#87)
show-update-receipt path *args:
  fristad-evidence receipt show {{path}} {{args}}

# Scan user config for drift from shipped defaults (#87)
scan-config-drift *args:
  fristad-evidence receipt drift-scan {{args}}

# Revert config drift from shipped defaults; dry run unless --apply is passed (#87)
revert-config-drift *args:
  fristad-evidence receipt drift-revert {{args}}
