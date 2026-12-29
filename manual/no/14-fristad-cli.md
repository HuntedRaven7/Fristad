# Fristad CLI

Fristad styres vanligvis med hurtigtastene og Fristad-menyen (`Super + Space`). Men du kan også styre det med `fristad` CLI-en. Dette er spesielt nyttig når du lar en AI-agent jobbe med deg med tilpasning eller konfigurasjon.

CLI-en har tilgang til alle de interne verktøyene som brukes både via menyen og ellers. Du kan se alt som er tilgjengelig ved å kjøre `fristad` i terminalen.

Det ser omtrent slik ut:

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

For diagnostikk kjører du `fristad-debug --no-sudo --print` direkte. Den skriver ut diagnostikk og skriver `/tmp/fristad-debug.log` uten å be om sudo, også på pakkeinstallasjoner der `fristad debug` kan feile med "Unknown Fristad command".

Og du kan grave dypere i hver eneste gruppe:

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

Alle kommandoer tar også `--help`, enten du spør om en hel gruppe (`fristad capture --help`) eller en enkeltkommando (`fristad capture screenshot --help`).

### Åpne menyen fra terminalen

Fristad-menyen kan også skriptes, noe som er hendig for dine egne tastebindinger. `fristad menu` åpner den på rotnivå, og du kan hoppe rett til ethvert punkt i treet ved å navngi det: `fristad menu summon appearance.theme` går rett til temavelgeren, `fristad menu toggle system` åpner systemmenyen og lukker den igjen hvis den allerede er oppe, og `fristad menu close` legger den bort.
