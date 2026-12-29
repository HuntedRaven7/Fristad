if true; then
  cat <<-EOF | sudo tee /etc/fristad/indented.conf >/dev/null
	helper=$HOME/.local/share/fristad/bin/fristad-agent
	EOF
fi
