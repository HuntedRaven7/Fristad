# Fristad CLI

Fristad biasanya dikendalikan lewat hotkey dan menu Fristad (`Super + Space`). Tapi kamu juga bisa mengendalikannya lewat CLI `fristad`. Ini sangat membantu saat kamu meminta agent AI bekerja bersamamu dalam kustomisasi atau konfigurasi.

CLI ini punya akses ke semua perkakas internal yang digunakan baik lewat menu maupun cara lain. Kamu bisa melihat semua yang tersedia dengan menjalankan `fristad` di terminal.

Tampilannya kurang lebih seperti ini:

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

Untuk diagnostik, jalankan `fristad-debug --no-sudo --print` secara langsung. Perintah ini mencetak diagnostik dan menulis `/tmp/fristad-debug.log` tanpa meminta sudo, termasuk pada instalasi paket di mana `fristad debug` bisa gagal dengan "Unknown Fristad command".

Dan kamu bisa menyelami setiap grup lebih dalam:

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

Setiap perintah juga menerima `--help`, baik saat kamu menanyakan satu grup utuh (`fristad capture --help`) maupun satu perintah tunggal (`fristad capture screenshot --help`).

### Membuka menu dari terminal

Menu Fristad juga bisa diskrip, yang berguna untuk keybinding kamu sendiri. `fristad menu` membukanya di root, dan kamu bisa langsung melompat ke titik mana pun dalam pohonnya dengan menyebut namanya: `fristad menu summon appearance.theme` langsung menuju ke pemilih tema, `fristad menu toggle system` membuka menu sistem dan menutupnya lagi jika sudah terbuka, dan `fristad menu close` menyingkirkannya.
