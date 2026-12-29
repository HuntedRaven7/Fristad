echo "Install cf (Cloudflare CLI) via mise wrapper"

if [[ ! -f $HOME/.local/state/fristad/preinstalls-removed ]]; then
  fristad-mise-install npm:cf cf
fi
