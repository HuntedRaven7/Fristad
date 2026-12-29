# Fristad CLI

Fristada ohjataan yleensä pikanäppäimillä ja Fristad-valikolla (`Super + Space`). Mutta sitä voi ohjata myös `fristad` CLI:n kautta. Tämä on erityisen kätevää, kun annat tekoälyagentin työskennellä kanssasi räätälöinnin tai määrityksen parissa.

CLI:llä on pääsy kaikkiin sisäisiin työkaluihin, joita käytetään sekä valikon kautta että muuten. Näet kaiken tarjolla olevan suorittamalla `fristad` terminaalissa.

Se näyttää suunnilleen tältä:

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

Diagnostiikkaa varten suorita suoraan `fristad-debug --no-sudo --print`. Se tulostaa diagnostiikan ja kirjoittaa tiedostoon `/tmp/fristad-debug.log` kysymättä sudoa, myös pakettien asennuksissa, joissa `fristad debug` voi epäonnistua viestillä "Unknown Fristad command".

Ja jokaiseen ryhmään voi sukeltaa syvemmälle:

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

Jokainen komento ottaa myös `--help`-valitsimen, kysyitpä sitä koko ryhmältä (`fristad capture --help`) tai yksittäiseltä komennolta (`fristad capture screenshot --help`).

### Valikon avaaminen terminaalista

Fristad-valikko on myös skriptattavissa, mikä on kätevää omia näppäinsidoksiasi varten. `fristad menu` avaa sen juuresta, ja voit hypätä suoraan mihin tahansa puun kohtaan nimeämällä sen: `fristad menu summon appearance.theme` siirtyy suoraan teemanvalitsimeen, `fristad menu toggle system` avaa järjestelmävalikon ja sulkee sen uudelleen, jos se on jo auki, ja `fristad menu close` sulkee sen pois näkyvistä.
