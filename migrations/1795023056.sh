echo "Install Fantasi, the image maker"

if [[ ! -f $HOME/.local/state/fristad/preinstalls-removed ]]; then
  fristad-pkg-add fantasi
fi
