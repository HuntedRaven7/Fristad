echo "Relink agent skills for the fristad-diagnose-crash rename"

# diagnose-crash became fristad-diagnose-crash. Relinking drops the links to
# the old name and adds the new one.
"$FRISTAD_PATH/bin/fristad-agent-skills-link"
