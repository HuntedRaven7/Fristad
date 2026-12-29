# Fristad CLI

Fristad styres normalt via genvejstasterne og Fristad-menuen (`Super + Space`). Men du kan også styre det via `fristad` CLI'en. Det er især nyttigt, når du har en AI-agent til at arbejde sammen med dig om tilpasning eller konfiguration.

CLI'en har adgang til alle de interne værktøjer, der bruges både via menuen og på anden vis. Du kan se alt, hvad der er tilgængeligt, ved at køre `fristad` i terminalen.

Det ser nogenlunde sådan her ud:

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

Til diagnostik skal du køre `fristad-debug --no-sudo --print` direkte. Den udskriver diagnostik og skriver `/tmp/fristad-debug.log` uden at bede om sudo, også ved pakkeinstallationer, hvor `fristad debug` kan fejle med "Unknown Fristad command".

Og du kan dykke dybere ned i hver gruppe:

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

Hver kommando tager også `--help`, uanset om du spørger en hel gruppe (`fristad capture --help`) eller en enkelt kommando (`fristad capture screenshot --help`).

### Åbning af menuen fra terminalen

Fristad-menuen kan også scriptes, hvilket er praktisk til dine egne tastebindinger. `fristad menu` åbner den ved roden, og du kan springe direkte til ethvert punkt i træet ved at navngive det: `fristad menu summon appearance.theme` går direkte til temavælgeren, `fristad menu toggle system` åbner systemmenuen og lukker den igen, hvis den allerede er oppe, og `fristad menu close` lukker den væk.
