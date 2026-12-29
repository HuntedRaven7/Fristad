# Apps: Defaults, Launchers, and Installing

Read this before changing which app opens something, adding a web app or TUI launcher, or installing or removing software.

## Default Applications

| Role | Default | Change it with |
|------|---------|----------------|
| Terminal | foot | `fristad default terminal <alacritty\|foot\|ghostty\|kitty>` |
| Browser | Google Chrome (Flatpak) | `fristad default browser <chrome\|brave\|brave-origin\|edge\|firefox\|zen\|ladybird>` |
| Editor (GUI and `$EDITOR`) | Neovim | `fristad default editor <code\|cursor\|zed\|sublime_text\|helix\|vim\|emacs\|nvim>` |
| Dictation | Superwhisper | `fristad default dictation <superwhisper\|voxtype\|hex>` |
| Coding agent | chosen at first use | `fristad default agent <claude\|codex\|opencode\|pi\|...>` |
| Files | GTK file chooser / user's pick | `xdg-mime default <app>.desktop inode/directory`, and rebind Super+Shift+F if you bind one |
| Images, video, music | mpv | `xdg-mime default <app>.desktop <mimetype>` |
| PDF | Papers | `xdg-mime default <app>.desktop application/pdf` |
| Markdown | Default editor | `xdg-mime default fristad-launch-editor.desktop text/markdown` |
| Screenshots | Gradia (Flatpak) | `fristad screenshot` |
| Chat | Discord (Flatpak) | `flatpak run com.discordapp.Discord` |

Each `fristad default` command prints the current choice when run without an argument, and the same choices are in the menu under Setup > Defaults. `fristad install terminal <name>` installs a terminal and switches to it; `fristad install browser <name>` only installs, so change the browser with `fristad default browser <name>`, which installs a missing one first. The terminal is reached through `xdg-terminal-exec` (`$TERMINAL`), and every editor through `fristad-launch-editor` (`$EDITOR`), so bindings and scripts that use those follow the choice.

`xdg-mime default` writes `~/.config/mimeapps.list`, which overrides Fristad's defaults in `/usr/share/applications/mimeapps.list`. Leave `~/.config/hyprland-mimeapps.list` alone: it routes web links through `fristad-browser.desktop`, which opens them in whichever browser is the default.

Chrome, Gradia and Discord are installed from Flathub on first boot by `install/user/first-run/flatpak-preinstalls.sh`. Fristad also ships Obsidian, LibreOffice, Pinta, LocalSend, btop (Activity), and mpv. `fristad menu keybindings --print` shows which of them have hotkeys.

## Web Apps and TUIs

A web app opens a site in its own browser window with its own launcher entry; a TUI launcher opens a terminal program in its own window. Both write a `.desktop` file to `~/.local/share/applications/`, so they show in the app launcher:

```bash
fristad webapp install "YouTube" https://youtube.com https://cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/png/youtube.png
fristad webapp remove YouTube
fristad tui install "Disk Usage" "dust" float <icon-url-or-name>   # window style: float or tile
fristad tui remove "Disk Usage"
```

Run either without arguments for an interactive prompt. To put one on a key, use the `{ webapp = ... }` or `{ tui = ... }` binding forms in [`hyprland.md`](hyprland.md).

## Installing and Removing Software

```bash
fristad pkg add <pkg...>          # From the Arch and Fristad repos
fristad pkg aur add <pkg...>      # From the AUR
fristad pkg drop <pkg...>         # Remove packages
fristad pkg install / pkg remove  # Fuzzy pickers for browsing what to add or remove
```

Curated installers set an app up the Fristad way (theme, defaults, launcher), and most have a matching `fristad remove ...`:

```bash
fristad install browser firefox
fristad install editor vscode          # Also helix, zed, emacs
fristad install dev-env ruby           # node, python, go, rust, elixir, ... (via mise)
fristad install service tailscale      # Also 1password, dropbox, signal, nordvpn, sunshine, ...
fristad install gaming steam           # Also epic, lutris, heroic, retroarch, geforce-now, xbox-cloud, ...
fristad install docker dbs             # A database in Docker
fristad remove preinstalls             # Drop the preinstalled web apps, TUIs and apps, with their hotkeys
fristad install preinstalls            # Bring them back
```

`fristad install --help` and `fristad remove --help` list them all; the menu's Install and Remove sections hold the same.
