# Fristad CLI

O Fristad geralmente é controlado pelas teclas de atalho e pelo menu do Fristad (`Super + Space`). Mas você também pode controlá-lo pela CLI `fristad`. Isso é especialmente útil quando você tem um agente de IA trabalhando com você em personalização ou configuração.

A CLI tem acesso a todas as ferramentas internas usadas tanto pelo menu quanto de outras formas. Você pode ver tudo o que está disponível executando `fristad` no terminal.

É mais ou menos assim:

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

Para diagnóstico, execute `fristad-debug --no-sudo --print` diretamente. Ele imprime o diagnóstico e grava `/tmp/fristad-debug.log` sem pedir sudo, inclusive em instalações de pacotes em que `fristad debug` pode falhar com "Unknown Fristad command".

E você pode se aprofundar em cada grupo:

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

Todo comando também aceita `--help`, seja consultando um grupo inteiro (`fristad capture --help`) ou um único comando (`fristad capture screenshot --help`).

### Abrindo o menu pelo terminal

O menu do Fristad também pode ser usado em scripts, o que é útil para seus próprios atalhos de teclado. `fristad menu` abre o menu na raiz, e você pode ir direto a qualquer ponto da árvore nomeando-o: `fristad menu summon appearance.theme` vai direto ao seletor de temas, `fristad menu toggle system` abre o menu do sistema e o fecha novamente se ele já estiver aberto, e `fristad menu close` o fecha.
