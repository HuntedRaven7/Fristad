echo "Show an agent's logo on its own in the titlebar of its terminal"

# An agent's launcher icon is its logo in a terminal window, which on the
# titlebar of that terminal is a window inside a window. The launchers Fristad
# ships now name the logo alone for titlebars; the ones already installed are
# copies, so each gets the line its shipped launcher has. A launcher that names
# an icon for titlebars already, or that Fristad doesn't ship, is left alone.
applications=$HOME/.local/share/applications

for shipped in "$FRISTAD_PATH"/applications/*.desktop "$FRISTAD_PATH"/default/applications/fristad-agent-*.desktop; do
  installed=$applications/${shipped##*/}
  [[ -f $installed ]] || continue

  if key=$(grep -m1 '^X-Fristad-Titlebar-Icon=' "$shipped") && ! grep -q '^X-Fristad-Titlebar-Icon=' "$installed"; then
    KEY=$key awk '!done && /^Icon=/ { print; print ENVIRON["KEY"]; done = 1; next } { print }' "$installed" >"$installed.fristad-migrate" &&
      cat "$installed.fristad-migrate" >"$installed"
    rm -f "$installed.fristad-migrate"
  fi
done

# Drawing the icon set puts the logos where titlebars look for them right away,
# where they would otherwise wait for the next theme switch.
fristad-theme-set-icons || true
