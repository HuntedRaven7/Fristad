# Fristad CLI

Fristad wird normalerweise über die Hotkeys und das Fristad-Menü (`Super + Space`) gesteuert. Du kannst es aber auch über die `fristad` CLI steuern. Das ist besonders hilfreich, wenn ein KI-Agent mit dir an Anpassungen oder an der Konfiguration arbeitet.

Die CLI hat Zugriff auf alle internen Tools, die sowohl über das Menü als auch anderweitig verwendet werden. Alles, was verfügbar ist, siehst du, wenn du `fristad` im Terminal ausführst.

So sieht das ungefähr aus:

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

Zur Diagnose führst du direkt `fristad-debug --no-sudo --print` aus. Es gibt Diagnosen aus und schreibt `/tmp/fristad-debug.log`, ohne nach sudo zu fragen, auch bei Paketinstallationen, bei denen `fristad debug` mit "Unknown Fristad command" fehlschlagen kann.

Und du kannst bei jeder Gruppe tiefer einsteigen:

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

Jeder Befehl akzeptiert auch `--help`, egal ob du eine ganze Gruppe abfragst (`fristad capture --help`) oder einen einzelnen Befehl (`fristad capture screenshot --help`).

### Das Menü vom Terminal aus öffnen

Das Fristad-Menü ist ebenfalls skriptbar, was für deine eigenen Tastenkombinationen praktisch ist. `fristad menu` öffnet es an der Wurzel, und du kannst direkt zu jedem Punkt im Baum springen, indem du ihn benennst: `fristad menu summon appearance.theme` führt direkt zur Theme-Auswahl, `fristad menu toggle system` öffnet das Systemmenü und schließt es wieder, wenn es bereits geöffnet ist, und `fristad menu close` schließt es.
