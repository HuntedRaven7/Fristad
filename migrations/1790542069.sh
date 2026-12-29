echo "Install Hype, the Markdown presentation app"

if [[ ! -f $HOME/.local/state/fristad/preinstalls-removed ]]; then
  fristad-pkg-add hype
fi
