# Fristad CLI

Fristad genellikle kısayol tuşları ve Fristad menüsü (`Super + Space`) üzerinden kontrol edilir. Ancak bunu `fristad` CLI üzerinden de kontrol edebilirsiniz. Bu, özellikle bir AI agent ile birlikte özelleştirme veya yapılandırma üzerinde çalışırken çok işe yarar.

CLI, hem menü üzerinden hem de başka yollarla kullanılan tüm dahili araçlara erişebilir. Mevcut her şeyi terminalde `fristad` çalıştırarak görebilirsiniz.

Görünümü şuna benzer:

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

Tanılama için doğrudan `fristad-debug --no-sudo --print` çalıştırın. Bu komut tanılama bilgilerini yazdırır ve sudo istemeden `/tmp/fristad-debug.log` dosyasını yazar; buna, `fristad debug` komutunun "Unknown Fristad command" hatasıyla başarısız olabildiği paket kurulumları da dahildir.

Her grupta daha derine de inebilirsiniz:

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

Her komut `--help` de kabul eder; ister tüm bir grup (`fristad capture --help`) ister tek bir komut (`fristad capture screenshot --help`) olsun.

### Menüyü terminalden açma

Fristad menüsü de betiklenebilir ve bu, kendi tuş atamalarınız için kullanışlıdır. `fristad menu` menüyü kök düzeyde açar ve adını vererek ağacın herhangi bir noktasına doğrudan atlayabilirsiniz: `fristad menu summon appearance.theme` doğrudan tema seçiciye gider, `fristad menu toggle system` sistem menüsünü açar ve zaten açıksa tekrar kapatır, `fristad menu close` ise menüyü ortadan kaldırır.
