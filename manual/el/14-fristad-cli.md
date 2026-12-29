# Fristad CLI

Το Fristad συνήθως ελέγχεται μέσω των πλήκτρων συντόμευσης και του μενού Fristad (`Super + Space`). Μπορείς όμως να το ελέγχεις και μέσω του `fristad` CLI. Αυτό είναι ιδιαίτερα χρήσιμο όταν έχεις έναν AI agent να δουλεύει μαζί σου σε προσαρμογές ή ρυθμίσεις.

Το CLI έχει πρόσβαση σε όλα τα εσωτερικά εργαλεία που χρησιμοποιούνται τόσο μέσω του μενού όσο και με άλλους τρόπους. Μπορείς να δεις όλα όσα είναι διαθέσιμα εκτελώντας `fristad` στο τερματικό.

Μοιάζει κάπως έτσι:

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

Για διαγνωστικά, εκτέλεσε απευθείας το `fristad-debug --no-sudo --print`. Εκτυπώνει διαγνωστικά και γράφει στο `/tmp/fristad-debug.log` χωρίς να ζητήσει sudo, ακόμη και σε εγκαταστάσεις πακέτων όπου το `fristad debug` μπορεί να αποτύχει με "Unknown Fristad command".

Και μπορείς να εμβαθύνεις σε κάθε ομάδα:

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

Κάθε εντολή δέχεται και το `--help`, είτε ρωτήσεις μια ολόκληρη ομάδα (`fristad capture --help`) είτε μια μεμονωμένη εντολή (`fristad capture screenshot --help`).

### Άνοιγμα του μενού από το τερματικό

Το μενού Fristad μπορεί επίσης να ελεγχθεί μέσω script, κάτι που είναι βολικό για τις δικές σου συντομεύσεις πλήκτρων. Το `fristad menu` το ανοίγει στη ρίζα, και μπορείς να πας κατευθείαν σε οποιοδήποτε σημείο του δέντρου ονομάζοντάς το: το `fristad menu summon appearance.theme` πηγαίνει απευθείας στον επιλογέα θέματος, το `fristad menu toggle system` ανοίγει το μενού συστήματος και το ξανακλείνει αν είναι ήδη ανοιχτό, και το `fristad menu close` το κλείνει.
