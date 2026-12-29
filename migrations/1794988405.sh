echo "Link every agent skill from the Fristad tree in use"

# Skills were linked once, at first login, so skills shipped since (web-game)
# never reached existing installs, and a dev-linked checkout's agents kept
# reading the package's copies.
"$FRISTAD_PATH/bin/fristad-agent-skills-link"
