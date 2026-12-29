echo "Install hey (hey-cli) via mise wrapper"

if [[ ! -f $HOME/.local/state/fristad/preinstalls-removed ]]; then
  fristad-mise-install github:basecamp/hey-cli hey
fi
