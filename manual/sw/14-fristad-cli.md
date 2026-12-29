# Fristad CLI

Fristad kwa kawaida hudhibitiwa kupitia hotkeys na menyu ya Fristad (`Super + Space`). Lakini unaweza pia kuidhibiti kupitia `fristad` CLI. Hii ni muhimu hasa unapokuwa na agent ya AI inayofanya kazi nawe kwenye ubinafsishaji au usanidi.

CLI ina ufikiaji wa zana zote za ndani zinazotumika kupitia menyu na vinginevyo. Unaweza kuona kila kitu kilichopo kwa kuendesha `fristad` kwenye terminal.

Inaonekana kama hivi:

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

Kwa uchunguzi, endesha `fristad-debug --no-sudo --print` moja kwa moja. Huchapisha uchunguzi na kuandika `/tmp/fristad-debug.log` bila kuomba sudo, ikiwa ni pamoja na kwenye usakinishaji wa vifurushi ambapo `fristad debug` inaweza kushindwa na "Unknown Fristad command".

Na unaweza kuchimba zaidi kwenye kila kikundi:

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

Kila amri pia inakubali `--help`, iwe unauliza kikundi kizima (`fristad capture --help`) au amri moja tu (`fristad capture screenshot --help`).

### Kufungua menyu kutoka kwenye terminal

Menyu ya Fristad pia inaweza kuendeshwa kwa script, jambo ambalo ni muhimu kwa keybindings zako mwenyewe. `fristad menu` huifungua kwenye mzizi, na unaweza kuruka moja kwa moja hadi sehemu yoyote ya mti kwa kuitaja: `fristad menu summon appearance.theme` huenda moja kwa moja hadi kwenye kichagua mandhari, `fristad menu toggle system` hufungua menyu ya mfumo na kuifunga tena ikiwa tayari iko wazi, na `fristad menu close` huiweka mbali.
