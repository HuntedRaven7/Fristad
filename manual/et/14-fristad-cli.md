# Fristad CLI

Fristadt juhitakse tavaliselt kiirklahvide ja Fristad menüü (`Super + Space`) kaudu. Aga seda saab juhtida ka `fristad` CLI kaudu. See on eriti abiks siis, kui lased AI agendil endaga koos kohandusi või seadistusi teha.

CLI-l on juurdepääs kõigile sisemistele tööriistadele, mida kasutatakse nii menüü kaudu kui ka muul viisil. Kõike saadaolevat näed, kui käivitad terminalis `fristad`.

See näeb välja umbes nii:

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

Diagnostika jaoks käivita otse `fristad-debug --no-sudo --print`. See prindib diagnostika ja kirjutab `/tmp/fristad-debug.log` ilma sudo parooli küsimata, ka pakettide installide puhul, kus `fristad debug` võib nurjuda veaga "Unknown Fristad command".

Ja iga rühma saad lähemalt uurida:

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

Iga käsk võtab ka `--help`, olgu selleks terve rühm (`fristad capture --help`) või üksikkäsk (`fristad capture screenshot --help`).

### Menüü avamine terminalist

Fristad menüü on samuti skriptitav, mis on mugav oma kiirklahvide jaoks. `fristad menu` avab selle juurest ja sa saad hüpata otse ükskõik millisesse puu punkti, nimetades selle: `fristad menu summon appearance.theme` läheb otse teemavalijasse, `fristad menu toggle system` avab süsteemimenüü ja sulgeb selle uuesti, kui see on juba lahti, ning `fristad menu close` paneb selle ära.
