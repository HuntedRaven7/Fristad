#!/bin/bash

# Launch the first-boot wizard once, on the first login, in a floating terminal.
# The wizard marks itself done on completion or skip; a cancelled run leaves
# the marker absent so the next login or 'ujust first-boot' offers it again.

if fristad-done check first-boot-wizard; then
  exit 0
fi

fristad-launch-floating-terminal-with-presentation fristad-first-boot-wizard
