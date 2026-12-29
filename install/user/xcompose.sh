# Set default XCompose that is triggered with Shift + CapsLock
tee ~/.XCompose >/dev/null <<EOF
# Run fristad-restart-xcompose to apply changes

# Include fast emoji access
include "/usr/share/fristad/default/xcompose"

# Identification
<Multi_key> <space> <n> : "$FRISTAD_USER_NAME"
<Multi_key> <space> <e> : "$FRISTAD_USER_EMAIL"
EOF
