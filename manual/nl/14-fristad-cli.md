# Fristad CLI

Fristad wordt meestal bediend via de sneltoetsen en het Fristad-menu (`Super + Space`). Maar je kunt het ook bedienen via de `fristad` CLI. Dit is vooral handig wanneer je een AI-agent met je laat meewerken aan aanpassingen of configuratie.

De CLI heeft toegang tot alle interne tooling die zowel via het menu als anderszins wordt gebruikt. Je kunt alles wat beschikbaar is zien door `fristad` in de terminal uit te voeren.

Het ziet er ongeveer zo uit:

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

Voor diagnostiek voer je `fristad-debug --no-sudo --print` rechtstreeks uit. Het print diagnostische gegevens en schrijft `/tmp/fristad-debug.log` zonder om sudo te vragen, ook bij pakketinstallaties waarbij `fristad debug` kan falen met "Unknown Fristad command".

En je kunt dieper in elke groep duiken:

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

Elke opdracht accepteert ook `--help`, of je nu een hele groep vraagt (`fristad capture --help`) of een enkele opdracht (`fristad capture screenshot --help`).

### Het menu openen vanuit de terminal

Het Fristad-menu is ook scriptbaar, wat handig is voor je eigen sneltoetsen. `fristad menu` opent het bij de root, en je kunt rechtstreeks naar elk punt in de boom springen door het te benoemen: `fristad menu summon appearance.theme` gaat direct naar de themakiezer, `fristad menu toggle system` opent het systeemmenu en sluit het weer als het al openstaat, en `fristad menu close` sluit het.
