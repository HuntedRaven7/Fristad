# Fristad CLI

Fristad ko aam tor par hotkeys aur Fristad menu (`Super + Space`) ke zariye control kiya jata hai. Lekin aap ise `fristad` CLI ke zariye bhi control kar sakte hain. Yeh khaas tor par us waqt madadgar hota hai jab aap kisi AI agent ko apne saath customization ya configuration par kaam karwa rahe hon.

CLI ke paas us tamam internal tooling tak rasai hai jo menu aur deegar zariye istemal hoti hai. Aap terminal mein `fristad` chala kar sab kuch dekh sakte hain jo dastiyab hai.

Yeh kuch is tarah dikhta hai:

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

Tashkhees ke liye, seedha `fristad-debug --no-sudo --print` chalayen. Yeh diagnostics print karta hai aur sudo ka istefsar kiye baghair `/tmp/fristad-debug.log` mein likhta hai, in package installs par bhi jahan `fristad debug` "Unknown Fristad command" ke saath nakam ho sakta hai.

Aur aap har group ki mazid teh mein bhi ja sakte hain:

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

Har command `--help` bhi leti hai, khawah aap kisi poore group (`fristad capture --help`) se poochein ya sirf ek command (`fristad capture screenshot --help`) se.

### Terminal se menu kholna

Fristad menu scriptable bhi hai, jo aapki apni keybindings ke liye kaar-aamad hai. `fristad menu` ise root par kholta hai, aur aap is ka naam bata kar tree mein kisi bhi nuqte par seedha pohanch sakte hain: `fristad menu summon appearance.theme` seedha theme picker par le jata hai, `fristad menu toggle system` system menu kholta hai, aur agar woh pehle se khula ho to use dobara band kar deta hai, aur `fristad menu close` ise wahan se hata deta hai.
