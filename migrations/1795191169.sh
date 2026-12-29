echo "Install Flowtunes, endless music in the genre you pick"

if [[ ! -f $HOME/.local/state/fristad/preinstalls-removed ]]; then
  fristad-pkg-add flowtunes
fi
