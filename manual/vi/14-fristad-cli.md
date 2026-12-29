# Fristad CLI

Fristad thường được điều khiển bằng các phím tắt và menu Fristad (`Super + Space`). Nhưng bạn cũng có thể điều khiển nó qua `fristad` CLI. Điều này đặc biệt hữu ích khi bạn để một AI agent làm việc cùng mình về tùy chỉnh hoặc cấu hình.

CLI có quyền truy cập vào toàn bộ công cụ nội bộ được dùng cả qua menu lẫn theo các cách khác. Bạn có thể xem mọi thứ có sẵn bằng cách chạy `fristad` trong terminal.

Nó trông đại khái như thế này:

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

Để chẩn đoán, hãy chạy trực tiếp `fristad-debug --no-sudo --print`. Nó in thông tin chẩn đoán và ghi vào `/tmp/fristad-debug.log` mà không nhắc nhập sudo, kể cả trên các lần cài đặt gói mà ở đó `fristad debug` có thể thất bại với "Unknown Fristad command".

Và bạn có thể đào sâu hơn vào từng nhóm:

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

Mọi lệnh cũng đều nhận `--help`, dù bạn hỏi cả một nhóm (`fristad capture --help`) hay một lệnh đơn lẻ (`fristad capture screenshot --help`).

### Mở menu từ terminal

Menu Fristad cũng có thể điều khiển bằng script, rất tiện cho các keybinding của riêng bạn. `fristad menu` mở nó ở cấp gốc, và bạn có thể nhảy thẳng tới bất kỳ điểm nào trong cây bằng cách gọi tên nó: `fristad menu summon appearance.theme` đi thẳng tới trình chọn theme, `fristad menu toggle system` mở menu hệ thống và đóng nó lại nếu nó đã đang mở, còn `fristad menu close` thì cất nó đi.
