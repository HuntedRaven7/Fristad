# Capture and Sharing

Read this before taking screenshots or screen recordings, extracting text from
the screen, or sharing files with other machines.

## Screenshots

```bash
fristad screenshot                            # Interactive smart-region flow, opens Gradia
fristad capture screenshot region             # Select a region
fristad capture screenshot windows            # Pick a window
fristad capture screenshot fullscreen save    # Full screen, straight to disk (no editor)
fristad capture screenshot fullscreen copy    # Full screen, straight to clipboard
```

The first argument picks the capture mode (`smart|region|windows|fullscreen`); `scroll` falls back to a region pick. By default, `fristad-capture-screenshot` grabs the screen with `grim`, copies it to the clipboard, and opens the image in the Gradia Flatpak (`be.alexandervanhee.gradia`) for annotation. A second argument of `copy` or `save` sends the screenshot straight to that destination without opening Gradia. Saved screenshots land in `$XDG_PICTURES_DIR/Screenshots` (default `~/Pictures/Screenshots`), the directory Gradia's Flatpak can read.

## Screen Recording

```bash
fristad screenrecord --fullscreen             # Start recording the full screen
# ...exercise whatever you want on film...
fristad screenrecord --stop-recording         # Stop; prints the saved path
```

Optional flags: `--with-desktop-audio`, `--with-microphone-audio`,
`--with-webcam` (plus `--webcam-device=` and `--webcam-size=`), and
`--resolution=<size>`. Without `--fullscreen` a region picker opens first.
Recordings land in the configured Videos directory (override with
`FRISTAD_SCREENRECORD_DIR`). Resize a live webcam overlay with
`fristad capture webcam resize <smaller|larger|reset|small|medium|large>`.

If recording fails to start, rerun with `FRISTAD_SCREENRECORD_DEBUG=true` to
collect a log at `$XDG_RUNTIME_DIR/fristad-screenrecord.log` (or `${XDG_STATE_HOME:-$HOME/.local/state}/fristad/fristad-screenrecord.log` without a session runtime directory) worth attaching to a bug
report.

## Text Capture (OCR)

```bash
fristad capture text    # Select a region; extracted text goes to the clipboard
fristad capture qr      # Select a QR code; its contents go to the clipboard
```

## Sharing Files

```bash
fristad share clipboard               # Share the clipboard via LocalSend
fristad share file <path...>          # Share files with nearby devices
fristad share folder <path>           # Share a folder

fristad tailscale send <machine> [file...]    # Taildrop to a tailnet machine (picker without files)
fristad tailscale receive [--once] [directory]  # Save incoming Taildrop files
```

Shrink large captures before sharing them:

```bash
fristad transcode [input] [format] [resolution]   # Re-encode pictures/videos for sharing (picker without input)
```
