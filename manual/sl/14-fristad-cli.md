# Fristad CLI

Fristad se običajno upravlja z bližnjičnimi tipkami in menijem Fristad (`Super + Space`). Upravljate pa ga lahko tudi prek CLI `fristad`. To je še posebej priročno, kadar pri prilagajanju ali konfiguriranju sodelujete z agentom umetne inteligence.

CLI ima dostop do vseh notranjih orodij, ki se uporabljajo tako prek menija kot tudi drugače. Vse, kar je na voljo, si lahko ogledate tako, da v terminalu zaženete `fristad`.

Videti je približno takole:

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

Za diagnostiko neposredno zaženite `fristad-debug --no-sudo --print`. Izpiše diagnostiko in zapiše `/tmp/fristad-debug.log`, ne da bi zahteval sudo, tudi pri namestitvah paketov, pri katerih lahko `fristad debug` odpove s sporočilom "Unknown Fristad command".

V vsako skupino pa se lahko poglobite še bolj:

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

Vsak ukaz sprejme tudi `--help`, ne glede na to, ali vprašate celotno skupino (`fristad capture --help`) ali en sam ukaz (`fristad capture screenshot --help`).

### Odpiranje menija iz terminala

Meni Fristad je mogoče upravljati tudi s skriptami, kar pride prav pri vaših lastnih vezavah tipk. `fristad menu` ga odpre v korenu, neposredno na katero koli točko v drevesu pa lahko skočite tako, da jo poimenujete: `fristad menu summon appearance.theme` vas pripelje naravnost do izbirnika tem, `fristad menu toggle system` odpre sistemski meni in ga znova zapre, če je že odprt, `fristad menu close` pa ga pospravi.
