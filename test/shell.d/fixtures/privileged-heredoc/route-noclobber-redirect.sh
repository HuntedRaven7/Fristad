# `>|` is a plain redirect with noclobber overridden, not a redirect into a pipe.
cat >|/etc/fristad/agent.conf <<EOF
helper=$HOME/.local/share/fristad/bin/fristad-agent
EOF
