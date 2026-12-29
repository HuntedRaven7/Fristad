# Fristad CLI

Fristad зазвичай керують за допомогою гарячих клавіш і меню Fristad (`Super + Space`). Але ви також можете керувати нею через CLI `fristad`. Це особливо корисно, коли агент ШІ працює з вами над налаштуванням або конфігурацією.

CLI має доступ до всіх внутрішніх інструментів, які використовуються як через меню, так і в інший спосіб. Ви можете побачити все доступне, запустивши `fristad` в терміналі.

Виглядає це приблизно так:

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

Для діагностики запускайте `fristad-debug --no-sudo --print` напряму. Він виводить діагностику й записує `/tmp/fristad-debug.log`, не запитуючи sudo, зокрема під час встановлення пакунків, коли `fristad debug` може завершитися з помилкою "Unknown Fristad command".

І ви можете глибше зануритися в кожну групу:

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

Кожна команда також приймає `--help`, незалежно від того, запитуєте ви цілу групу (`fristad capture --help`) чи окрему команду (`fristad capture screenshot --help`).

### Відкриття меню з термінала

Меню Fristad також можна викликати зі скриптів, що зручно для ваших власних прив’язок клавіш. `fristad menu` відкриває його в корені, і ви можете одразу перейти до будь-якої точки дерева, назвавши її: `fristad menu summon appearance.theme` одразу переходить до вибору теми, `fristad menu toggle system` відкриває системне меню й знову закриває його, якщо воно вже відкрите, а `fristad menu close` прибирає його.
