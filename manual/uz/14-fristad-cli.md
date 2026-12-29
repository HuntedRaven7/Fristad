# Fristad CLI

Fristad odatda tezkor tugmalar va Fristad menyusi (`Super + Space`) orqali boshqariladi. Lekin uni `fristad` CLI orqali ham boshqarishingiz mumkin. Bu, ayniqsa, moslashtirish yoki konfiguratsiya ustida AI agent bilan birga ishlayotganingizda juda qo'l keladi.

CLI menyu orqali ham, boshqa yo'llar bilan ham ishlatiladigan barcha ichki vositalarga kira oladi. Mavjud hamma narsani terminalda `fristad` ni ishga tushirib ko'rishingiz mumkin.

U taxminan shunday ko'rinadi:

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

Diagnostika uchun to'g'ridan-to'g'ri `fristad-debug --no-sudo --print` ni ishga tushiring. U sudo so'ramasdan diagnostikani chop etadi va `/tmp/fristad-debug.log` ga yozadi, jumladan `fristad debug` "Unknown Fristad command" xatosi bilan muvaffaqiyatsiz bo'lishi mumkin bo'lgan paket o'rnatishlarida ham.

Va har bir guruhga chuqurroq kirishingiz ham mumkin:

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

Har bir buyruq `--help` ni ham qabul qiladi, xoh butun guruhni so'rang (`fristad capture --help`), xoh bitta buyruqni (`fristad capture screenshot --help`).

### Menyuni terminaldan ochish

Fristad menyusini skript orqali ham boshqarish mumkin, bu o'zingizning tugma birikmalaringiz uchun qulay. `fristad menu` uni ildizdan ochadi, nomini aytish orqali esa daraxtning istalgan nuqtasiga to'g'ridan-to'g'ri sakrashingiz mumkin: `fristad menu summon appearance.theme` to'g'ridan-to'g'ri mavzu tanlagichga o'tadi, `fristad menu toggle system` tizim menyusini ochadi va agar u allaqachon ochiq bo'lsa, uni yana yopadi, `fristad menu close` esa uni yopib qo'yadi.
