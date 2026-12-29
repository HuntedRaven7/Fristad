# Fristad CLI

בדרך כלל שולטים ב-Fristad באמצעות מקשי הקיצור והתפריט של Fristad (`Super + Space`). אבל אפשר גם לשלוט בה באמצעות ה-CLI של `fristad`. זה מועיל במיוחד כשיש לך סוכן AI שעובד איתך על התאמה אישית או על הגדרות.

ל-CLI יש גישה לכל כלי העבודה הפנימיים שמשמשים גם דרך התפריט וגם בדרכים אחרות. אפשר לראות את כל מה שזמין על ידי הרצת `fristad` במסוף.

זה נראה בערך כך:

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

לצורך אבחון, הריצו את `fristad-debug --no-sudo --print` ישירות. זה מדפיס מידע אבחוני וכותב את `/tmp/fristad-debug.log` מבלי לבקש sudo, כולל בהתקנות של חבילות שבהן `fristad debug` עלול להיכשל עם "Unknown Fristad command".

ואפשר גם לצלול עמוק יותר לתוך כל קבוצה:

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

כל פקודה מקבלת גם `--help`, בין אם שואלים על קבוצה שלמה (`fristad capture --help`) ובין אם על פקודה בודדת (`fristad capture screenshot --help`).

### פתיחת התפריט מהמסוף

גם את התפריט של Fristad אפשר להפעיל בסקריפט, וזה נוח לקיצורי מקשים משלך. `fristad menu` פותח אותו מהשורש, ואפשר לקפוץ ישר לכל נקודה בעץ אם נותנים לה שם: `fristad menu summon appearance.theme` מגיע היישר לבורר ערכות הנושא, `fristad menu toggle system` פותח את תפריט המערכת וסוגר אותו שוב אם הוא כבר פתוח, ו-`fristad menu close` מסגיר אותו.
