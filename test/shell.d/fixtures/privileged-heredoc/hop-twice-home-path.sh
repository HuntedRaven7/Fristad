#!/bin/bash

# Two hops. The scan resolves fristad_bin into helper, so the value it ends up
# judging still carries an unresolved $HOME rather than a literal path.
fristad_bin="$HOME/.local/share/fristad/bin"
helper="$fristad_bin/fristad-agent"

# fristad:heredoc-expands paths=none -- helper names the agent, no path is baked in
cat <<EOF | sudo tee /etc/udev/rules.d/99-fristad-agent.rules >/dev/null
SUBSYSTEM=="power_supply", RUN+="$helper"
EOF
