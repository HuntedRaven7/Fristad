echo "Install Kimi coding agent mise wrapper"

if [[ ! -f $HOME/.local/state/fristad/preinstalls-removed ]] && fristad-cmd-missing kimi; then
  fristad-mise-install npm:@moonshot-ai/kimi-code kimi
fi
