# Fristad CLI

Karaniwang kinokontrol ang Fristad sa pamamagitan ng mga hotkey at ng Fristad menu (`Super + Space`). Ngunit maaari mo rin itong kontrolin sa pamamagitan ng `fristad` CLI. Lalo itong kapaki-pakinabang kapag may AI agent kang katrabaho sa customization o configuration.

May access ang CLI sa lahat ng internal tooling na ginagamit kapwa sa pamamagitan ng menu at sa iba pang paraan. Makikita mo ang lahat ng available sa pamamagitan ng pagpapatakbo ng `fristad` sa terminal.

Mukhang ganito ito:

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
  branch         Fristad git branch management
  branding       About and screensaver branding
  brightness     Display and keyboard brightness
  capture        Screenshots and screen recording
  channel        Fristad release channel management
  clipboard      Clipboard helpers
  cmd            Command and shortcut helpers
  config         System configuration helpers
  ...
```

Para sa diagnostics, patakbuhin nang direkta ang `fristad-debug --no-sudo --print`. Nagpi-print ito ng diagnostics at nagsusulat ng `/tmp/fristad-debug.log` nang hindi humihingi ng sudo, kabilang na sa mga package install kung saan maaaring mabigo ang `fristad debug` na may "Unknown Fristad command".

At maaari kang sumisid nang mas malalim sa bawat group:

```
~ ❯ fristad capture
Capture commands — Screenshots and screen recording:
  fristad capture qr                                                                                                                                                                                                       Decode a QR code from a screenshot region
  fristad capture screenrecording [--fullscreen] [--with-desktop-audio] [--with-microphone-audio] [--with-webcam] [--webcam-device=<device>] [--webcam-size=<small|medium|large>] [--resolution=<size>] [--stop-recording] [--status]  Start or stop screen recording
  fristad capture screenrecording with webcam                                                                                                                                                                              Pick a webcam and start a screen recording with it
  fristad capture screenshot [smart|region|windows|fullscreen|scroll] [copy|save]                                                                                                                                          Take a screenshot
  fristad capture text                                                                                                                                                                                                     Extract text from a screenshot region with OCR
  fristad capture webcam resize <smaller|larger|reset|small|medium|large>                                                                                                                                                  Resize the active webcam recording overlay
```

Tumatanggap din ng `--help` ang bawat command, tanungin mo man ang isang buong group (`fristad capture --help`) o isang command lang (`fristad capture screenshot --help`).

### Pagbubukas ng menu mula sa terminal

Scriptable rin ang Fristad menu, na kapaki-pakinabang para sa sarili mong mga keybinding. Binubuksan ito ng `fristad menu` sa root, at maaari kang dumiretso sa anumang punto sa tree sa pamamagitan ng pagbanggit dito: dumidiretso ang `fristad menu summon appearance.theme` sa theme picker, binubuksan ng `fristad menu toggle system` ang system menu at isinasara itong muli kung nakabukas na ito, at itinatabi ito ng `fristad menu close`.
