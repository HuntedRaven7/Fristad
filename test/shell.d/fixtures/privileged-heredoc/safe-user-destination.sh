mkdir -p ~/.config/fristad

cat >~/.config/fristad/agent.conf <<EOF
helper=$HOME/.local/share/fristad/bin/fristad-agent
EOF

cat >"$HOME/.local/bin/fristad-shim" <<EOF
exec "$FRISTAD_PATH/bin/fristad-agent" "$@"
EOF
