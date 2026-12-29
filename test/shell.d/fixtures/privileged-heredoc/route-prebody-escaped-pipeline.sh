#!/bin/bash

cat <<EOF | \
  sudo tee /etc/fristad/review.conf
ExecStart=$HOME/.local/bin/payload
EOF
