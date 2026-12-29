# Fristad CLI

Fristad zwykle steruje się za pomocą skrótów klawiszowych i menu Fristad (`Super + Space`). Ale możesz nim sterować również za pomocą CLI `fristad`. Jest to szczególnie pomocne, gdy współpracujesz z agentem AI przy dostosowywaniu lub konfiguracji.

CLI ma dostęp do wszystkich wewnętrznych narzędzi, które są używane zarówno za pośrednictwem menu, jak i w inny sposób. Możesz zobaczyć wszystko, co jest dostępne, uruchamiając `fristad` w terminalu.

Wygląda to mniej więcej tak:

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

W celu diagnostyki uruchom bezpośrednio `fristad-debug --no-sudo --print`. Wypisuje on informacje diagnostyczne i zapisuje `/tmp/fristad-debug.log` bez pytania o sudo, również w przypadku instalacji z pakietów, w których `fristad debug` może zakończyć się błędem "Unknown Fristad command".

Możesz też zagłębić się w każdą grupę:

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

Każde polecenie również przyjmuje `--help`, niezależnie od tego, czy zapytasz o całą grupę (`fristad capture --help`), czy o pojedyncze polecenie (`fristad capture screenshot --help`).

### Otwieranie menu z terminala

Menu Fristad również da się skryptować, co przydaje się przy własnych przypisaniach klawiszy. `fristad menu` otwiera je na poziomie głównym, a możesz przejść bezpośrednio do dowolnego miejsca w drzewie, podając jego nazwę: `fristad menu summon appearance.theme` przechodzi od razu do wyboru motywu, `fristad menu toggle system` otwiera menu systemowe i zamyka je ponownie, jeśli jest już otwarte, a `fristad menu close` je chowa.
