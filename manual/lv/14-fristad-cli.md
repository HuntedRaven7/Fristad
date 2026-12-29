# Fristad CLI

Fristad parasti kontrolē ar karstajiem taustiņiem un Fristad izvēlni (`Super + Space`). Bet to var kontrolēt arī ar `fristad` CLI. Tas ir īpaši noderīgi, kad kopā ar tevi pie pielāgošanas vai konfigurēšanas strādā AI aģents.

CLI ir piekļuve visiem iekšējiem rīkiem, ko izmanto gan caur izvēlni, gan citādi. Visu pieejamo vari apskatīt, terminālī palaižot `fristad`.

Tas izskatās aptuveni šādi:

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

Diagnostikai palaid `fristad-debug --no-sudo --print` tieši. Tas izdrukā diagnostiku un ieraksta `/tmp/fristad-debug.log`, neprasot sudo, tostarp pakotņu instalēšanas gadījumos, kur `fristad debug` var neizdoties ar "Unknown Fristad command".

Un katrā grupā vari iedziļināties sīkāk:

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

Katrai komandai ir arī `--help`, neatkarīgi no tā, vai jautā visai grupai (`fristad capture --help`) vai vienai komandai (`fristad capture screenshot --help`).

### Izvēlnes atvēršana no termināļa

Fristad izvēlni var arī skriptot, kas noder taviem paša taustiņu saīsinājumiem. `fristad menu` to atver saknē, un vari pāriet tieši uz jebkuru vietu kokā, to nosaucot: `fristad menu summon appearance.theme` aizved tieši uz motīvu atlasītāju, `fristad menu toggle system` atver sistēmas izvēlni un aizver to atkal, ja tā jau ir atvērta, un `fristad menu close` to aizver.
