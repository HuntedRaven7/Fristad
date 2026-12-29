# Fristad CLI

Fristad は通常、ホットキーと Fristad メニュー（`Super + Space`）で操作します。しかし、`fristad` CLI から操作することもできます。これは、AI エージェントにカスタマイズや設定を手伝ってもらっているときに特に便利です。

CLI からは、メニュー経由でもそれ以外でも使われる内部ツールのすべてにアクセスできます。ターミナルで `fristad` を実行すれば、利用できるものすべてを確認できます。

だいたい次のような感じです：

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

診断を行うには、`fristad-debug --no-sudo --print` を直接実行してください。sudo を求めることなく診断結果を表示し、`/tmp/fristad-debug.log` に書き込みます。パッケージのインストール時など、`fristad debug` が "Unknown Fristad command" で失敗する場合でも使えます。

どのグループについても、さらに深く掘り下げることができます：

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

どのコマンドも `--help` に対応しています。グループ全体に対してでも（`fristad capture --help`）、単体のコマンドに対してでも（`fristad capture screenshot --help`）使えます。

### ターミナルからメニューを開く

Fristad メニューはスクリプトからも操作できるので、独自のキーバインドに組み込むときに便利です。`fristad menu` でルートから開け、名前を指定すればツリー内の任意の場所へ直接ジャンプできます：`fristad menu summon appearance.theme` ならテーマピッカーへ直行し、`fristad menu toggle system` ならシステムメニューを開き、すでに開いている場合は閉じます。そして `fristad menu close` でしまうことができます。
