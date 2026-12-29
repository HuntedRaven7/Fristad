# Fristad CLI

Fristad is usually controlled through the hotkeys and the Fristad menu (`Super + Space`). But you can also control it through the `fristad` CLI. This is particularly helpful when you're having an AI agent work with you on customization or configuration.

The CLI has access to all the internal tooling that is used both via the menu and otherwise. You can see everything that's available by running `fristad` in the terminal.

It looks something like this:

```
~ ❯ fristad
Fristad command center

Usage:
  fristad <command> [args...]
  fristad commands [--all] [--json] [--check]
  fristad <group> --help
  fristad <group> <command> --help

Common commands:
  fristad update              Update Fristad and system packages
  fristad theme list          List available themes
  fristad theme set <name>    Apply a theme
  fristad font list           List available fonts
  fristad screenshot          Take a screenshot
  fristad-debug               Print debugging information

Groups:
  agent          AI coding agents, their usage, and subscription accounts
  ascii          Text drawn as ASCII art
  audio          Audio input and output controls
  bar            Fristad shell bar layout and settings
  battery        Battery status helpers
  bluetooth      Bluetooth device controls
  boot           Boot loader, boot images and snapshot boot entries
  branding       About and screensaver branding
  brightness     Display and keyboard brightness
  camera         Webcam relay and image tuning
  capture        Screenshots and screen recording
  channel        Fristad release channel management
  cmd            Command and shortcut helpers
  crash          Crash notification controls
  ...
```

For diagnostics, run `fristad-debug --no-sudo --print` directly. It prints diagnostics and writes `/tmp/fristad-debug.log` without prompting for sudo, including on package installs where `fristad debug` can fail with "Unknown Fristad command".

And you can dive deeper on every group:

```
~ ❯ fristad capture
Capture commands — Screenshots and screen recording:
  fristad capture color                                                                                                                                                                                                    Pick a color from the screen and copy it to the clipboard
  fristad capture qr                                                                                                                                                                                                       Decode a QR code from a screenshot region
  fristad capture screenrecording [--fullscreen] [--with-desktop-audio] [--with-microphone-audio] [--with-webcam] [--webcam-device=<device>] [--webcam-size=<small|medium|large>] [--resolution=<size>] [--stop-recording] [--status]  Start or stop screen recording
  fristad capture screenrecording with webcam                                                                                                                                                                              Pick a webcam and start a screen recording with it
  fristad capture screenshot [smart|region|windows|fullscreen|scroll] [copy|save]                                                                                                                                          Take a screenshot
  fristad capture text                                                                                                                                                                                                     Extract text from a screenshot region with OCR
  fristad capture webcam resize <smaller|larger|reset|small|medium|large>                                                                                                                                                  Resize the active webcam recording overlay
```

Every command takes `--help` too, whether you ask a whole group (`fristad capture --help`) or a single command (`fristad capture screenshot --help`).

### Opening the menu from the terminal

The Fristad menu is scriptable as well, which is handy for your own keybindings. `fristad menu` opens it at the root, and you can jump straight to any point in the tree by naming it: `fristad menu summon appearance.theme` goes right to the theme picker, `fristad menu toggle system` opens the system menu and closes it again if it's already up, and `fristad menu close` puts it away.
