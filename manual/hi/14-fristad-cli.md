# Fristad CLI

Fristad को आमतौर पर हॉटकीज़ और Fristad मेनू (`Super + Space`) के ज़रिए नियंत्रित किया जाता है। लेकिन आप इसे `fristad` CLI के ज़रिए भी नियंत्रित कर सकते हैं। यह खास तौर पर तब मददगार होता है जब आप किसी AI एजेंट को अपने साथ कस्टमाइज़ेशन या कॉन्फ़िगरेशन पर काम करने दे रहे हों।

CLI के पास उन सभी आंतरिक टूल्स तक पहुँच है जिनका उपयोग मेनू के ज़रिए और अन्यथा दोनों तरह से किया जाता है। टर्मिनल में `fristad` चलाकर आप देख सकते हैं कि क्या-क्या उपलब्ध है।

यह कुछ इस तरह दिखता है:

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

डायग्नोस्टिक्स के लिए, सीधे `fristad-debug --no-sudo --print` चलाएँ। यह sudo के लिए पूछे बिना डायग्नोस्टिक्स प्रिंट करता है और `/tmp/fristad-debug.log` लिखता है, पैकेज इंस्टॉल पर भी, जहाँ `fristad debug` "Unknown Fristad command" के साथ विफल हो सकता है।

और आप हर समूह में और गहराई तक जा सकते हैं:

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

हर कमांड `--help` भी लेता है, चाहे आप किसी पूरे समूह से पूछें (`fristad capture --help`) या किसी एक कमांड से (`fristad capture screenshot --help`)।

### टर्मिनल से मेनू खोलना

Fristad मेनू को स्क्रिप्ट से भी चलाया जा सकता है, जो आपकी अपनी कीबाइंडिंग्स के लिए काम का है। `fristad menu` इसे रूट पर खोलता है, और आप इसका नाम बताकर ट्री में सीधे किसी भी बिंदु पर जा सकते हैं: `fristad menu summon appearance.theme` सीधे थीम पिकर पर जाता है, `fristad menu toggle system` सिस्टम मेनू खोलता है और अगर वह पहले से खुला हो तो उसे फिर से बंद कर देता है, और `fristad menu close` उसे हटा देता है।
