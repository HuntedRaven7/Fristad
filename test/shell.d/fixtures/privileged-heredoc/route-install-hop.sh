tmp=$(mktemp)

cat >"$tmp" <<EOF
#!/bin/bash
exec "$HOME/.local/share/fristad/bin/fristad-agent" "$@"
EOF

sudo install -m 0755 "$tmp" /usr/local/bin/fristad-agent-shim
