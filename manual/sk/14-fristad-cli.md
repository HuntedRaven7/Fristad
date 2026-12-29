# Fristad CLI

Fristad sa zvyčajne ovláda pomocou klávesových skratiek a menu Fristad (`Super + Space`). Môžete ho však ovládať aj cez CLI `fristad`. To je obzvlášť užitočné, keď s vami na prispôsobení alebo konfigurácii spolupracuje AI agent.

CLI má prístup ku všetkým interným nástrojom, ktoré sa používajú cez menu aj inak. Všetko, čo je k dispozícii, si môžete pozrieť spustením `fristad` v termináli.

Vyzerá to približne takto:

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

Na diagnostiku spustite priamo `fristad-debug --no-sudo --print`. Vypíše diagnostiku a zapíše `/tmp/fristad-debug.log` bez výzvy na sudo, a to aj pri inštaláciách balíkov, kde `fristad debug` môže zlyhať s hlásením "Unknown Fristad command".

A do každej skupiny sa môžete ponoriť hlbšie:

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

Každý príkaz podporuje aj `--help`, či už sa pýtate celej skupiny (`fristad capture --help`), alebo jedného príkazu (`fristad capture screenshot --help`).

### Otvorenie menu z terminálu

Menu Fristad sa dá aj skriptovať, čo sa hodí pre vaše vlastné klávesové skratky. `fristad menu` ho otvorí na najvyššej úrovni a zadaním názvu môžete skočiť priamo na ľubovoľný bod v strome: `fristad menu summon appearance.theme` prejde rovno na výber témy, `fristad menu toggle system` otvorí systémové menu a znova ho zatvorí, ak už je otvorené, a `fristad menu close` ho skryje.
