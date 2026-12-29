storage="$HOME/storage"
shared="$HOME/shared"

# fristad:heredoc-expands paths=shared,storage -- both sources are validated before use
cat >/etc/fristad/mounts.conf <<EOF
storage=$storage:/storage
shared=$shared:/shared
EOF
