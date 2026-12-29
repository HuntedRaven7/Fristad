mask=$((1 << bits))

cat >/etc/fristad/agent.conf <<EOF
helper=$HOME/.local/share/fristad/bin/fristad-agent
EOF
