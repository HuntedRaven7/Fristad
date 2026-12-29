# Fristad CLI

Fristad se obično kontrolira putem tipkovničkih prečaca i Fristad izbornika (`Super + Space`). Ali njime možete upravljati i putem `fristad` CLI-ja. To je posebno korisno kada s AI agentom radite na prilagodbi ili konfiguraciji.

CLI ima pristup svim internim alatima koji se koriste i putem izbornika i na druge načine. Sve što je dostupno možete vidjeti pokretanjem `fristad` u terminalu.

Izgleda otprilike ovako:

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

Za dijagnostiku izravno pokrenite `fristad-debug --no-sudo --print`. Ispisuje dijagnostiku i zapisuje `/tmp/fristad-debug.log` bez traženja sudo ovlaštenja, uključujući i kod instalacija paketa kod kojih `fristad debug` može zatajiti s porukom "Unknown Fristad command".

A možete i dublje zaroniti u svaku skupinu:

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

Svaka naredba također prihvaća `--help`, bilo da pitate cijelu skupinu (`fristad capture --help`) ili jednu naredbu (`fristad capture screenshot --help`).

### Otvaranje izbornika iz terminala

Fristad izbornik moguće je i skriptirati, što je zgodno za vaše vlastite tipkovničke prečace. `fristad menu` otvara ga u korijenu, a možete i skočiti izravno na bilo koju točku u stablu navođenjem njezina naziva: `fristad menu summon appearance.theme` ide izravno na birač tema, `fristad menu toggle system` otvara izbornik sustava i ponovno ga zatvara ako je već otvoren, a `fristad menu close` ga sklanja.
