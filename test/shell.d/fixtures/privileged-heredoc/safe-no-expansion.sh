cat <<EOF | sudo tee /etc/udev/rules.d/99-fristad.rules >/dev/null
SUBSYSTEM=="power_supply", ATTR{type}=="Mains", RUN+="/usr/bin/fristad-powerprofiles-set"
EOF
