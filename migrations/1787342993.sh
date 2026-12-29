echo "Install ori (OpenRouter's agent harness) via mise wrapper"

if [[ ! -f $HOME/.local/state/fristad/preinstalls-removed ]]; then
  fristad-mise-install github:OpenRouterLabs/ori-releases ori
fi
