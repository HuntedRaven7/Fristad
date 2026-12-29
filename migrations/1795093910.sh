echo "Relink agent skills for the fristad-make-* and fristad-contribute skills"

# web-game and fristad-app became fristad-make-game and fristad-make-app, and
# fristad-make-theme, fristad-make-plugin and fristad-contribute are new.
# Relinking drops the links to the old names and adds the new ones.
"$FRISTAD_PATH/bin/fristad-agent-skills-link"
