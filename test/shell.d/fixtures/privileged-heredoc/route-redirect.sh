# A plain redirect into /etc, no sudo: the command re-execs itself as root.
cat >/etc/fristad/agent.conf <<EOF
helper=$HOME/.local/share/fristad/bin/fristad-agent
EOF
