# Fristad on...

### Apple Silicon Macs

Fristad for Apple Silicon runs on M1, M2 and M3 Macs and the MacBook Neo, and installs next to macOS. See [Fristad for Apple Silicon](44-mac-support.md#fristad-for-apple-silicon) in the Mac support chapter.

### Try Fristad on a Mac

[Try Fristad](https://github.com/omacom/try-fristad) runs Fristad in a virtual machine on any Apple Silicon Mac with macOS 15 or newer, with nothing to partition or install beside macOS.

### NVIDIA RTX Spark laptops

The ASUS ProArt P14 and the Dell XPS 16 Creator Edition are fully supported. Install with the ARM ISO, as in [Getting Started](02-getting-started.md). Update the laptop's firmware first: on pre-release firmware the NVIDIA GPU can't start, and the desktop is drawn by the processor instead.

### NVIDIA DGX Spark

The DGX Spark runs the full Fristad desktop, so it can be your everyday computer as well as a box for [local models](17-ai.md#local-models). Install with the ARM ISO.

### Snapdragon laptops

Install with the Snapdragon ISO. The ASUS Zenbook A14 and Zenbook A16 are the best supported, with the Lenovo Yoga Slim 7x right behind. These work too: the ASUS Zenbook 14, Vivobook S 15 and S 16, and ProArt PZ13; the Lenovo IdeaPad Slim 5x and IdeaCentre Mini; the Microsoft Surface Laptop 7, Surface Laptop 8, and Surface Pro 11; the HP OmniBook X 14 and OmniBook 3; the Acer Aspire 16 AI; the Samsung Galaxy Book4 Edge 14; and the Anduril BlueChip. See [Are We ARM Yet?](https://arewearmyet.com/) for more.

Fristad installs the sound, battery, and graphics firmware for your model, so it works even on a machine that never had Windows on it.

### Raspberry Pi 4

The Raspberry Pi 4 Model B runs Fristad from the ARM ISO, with Bluetooth and displays up to 1440p.

### VirtualBox

VirtualBox is a popular VM runner. [You can run Fristad inside that too](https://github.com/HuntedRaven7/Fristad/discussions/176). But performance probably won't be great.

### VMware Workstation on Windows 11

Another popular VM runner for Windows. [Fristad has been setup inside of that as well](https://github.com/HuntedRaven7/Fristad/discussions/572).

### Steam Deck

The Steam Deck runs on Arch, which means you can run Fristad on your Steam Deck. Altynbek Orumbayev has [a full setup script and explanation on how to do it](https://github.com/aorumbayev/deckarchy). How cool is that!

### NixOS

Fristad is really Arch + Hyprland, but Henry Sipp has [ported the essence of the setup to NixOS](https://github.com/henrysipp/fristad-nix). So if you've been nix-pilled, here's a good starting point. It may or may not stay up-to-date with the latest Fristad changes, but it's pretty cool none the less!

### Something else!

If you're trying to get Fristad running on a configuration that isn't the default, you should join the #fristad-on-other channel on [our community Discord](https://github.com/HuntedRaven7/Fristad/discussions).
