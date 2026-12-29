# Fristad CLI

Fristad di solito si controlla tramite le scorciatoie da tastiera e il menu Fristad (`Super + Space`). Ma puoi controllarlo anche tramite la CLI `fristad`. Questo è particolarmente utile quando un agente IA lavora con te sulla personalizzazione o sulla configurazione.

La CLI ha accesso a tutti gli strumenti interni usati sia tramite il menu sia in altri modi. Puoi vedere tutto ciò che è disponibile eseguendo `fristad` nel terminale.

Ha un aspetto simile a questo:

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

Per la diagnostica, esegui direttamente `fristad-debug --no-sudo --print`. Stampa le informazioni di diagnostica e scrive `/tmp/fristad-debug.log` senza chiedere sudo, anche nelle installazioni da pacchetto in cui `fristad debug` può fallire con "Unknown Fristad command".

E puoi approfondire ogni gruppo:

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

Anche ogni comando accetta `--help`, sia che tu lo chieda a un intero gruppo (`fristad capture --help`) sia a un singolo comando (`fristad capture screenshot --help`).

### Aprire il menu dal terminale

Anche il menu Fristad è scriptabile, il che è comodo per le tue scorciatoie da tastiera personalizzate. `fristad menu` lo apre alla radice, e puoi saltare direttamente a qualsiasi punto dell'albero indicandolo per nome: `fristad menu summon appearance.theme` va dritto al selettore del tema, `fristad menu toggle system` apre il menu di sistema e lo richiude se è già aperto, e `fristad menu close` lo chiude.
