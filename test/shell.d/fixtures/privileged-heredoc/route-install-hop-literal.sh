#!/bin/bash

cat <<EOF >/tmp/fristad-review-unit
[Service]
ExecStart=$HOME/.local/bin/payload
EOF
sudo install -m 644 /tmp/fristad-review-unit /etc/systemd/system/review.service
