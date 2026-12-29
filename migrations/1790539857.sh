echo "Install Monologue, the webcam recorder"

if [[ ! -f $HOME/.local/state/fristad/preinstalls-removed ]]; then
  fristad-pkg-add monologue
fi
