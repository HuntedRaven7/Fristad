# Fristad CLI

Fristad se sol controlar amb les tecles d'accés ràpid i el menú d'Fristad (`Super + Space`). Però també el pots controlar amb la CLI `fristad`. Això és especialment útil quan tens un agent d'IA treballant amb tu en la personalització o la configuració.

La CLI té accés a totes les eines internes que s'utilitzen tant des del menú com d'altres maneres. Pots veure tot el que hi ha disponible executant `fristad` al terminal.

És més o menys així:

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

Per a diagnòstics, executa `fristad-debug --no-sudo --print` directament. Imprimeix els diagnòstics i escriu `/tmp/fristad-debug.log` sense demanar sudo, també en instal·lacions de paquets on `fristad debug` pot fallar amb "Unknown Fristad command".

I pots aprofundir en cada grup:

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

Cada ordre també accepta `--help`, tant si preguntes per un grup sencer (`fristad capture --help`) com per una sola ordre (`fristad capture screenshot --help`).

### Obrir el menú des del terminal

El menú d'Fristad també es pot controlar amb scripts, cosa que va molt bé per a les teves pròpies assignacions de tecles. `fristad menu` l'obre a l'arrel, i pots saltar directament a qualsevol punt de l'arbre anomenant-lo: `fristad menu summon appearance.theme` va directe al selector de temes, `fristad menu toggle system` obre el menú del sistema i el torna a tancar si ja és obert, i `fristad menu close` el tanca.
