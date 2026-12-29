# Fristad CLI

Обычно Fristad управляют с помощью горячих клавиш и меню Fristad (`Super + Space`). Но управлять им можно и через CLI `fristad`. Это особенно полезно, когда ИИ-агент помогает вам с кастомизацией или настройкой.

У CLI есть доступ ко всем внутренним инструментам, которые используются как через меню, так и в других местах. Всё доступное можно посмотреть, выполнив `fristad` в терминале.

Выглядит это примерно так:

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

Для диагностики запускайте `fristad-debug --no-sudo --print` напрямую. Он выводит диагностику и записывает `/tmp/fristad-debug.log`, не запрашивая sudo, в том числе при установке пакетов, где `fristad debug` может завершиться ошибкой "Unknown Fristad command".

И можно углубиться в каждую группу:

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

У каждой команды есть и `--help` — будь то для всей группы (`fristad capture --help`) или для отдельной команды (`fristad capture screenshot --help`).

### Открытие меню из терминала

Меню Fristad тоже можно скриптовать, что удобно для собственных сочетаний клавиш. `fristad menu` открывает его в корне, а назвав нужный пункт, можно сразу перейти к любому месту в дереве: `fristad menu summon appearance.theme` сразу открывает выбор темы, `fristad menu toggle system` открывает системное меню и снова закрывает его, если оно уже открыто, а `fristad menu close` его убирает.
