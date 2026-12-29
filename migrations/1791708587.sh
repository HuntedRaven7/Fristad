echo "Install Signed, the PDF signing app"

if [[ ! -f $HOME/.local/state/fristad/preinstalls-removed ]]; then
  fristad-pkg-add signed
fi
