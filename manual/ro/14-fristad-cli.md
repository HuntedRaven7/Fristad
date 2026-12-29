# Fristad CLI

Fristad este de obicei controlat prin tastele rapide și prin meniul Fristad (`Super + Space`). Dar îl poți controla și prin interfața de linie de comandă `fristad`. Acest lucru este deosebit de util atunci când ai un agent AI care lucrează cu tine la personalizare sau configurare.

Interfața de linie de comandă are acces la toate instrumentele interne folosite atât prin meniu, cât și în alte moduri. Poți vedea tot ce este disponibil rulând `fristad` în terminal.

Arată cam așa:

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

Pentru diagnosticare, rulează direct `fristad-debug --no-sudo --print`. Acesta afișează informațiile de diagnosticare și scrie `/tmp/fristad-debug.log` fără să ceară sudo, inclusiv în cazul instalărilor din pachete unde `fristad debug` poate eșua cu "Unknown Fristad command".

Și poți aprofunda fiecare grup:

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

Fiecare comandă acceptă și `--help`, fie că întrebi despre un grup întreg (`fristad capture --help`), fie despre o singură comandă (`fristad capture screenshot --help`).

### Deschiderea meniului din terminal

Meniul Fristad poate fi folosit și în scripturi, ceea ce este util pentru propriile tale combinații de taste. `fristad menu` îl deschide la rădăcină și poți sări direct la orice punct din arbore numindu-l: `fristad menu summon appearance.theme` te duce direct la selectorul de teme, `fristad menu toggle system` deschide meniul de sistem și îl închide din nou dacă este deja deschis, iar `fristad menu close` îl pune deoparte.
