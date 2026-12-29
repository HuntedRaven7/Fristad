# Fristad CLI

Fristad se obvykle ovládá pomocí klávesových zkratek a Fristad menu (`Super + Space`). Můžete je ale ovládat i prostřednictvím `fristad` CLI. To je obzvlášť užitečné, když s vámi na přizpůsobení nebo konfiguraci pracuje AI agent.

CLI má přístup ke všem interním nástrojům, které se používají jak přes menu, tak i jinak. Vše, co je k dispozici, uvidíte po spuštění `fristad` v terminálu.

Vypadá to nějak takto:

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

Pro diagnostiku spusťte přímo `fristad-debug --no-sudo --print`. Vypíše diagnostiku a zapíše `/tmp/fristad-debug.log` bez výzvy k sudo, a to i u instalací balíčků, kde `fristad debug` může selhat s chybou "Unknown Fristad command".

A u každé skupiny můžete jít ještě hlouběji:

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

Každý příkaz také přijímá `--help`, ať už se ptáte na celou skupinu (`fristad capture --help`), nebo na jeden příkaz (`fristad capture screenshot --help`).

### Otevření menu z terminálu

Fristad menu lze také skriptovat, což se hodí pro vaše vlastní klávesové zkratky. `fristad menu` je otevře v kořenu a můžete skočit přímo na libovolné místo ve stromu tím, že je pojmenujete: `fristad menu summon appearance.theme` přejde přímo do výběru motivu, `fristad menu toggle system` otevře systémové menu a znovu je zavře, pokud už je otevřené, a `fristad menu close` je schová.
