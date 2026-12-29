# Fristad CLI

Az Fristad általában gyorsbillentyűkkel és az Fristad menüvel (`Super + Space`) vezérelhető. De az `fristad` CLI-n keresztül is vezérelheted. Ez különösen hasznos, ha egy AI agent dolgozik veled a testreszabáson vagy a konfiguráción.

A CLI hozzáfér minden belső eszközhöz, amelyet a menün keresztül és egyéb módon is használnak. Minden elérhető lehetőséget megnézhetsz, ha lefuttatod az `fristad` parancsot a terminálban.

Valahogy így néz ki:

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

Diagnosztikához futtasd közvetlenül az `fristad-debug --no-sudo --print` parancsot. Kiírja a diagnosztikát, és sudo kérése nélkül beírja a `/tmp/fristad-debug.log` fájlba, olyan csomagtelepítéseknél is, ahol az `fristad debug` az "Unknown Fristad command" hibával meghiúsulhat.

És minden csoportot részletesebben is megnézhetsz:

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

Minden parancs elfogadja a `--help` kapcsolót is, akár egy egész csoportról (`fristad capture --help`), akár egyetlen parancsról (`fristad capture screenshot --help`) kérdezel.

### A menü megnyitása a terminálból

Az Fristad menü szkriptelhető is, ami jól jön a saját billentyűparancsaidhoz. Az `fristad menu` a gyökérnél nyitja meg, és a fa bármely pontjára közvetlenül odaugorhatsz, ha megnevezed: az `fristad menu summon appearance.theme` egyenesen a témaválasztóhoz visz, az `fristad menu toggle system` megnyitja a rendszermenüt, és újra bezárja, ha már nyitva van, az `fristad menu close` pedig eltünteti.
