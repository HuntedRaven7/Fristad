echo "Move the agent account dispatchers to ~/.local/state/fristad"

# ~/.local/share/fristad is a link to /usr/share/fristad on an install upgraded
# from Fristad 3, where the dispatchers can't be written. Any an earlier release
# wrote in the old directory stay: a session from before this has only those.
pam_env=/etc/security/pam_env.conf
if grep -qF '@{HOME}/.local/share/fristad/agent-accounts/bin' "$pam_env"; then
  sudo sed -i 's|@{HOME}/\.local/share/fristad/agent-accounts/bin|@{HOME}/.local/state/fristad/agent-accounts/bin|' "$pam_env"
fi

fristad-agent-account-dispatch
