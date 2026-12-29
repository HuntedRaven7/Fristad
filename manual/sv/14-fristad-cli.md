# Fristad CLI

Fristad styrs vanligtvis via kortkommandon och Fristad-menyn (`Super + Space`). Men du kan också styra det via `fristad` CLI. Det är särskilt användbart när du låter en AI-agent arbeta med dig med anpassning eller konfiguration.

CLI:t har tillgång till alla interna verktyg som används både via menyn och på andra sätt. Du kan se allt som är tillgängligt genom att köra `fristad` i terminalen.

Det ser ut ungefär så här:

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

För diagnostik, kör `fristad-debug --no-sudo --print` direkt. Den skriver ut diagnostik och skriver `/tmp/fristad-debug.log` utan att fråga efter sudo, även på paketinstallationer där `fristad debug` kan misslyckas med "Unknown Fristad command".

Och du kan fördjupa dig i varje grupp:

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

Varje kommando tar också `--help`, oavsett om du frågar om en hel grupp (`fristad capture --help`) eller ett enskilt kommando (`fristad capture screenshot --help`).

### Öppna menyn från terminalen

Fristad-menyn kan också skriptas, vilket är praktiskt för dina egna tangentbindningar. `fristad menu` öppnar den vid roten, och du kan hoppa direkt till valfri punkt i trädet genom att namnge den: `fristad menu summon appearance.theme` går direkt till temaväljaren, `fristad menu toggle system` öppnar systemmenyn och stänger den igen om den redan är öppen, och `fristad menu close` stänger den.
