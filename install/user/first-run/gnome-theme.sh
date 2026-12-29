#!/bin/bash

# GNOME/GTK defaults for Fristad's upstream-like desktop apps (Nautilus,
# Gradia, Loupe, File Roller...), plus the Ghostty + bash terminal default.

set -euo pipefail

gsettings set org.gnome.desktop.interface gtk-theme "Adwaita-dark"
gsettings set org.gnome.desktop.interface color-scheme "prefer-dark"
gsettings set org.gnome.desktop.interface icon-theme "Adwaita"

# Ghostty is the default terminal (#39). Only write the preference when the
# user has not chosen another terminal already; fristad-default-terminal and
# fristad-install-terminal own this file afterwards.
terminals_list="${XDG_CONFIG_HOME:-$HOME/.config}/xdg-terminals.list"
if [[ ! -e $terminals_list ]]; then
  cat >"$terminals_list" <<'EOF'
# Terminal emulator preference order for xdg-terminal-exec
# The first found and valid terminal will be used
com.mitchellh.ghostty.desktop
EOF
fi

# Render a GTK color sheet from the active theme's colors.toml and import it
# from both GTK config versions. This lives here rather than in a new
# default/themed/*.tpl so the theme-staging classification of generated theme
# files stays exhaustive; the import line has no comment markers so
# fristad-theme-set-glass's own marked import block is added and removed
# without disturbing this one.
colors_file="$HOME/.local/state/fristad/current/theme/colors.toml"
theme_css="$HOME/.local/state/fristad/current/theme/gtk.css"
if [[ -f $colors_file && ! -f $theme_css ]]; then
  declare -A colors=()
  while IFS=$'\t' read -r key value; do
    [[ $key =~ ^[a-z_]+$ && $value =~ ^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$ ]] || continue
    colors[$key]=$value
  done < <(fristad-theme-color --file "$colors_file" --all)

  bg=${colors[background]:-#1e1e2e}
  fg=${colors[foreground]:-#cdd6f4}
  muted=${colors[muted]:-#45475a}
  accent=${colors[accent]:-#89b4fa}
  sel_bg=${colors[selection_background]:-$accent}
  sel_fg=${colors[selection_foreground]:-$bg}

  tmp=$(mktemp "${theme_css}.XXXXXX")
  cat >"$tmp" <<EOF
/* GTK color sheet generated from the active Fristad theme. */
@define-color fristad_background $bg;
@define-color fristad_foreground $fg;
@define-color fristad_muted $muted;
@define-color fristad_accent $accent;

window, popover, menuitem, tooltip, dialog {
  background-color: @fristad_background;
  color: @fristad_foreground;
}

headerbar, toolbar, sidebar, list, treeview, notebook header {
  background-color: @fristad_background;
  color: @fristad_foreground;
}

entry, textview, searchbar, button, switch, slider, scale trough {
  background-color: @fristad_muted;
  color: @fristad_foreground;
  border: 1px solid @fristad_muted;
}

*:selected {
  background-color: $sel_bg;
  color: $sel_fg;
}

button:hover, switch:checked, slider:checked, scale highlight {
  background-color: @fristad_accent;
  color: @fristad_background;
}

scrollbar, scrollbar trough {
  background-color: @fristad_background;
}

scrollbar slider {
  background-color: @fristad_muted;
  min-width: 6px;
  min-height: 6px;
  border-radius: 3px;
}
EOF
  mv -f "$tmp" "$theme_css"
fi

if [[ -f $theme_css ]]; then
  config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
  import_line="@import url(\"file://$theme_css\");"
  for version in 3.0 4.0; do
    dir="$config_home/gtk-$version"
    mkdir -p "$dir"
    file="$dir/gtk.css"
    [[ -f $file ]] || : >"$file"
    if ! grep -qxF "$import_line" "$file"; then
      printf '%s\n' "$import_line" >>"$file"
    fi
  done
fi
