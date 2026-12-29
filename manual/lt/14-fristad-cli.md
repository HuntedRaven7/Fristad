# Fristad CLI

Fristad paprastai valdote sparčiaisiais klavišais ir Fristad meniu (`Super + Space`). Tačiau ją galite valdyti ir per `fristad` CLI. Tai ypač praverčia, kai kartu su jumis prie tinkinimo ar konfigūravimo dirba AI agentas.

CLI turi prieigą prie visų vidinių įrankių, kurie naudojami ir per meniu, ir kitais būdais. Viską, kas prieinama, galite pamatyti terminale paleidę `fristad`.

Atrodo maždaug taip:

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

Diagnostikai `fristad-debug --no-sudo --print` paleiskite tiesiogiai. Ji išveda diagnostiką ir įrašo į `/tmp/fristad-debug.log` neprašydama sudo, taip pat ir diegiant paketus, kai `fristad debug` gali nepavykti su klaida "Unknown Fristad command".

Be to, galite gilintis į kiekvieną grupę:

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

Kiekviena komanda taip pat priima `--help`, nesvarbu, ar klausiate visos grupės (`fristad capture --help`), ar vienos komandos (`fristad capture screenshot --help`).

### Meniu atidarymas iš terminalo

Fristad meniu taip pat galima valdyti skriptais, o tai patogu jūsų pačių klavišų susiejimams. `fristad menu` atidaro jį nuo šaknies, o įvardinę galite iš karto pereiti į bet kurią medžio vietą: `fristad menu summon appearance.theme` nukelia tiesiai į temų pasirinkimą, `fristad menu toggle system` atidaro sistemos meniu ir vėl jį uždaro, jei jis jau atidarytas, o `fristad menu close` jį paslepia.
