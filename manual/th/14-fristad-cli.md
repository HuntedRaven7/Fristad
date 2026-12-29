# Fristad CLI

โดยปกติ Fristad จะควบคุมผ่านปุ่มลัดและเมนู Fristad (`Super + Space`) แต่คุณก็ควบคุมมันผ่าน CLI ของ `fristad` ได้เช่นกัน วิธีนี้มีประโยชน์เป็นพิเศษตอนที่คุณให้เอเจนต์ AI ทำงานร่วมกับคุณเพื่อปรับแต่งหรือตั้งค่าต่าง ๆ

CLI นี้เข้าถึงเครื่องมือภายในทั้งหมดที่ใช้ทั้งผ่านเมนูและช่องทางอื่น ๆ ได้ คุณดูทุกอย่างที่มีให้ใช้ได้ด้วยการรัน `fristad` ในเทอร์มินัล

หน้าตาจะประมาณนี้:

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

สำหรับการวินิจฉัยปัญหา ให้รัน `fristad-debug --no-sudo --print` โดยตรง มันจะพิมพ์ข้อมูลวินิจฉัยและเขียนไฟล์ `/tmp/fristad-debug.log` โดยไม่ถามหา sudo รวมถึงในกรณีติดตั้งจากแพ็กเกจซึ่ง `fristad debug` อาจล้มเหลวพร้อมข้อความ "Unknown Fristad command"

และคุณเจาะลึกแต่ละกลุ่มได้ด้วย:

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

ทุกคำสั่งรับ `--help` ได้ด้วยเช่นกัน ไม่ว่าคุณจะถามทั้งกลุ่ม (`fristad capture --help`) หรือคำสั่งเดียว (`fristad capture screenshot --help`)

### การเปิดเมนูจากเทอร์มินัล

เมนู Fristad ก็สั่งงานด้วยสคริปต์ได้เช่นกัน ซึ่งสะดวกสำหรับการตั้งปุ่มลัดของคุณเอง `fristad menu` จะเปิดเมนูที่จุดเริ่มต้น และคุณกระโดดตรงไปยังจุดใดก็ได้ในโครงสร้างเมนูด้วยการระบุชื่อ: `fristad menu summon appearance.theme` จะพาไปตัวเลือกธีมทันที `fristad menu toggle system` จะเปิดเมนูระบบ และปิดมันอีกครั้งถ้ามันเปิดอยู่แล้ว และ `fristad menu close` จะเก็บมันไป
