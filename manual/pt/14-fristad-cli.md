# Fristad CLI

O Fristad é normalmente controlado através das teclas de atalho e do menu Fristad (`Super + Space`). Mas também é possível controlá-lo através da CLI `fristad`. Isto é particularmente útil quando tem um agente de IA a trabalhar consigo na personalização ou na configuração.

A CLI tem acesso a todas as ferramentas internas que são utilizadas tanto através do menu como de outras formas. Pode ver tudo o que está disponível ao executar `fristad` no terminal.

Tem um aspeto semelhante a este:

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

Para diagnóstico, execute diretamente `fristad-debug --no-sudo --print`. Imprime o diagnóstico e escreve `/tmp/fristad-debug.log` sem pedir sudo, incluindo em instalações de pacotes em que `fristad debug` pode falhar com "Unknown Fristad command".

E pode aprofundar cada grupo:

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

Todos os comandos também aceitam `--help`, quer pergunte a um grupo inteiro (`fristad capture --help`) quer a um único comando (`fristad capture screenshot --help`).

### Abrir o menu a partir do terminal

O menu Fristad também pode ser controlado por script, o que é útil para os seus próprios atalhos de teclado. `fristad menu` abre-o na raiz, e pode saltar diretamente para qualquer ponto da árvore ao nomeá-lo: `fristad menu summon appearance.theme` vai diretamente para o seletor de temas, `fristad menu toggle system` abre o menu do sistema e volta a fechá-lo se já estiver aberto, e `fristad menu close` fecha-o.
