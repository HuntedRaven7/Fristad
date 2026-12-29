#!/bin/bash

# fristad:heredoc-expands paths=none -- review regression fixture
sudo tee /etc/fristad/review.conf >/dev/null <<EOF
ExecStart=${target:-$HOME/.local/bin/payload}
EOF
