# Fristad CLI

Fristad обикновено се управлява чрез клавишните комбинации и менюто Fristad (`Super + Space`). Но можете да го управлявате и чрез `fristad` CLI. Това е особено полезно, когато AI агент работи заедно с вас по персонализиране или конфигуриране.

CLI има достъп до всички вътрешни инструменти, които се използват както чрез менюто, така и по други начини. Можете да видите всичко налично, като изпълните `fristad` в терминала.

Изглежда приблизително така:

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

За диагностика изпълнете директно `fristad-debug --no-sudo --print`. То отпечатва диагностика и записва `/tmp/fristad-debug.log`, без да изисква sudo, включително при инсталации на пакети, при които `fristad debug` може да се провали с "Unknown Fristad command".

И можете да навлезете по-дълбоко във всяка група:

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

Всяка команда приема и `--help`, независимо дали питате цяла група (`fristad capture --help`) или отделна команда (`fristad capture screenshot --help`).

### Отваряне на менюто от терминала

Менюто Fristad също може да се управлява чрез скриптове, което е удобно за собствените ви клавишни комбинации. `fristad menu` го отваря в основата, а можете да преминете директно към всяка точка от дървото, като я назовете: `fristad menu summon appearance.theme` отива направо към избора на тема, `fristad menu toggle system` отваря системното меню и го затваря отново, ако вече е отворено, а `fristad menu close` го прибира.
