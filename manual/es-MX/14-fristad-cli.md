# Fristad CLI

Fristad normalmente se controla con los atajos de teclado y el menú de Fristad (`Super + Space`). Pero también puedes controlarlo con la CLI `fristad`. Esto es especialmente útil cuando tienes un agente de IA trabajando contigo en personalización o configuración.

La CLI tiene acceso a todas las herramientas internas que se usan tanto desde el menú como por otros medios. Puedes ver todo lo que está disponible ejecutando `fristad` en la terminal.

Se ve más o menos así:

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

Para diagnósticos, ejecuta `fristad-debug --no-sudo --print` directamente. Imprime los diagnósticos y escribe `/tmp/fristad-debug.log` sin pedir sudo, incluso en instalaciones de paquetes donde `fristad debug` puede fallar con "Unknown Fristad command".

Y puedes profundizar en cada grupo:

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

Cada comando también acepta `--help`, ya sea que consultes un grupo completo (`fristad capture --help`) o un solo comando (`fristad capture screenshot --help`).

### Abrir el menú desde la terminal

El menú de Fristad también se puede controlar por script, lo que es práctico para tus propios atajos de teclado. `fristad menu` lo abre en la raíz, y puedes saltar directo a cualquier punto del árbol nombrándolo: `fristad menu summon appearance.theme` va directo al selector de temas, `fristad menu toggle system` abre el menú del sistema y lo vuelve a cerrar si ya está abierto, y `fristad menu close` lo cierra.
