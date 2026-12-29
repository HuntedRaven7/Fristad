tmp=/tmp/fristad-generated
cat >"$tmp" <<EOF
command=$HOME/.local/share/fristad/bin/example
EOF
sudo install -m644 "${tmp}" /etc/fristad/example.conf
