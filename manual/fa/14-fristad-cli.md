# Fristad CLI

Fristad معمولاً از طریق کلیدهای میانبر و منوی Fristad ‏(`Super + Space`) کنترل می‌شود. اما می‌توانید آن را از طریق CLI ‏ی `fristad` هم کنترل کنید. این موضوع به‌ویژه وقتی مفید است که یک ایجنت هوش مصنوعی را برای کمک در شخصی‌سازی یا پیکربندی کنار خودتان به کار گرفته‌اید.

این CLI به تمام ابزارهای داخلی‌ای دسترسی دارد که هم از طریق منو و هم به روش‌های دیگر استفاده می‌شوند. با اجرای `fristad` در ترمینال می‌توانید همه چیزهای موجود را ببینید.

چیزی شبیه به این است:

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

برای عیب‌یابی، `fristad-debug --no-sudo --print` را مستقیماً اجرا کنید. این دستور اطلاعات عیب‌یابی را چاپ می‌کند و `/tmp/fristad-debug.log` را بدون درخواست sudo می‌نویسد، از جمله روی نصب‌های بسته‌ای که در آن‌ها `fristad debug` ممکن است با خطای "Unknown Fristad command" شکست بخورد.

و می‌توانید در هر گروه عمیق‌تر هم شوید:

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

هر دستور `--help` هم می‌گیرد، چه از یک گروه کامل بپرسید (`fristad capture --help`) و چه از یک دستور منفرد (`fristad capture screenshot --help`).

### باز کردن منو از ترمینال

منوی Fristad قابل اسکریپت‌نویسی هم هست، که برای میانبرهای صفحه‌کلید خودتان به کار می‌آید. `fristad menu` آن را از ریشه باز می‌کند، و می‌توانید با نام بردن از هر نقطه‌ای از درخت، مستقیم سراغ همان‌جا بروید: `fristad menu summon appearance.theme` مستقیم به انتخاب‌گر تم می‌رود، `fristad menu toggle system` منوی سیستم را باز می‌کند و اگر از قبل باز باشد دوباره آن را می‌بندد، و `fristad menu close` آن را کنار می‌گذارد.
