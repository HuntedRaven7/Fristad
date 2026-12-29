# Fristad CLI

عادةً ما يتم التحكم في Fristad من خلال مفاتيح الاختصارات وقائمة Fristad (`Super + Space`). ولكن يمكنك أيضًا التحكم فيه من خلال واجهة سطر الأوامر `fristad`. وهذا مفيد بشكل خاص عندما تجعل وكيل ذكاء اصطناعي يعمل معك على التخصيص أو الإعداد.

تتمتع واجهة سطر الأوامر بالوصول إلى جميع الأدوات الداخلية المستخدمة سواء عبر القائمة أو بطرق أخرى. ويمكنك رؤية كل ما هو متاح بتشغيل `fristad` في الطرفية.

يبدو الأمر على نحو ما كما يلي:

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

للتشخيص، شغّل `fristad-debug --no-sudo --print` مباشرةً. فهو يطبع التشخيصات ويكتب `/tmp/fristad-debug.log` دون طلب sudo، بما في ذلك في عمليات تثبيت الحزم حيث يمكن أن يفشل `fristad debug` مع رسالة "Unknown Fristad command".

ويمكنك التعمق أكثر في كل مجموعة:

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

يقبل كل أمر أيضًا `--help`، سواء سألت عن مجموعة كاملة (`fristad capture --help`) أو عن أمر واحد (`fristad capture screenshot --help`).

### فتح القائمة من الطرفية

قائمة Fristad قابلة للبرمجة النصية أيضًا، وهو أمر مفيد لاختصارات لوحة المفاتيح الخاصة بك. يفتحها الأمر `fristad menu` عند الجذر، ويمكنك الانتقال مباشرةً إلى أي نقطة في الشجرة بتسميتها: ينتقل `fristad menu summon appearance.theme` مباشرةً إلى منتقي السمات، ويفتح `fristad menu toggle system` قائمة النظام ويغلقها مرة أخرى إذا كانت مفتوحة بالفعل، ويغلقها `fristad menu close`.
