sudo dd status=none of=/etc/fristad/boot.conf <<EOF
cmdline=$boot_params
EOF
