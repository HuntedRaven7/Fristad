# Fristad CLI

Fristad се обично контролише помоћу пречица на тастатури и Fristad менија (`Super + Space`). Али њиме можете управљати и преко `fristad` CLI-ја. Ово је посебно корисно када са вама на прилагођавању или конфигурисању ради неки AI агент.

CLI има приступ свим интерним алатима који се користе и преко менија и на друге начине. Све што је доступно можете видети покретањем команде `fristad` у терминалу.

Изгледа отприлике овако:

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

За дијагностику, покрените директно `fristad-debug --no-sudo --print`. Исписује дијагностику и уписује `/tmp/fristad-debug.log` без тражења sudo лозинке, укључујући и при инсталацији пакета где `fristad debug` може да закаже са „Unknown Fristad command“.

А сваку групу можете истражити дубље:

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

Свака команда прихвата и `--help`, било да питате целу групу (`fristad capture --help`) или једну команду (`fristad capture screenshot --help`).

### Отварање менија из терминала

Fristad мени се такође може покретати из скрипти, што је згодно за ваше сопствене пречице на тастатури. `fristad menu` га отвара на корену, а можете скочити директно на било коју тачку у стаблу тако што је именујете: `fristad menu summon appearance.theme` води право на избор теме, `fristad menu toggle system` отвара системски мени и поново га затвара ако је већ отворен, а `fristad menu close` га склања.
