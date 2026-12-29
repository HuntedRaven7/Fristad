echo "Install basecamp (basecamp-cli) via mise wrapper"

if [[ ! -f $HOME/.local/state/fristad/preinstalls-removed ]]; then
  fristad-mise-install github:basecamp/basecamp-cli basecamp
fi
