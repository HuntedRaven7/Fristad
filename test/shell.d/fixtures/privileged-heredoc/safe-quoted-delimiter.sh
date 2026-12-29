cat <<'EOF' | sudo tee /etc/udev/rules.d/99-fristad.rules >/dev/null
SUBSYSTEM=="power_supply", RUN+="/usr/bin/fristad-powerprofiles-set $HOME"
EOF

cat <<"XML" | sudo tee /etc/fristad/agent.xml >/dev/null
<config path="$HOME/.local/share/fristad" />
XML
