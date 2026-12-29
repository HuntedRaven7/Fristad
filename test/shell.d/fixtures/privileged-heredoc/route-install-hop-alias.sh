tmp=/tmp/fristad-generated
copy=$tmp
cat >"$tmp" <<EOF
command=$HOME/.local/share/fristad/bin/example
EOF
sudo install -m644 "$copy" /etc/fristad/example.conf
