DROP_IN=/etc/systemd/system/fristad-agent.service.d/override.conf

cat <<EOF | sudo tee "$DROP_IN" >/dev/null
[Service]
ExecStart=$FRISTAD_PATH/bin/fristad-agent
EOF
