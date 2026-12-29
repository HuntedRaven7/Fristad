# Fristad CLI

Fristad er venjulega stjórnað með flýtilyklunum og Fristad-valmyndinni (`Super + Space`). En þú getur líka stjórnað því í gegnum `fristad` CLI. Þetta er sérstaklega gagnlegt þegar gervigreindaraðili vinnur með þér að sérstillingum eða uppsetningu.

CLI-ið hefur aðgang að öllum innri verkfærunum sem eru notuð bæði í gegnum valmyndina og annars staðar. Þú getur séð allt sem er í boði með því að keyra `fristad` í útstöðinni.

Það lítur einhvern veginn svona út:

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

Til greiningar skaltu keyra `fristad-debug --no-sudo --print` beint. Það prentar greiningarupplýsingar og skrifar `/tmp/fristad-debug.log` án þess að biðja um sudo, þar á meðal við uppsetningu pakka þar sem `fristad debug` getur mistekist með „Unknown Fristad command“.

Og þú getur kafað dýpra í hvern hóp:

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

Sérhver skipun tekur líka við `--help`, hvort sem þú spyrð um heilan hóp (`fristad capture --help`) eða eina skipun (`fristad capture screenshot --help`).

### Að opna valmyndina úr útstöðinni

Fristad-valmyndin er líka skriftanleg, sem er handhægt fyrir þínar eigin lyklabindingar. `fristad menu` opnar hana við rótina, og þú getur hoppað beint á hvaða punkt sem er í trénu með því að nefna hann: `fristad menu summon appearance.theme` fer beint í þemavalið, `fristad menu toggle system` opnar kerfisvalmyndina og lokar henni aftur ef hún er þegar opin, og `fristad menu close` lokar henni.
