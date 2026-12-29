echo "Install oh-my-pi (omp) via mise wrapper"

if [[ ! -f $HOME/.local/state/fristad/preinstalls-removed ]]; then
  fristad-mise-install github:can1357/oh-my-pi omp
fi
