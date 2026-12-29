# Fristad CLI

Fristad biasanya dikawal melalui kekunci pintas dan menu Fristad (`Super + Space`). Tetapi anda juga boleh mengawalnya melalui CLI `fristad`. Ini amat berguna apabila anda membiarkan ejen AI bekerjasama dengan anda dalam penyesuaian atau konfigurasi.

CLI ini mempunyai akses kepada semua perkakas dalaman yang digunakan melalui menu dan juga sebaliknya. Anda boleh melihat semua yang tersedia dengan menjalankan `fristad` di terminal.

Rupanya lebih kurang seperti ini:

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

Untuk diagnostik, jalankan `fristad-debug --no-sudo --print` secara terus. Ia mencetak diagnostik dan menulis `/tmp/fristad-debug.log` tanpa meminta sudo, termasuk pada pemasangan pakej di mana `fristad debug` boleh gagal dengan "Unknown Fristad command".

Dan anda boleh mendalami setiap kumpulan:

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

Setiap arahan juga menerima `--help`, sama ada anda bertanya kepada keseluruhan kumpulan (`fristad capture --help`) atau satu arahan sahaja (`fristad capture screenshot --help`).

### Membuka menu dari terminal

Menu Fristad juga boleh diskrip, yang berguna untuk ikatan kekunci anda sendiri. `fristad menu` membukanya di peringkat akar, dan anda boleh terus melompat ke mana-mana titik dalam pepohon dengan menamakannya: `fristad menu summon appearance.theme` terus pergi ke pemilih tema, `fristad menu toggle system` membuka menu sistem dan menutupnya semula jika ia sudah terbuka, dan `fristad menu close` menutupnya.
