# Fristad CLI

Fristad se contrôle habituellement via les raccourcis clavier et le menu Fristad (`Super + Space`). Mais vous pouvez aussi le contrôler via la CLI `fristad`. C'est particulièrement utile quand vous faites travailler un agent IA avec vous sur la personnalisation ou la configuration.

La CLI a accès à tous les outils internes qui sont utilisés à la fois via le menu et autrement. Vous pouvez voir tout ce qui est disponible en exécutant `fristad` dans le terminal.

Cela ressemble à quelque chose comme ceci :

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

Pour les diagnostics, exécutez directement `fristad-debug --no-sudo --print`. Il affiche les diagnostics et écrit `/tmp/fristad-debug.log` sans demander sudo, y compris sur les installations de paquets où `fristad debug` peut échouer avec "Unknown Fristad command".

Et vous pouvez explorer chaque groupe plus en profondeur :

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

Chaque commande accepte aussi `--help`, que vous interrogiez un groupe entier (`fristad capture --help`) ou une seule commande (`fristad capture screenshot --help`).

### Ouvrir le menu depuis le terminal

Le menu Fristad est également scriptable, ce qui est pratique pour vos propres raccourcis clavier. `fristad menu` l'ouvre à la racine, et vous pouvez sauter directement à n'importe quel point de l'arborescence en le nommant : `fristad menu summon appearance.theme` va directement au sélecteur de thème, `fristad menu toggle system` ouvre le menu système et le referme s'il est déjà affiché, et `fristad menu close` le fait disparaître.
