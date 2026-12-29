# Fristad CLI

De ghnáth, rialaítear Fristad trí na haicearraí méarchláir agus trí roghchlár Fristad (`Super + Space`). Ach is féidir leat é a rialú tríd an CLI `fristad` freisin. Tá sé seo an-úsáideach go háirithe nuair a bhíonn oibreán AI ag obair in éineacht leat ar shaincheapadh nó ar chumraíocht.

Tá rochtain ag an CLI ar an uirlisiú inmheánach go léir a úsáidtear tríd an roghchlár agus ar bhealaí eile araon. Is féidir leat gach rud atá ar fáil a fheiceáil ach `fristad` a rith sa teirminéal.

Tá cuma éigin mar seo air:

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

Le haghaidh diagnóisice, rith `fristad-debug --no-sudo --print` go díreach. Priontálann sé diagnóisic agus scríobhann sé `/tmp/fristad-debug.log` gan sudo a iarraidh, lena n-áirítear ar shuiteálacha pacáiste ina bhféadfadh `fristad debug` teipeadh le "Unknown Fristad command".

Agus is féidir leat dul níos doimhne isteach i ngach grúpa:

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

Glacann gach ordú le `--help` freisin, cibé a iarrann tú ar ghrúpa iomlán (`fristad capture --help`) nó ar ordú aonair (`fristad capture screenshot --help`).

### An roghchlár a oscailt ón teirminéal

Is féidir roghchlár Fristad a scriptiú freisin, rud atá áisiúil do do cheangail eochracha féin. Osclaíonn `fristad menu` ag an bhfréamh é, agus is féidir leat léim díreach chuig pointe ar bith sa chrann ach é a ainmniú: téann `fristad menu summon appearance.theme` díreach chuig an roghnóir téama, osclaíonn `fristad menu toggle system` roghchlár an chórais agus dúnann sé arís é má tá sé ar oscailt cheana, agus cuireann `fristad menu close` ar shiúl é.
