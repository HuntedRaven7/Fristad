# Getting Started

Fristad is installed using an ISO. You can choose between a full-disk install, which takes over the entire drive, or a free-space install, which puts Fristad in the unallocated space on a drive — that's how you dual boot alongside Windows or another OS (see [dual-boot install](50-dual-boot-install.md) — note that you'll need to turn off BitLocker in Windows first). Either way, the installation is always fully encrypted, and the full-disk option will wipe the selected drive, so be sure to take a backup before using an existing one!

On an Apple Silicon Mac, you install from macOS instead, with no ISO or USB stick. See [Fristad for Apple Silicon](44-mac-support.md#fristad-for-apple-silicon).

[Download the Fristad ISO](https://github.com/HuntedRaven7/Fristad) first, put it on a USB stick (use [Rufus](https://rufus.ie/) on Windows, [balenaEtcher](https://etcher.balena.io/) on Mac, or [caligula](https://github.com/ifd3f/caligula) on Linux), and boot off the stick.

There are three ISOs, so pick the one for your machine:

- **x86** for PCs with an Intel or AMD processor.
- **ARM** for the NVIDIA DGX Spark, RTX Spark laptops from ASUS and Dell, and the Raspberry Pi 4.
- **Snapdragon** for laptops with a Qualcomm Snapdragon processor.


Fristad supports Secure Boot, and you [set it up](48-security.md#secure-boot) once Fristad is installed. The USB stick itself can't start with it on yet, so turn off **Secure Boot** in your UEFI settings before booting the stick, but leave **TPM 2.0** on.

Not ready to install? Press `Space` on the installer's welcome screen to try the full Fristad desktop without touching your disks. Your machine's hardware and drivers are set up for the session, so you can test Wi-Fi, sound, themes, and apps for real.

Then answer the configuration questions, and confirm them like this:

 ![install-config](images/install-config.webp)

Then select a drive for your installation, and sit back and watch the installation show go. It can be done in under a minute on the fastest modern machines, but it shouldn't take more than 5 minutes even on an older computer.

 ![install-done](images/install-done.webp)

Now you're ready to Fristad!

### Use a wired or 2.4ghz keyboard!

The full-disk encryption won't allow you to enter the password from a Bluetooth keyboard at startup. Just like you can't use a Bluetooth keyboard to enter the BIOS on a PC. You'll need a keyboard that either uses a 2.4ghz dongle or a cable (which is much nicer for latency anyway!). I personally love the [Lofree Flow84](https://www.lofree.co/products/lofree-flow-the-smoothest-mechanical-keyboard)!

### Installing for another owner

If you're setting up a machine for someone else — a family member, a new employee, a buyer — you shouldn't be answering the personal questions on their behalf. Hit `Ctrl + C` on the very first screen of the installer (the keyboard selection), and Fristad will offer to prepare the machine for another owner instead. The system installs right away, but all the personal setup — keyboard layout, username, password — is deferred until the machine boots for the first time. The drive is still encrypted, and the password the new owner picks on that first boot becomes the encryption password too. (A machine you've already been using can be handed over without a reinstall too — see [resetting the computer](48-security.md).)

### Unattended installs

The ISO can also install completely on its own — no keyboard, no wizard — when it's handed its configuration on a second drive. That's the way to treat Fristad as a base image for VMs and fleet machines. See [unattended installs](51-unattended-installs.md).

### Encryption

Fristad is always installed with encryption. It's the safe, responsible choice for any computer that can possibly be lost or stolen. You don't want anyone with access to your hardware to be able to get your data!

For a machine that has to boot with nobody there to type the disk password, like a remote machine or one you've handed to an agent, turn on [Passwordless login](48-security.md#passwordless-login) instead.

### Language

Fristad speaks 50 languages — the same set as https://github.com/HuntedRaven7/Fristad — and English is the default. To switch, open the Fristad menu and go to _Setup > Region > Language_, or run `fristad language <code>` in a terminal (`fristad language list` shows the codes). The menu, desktop, and Fristad's own notifications change language immediately, and every application you open afterwards follows too. Apps that were already open switch once you restart them.

To keep the language but write dates, times, numbers, money, units and paper sizes the way another region does (English with European dates and a 24-hour clock, say), pick a region under _Setup > Region > Formats_, where each choice shows a sample, or run `fristad region formats <code>` (`fristad region formats list` shows the codes). _Same as language_ goes back to the language's own formats. Like a language switch, it reaches the apps you open afterwards.

Fristad comes in two editions. The China edition has Fristad's China mirrors, and apps that work in mainland China in place of blocked ones, with their hotkeys; the global edition is everything else. The installer picks the China edition from a mainland China timezone. To switch, pick _China_ or _Global_ under _Setup > Region > Edition_, or run `fristad region set cn` or `fristad region set global`. It adds the edition's apps and hotkeys and updates the system from its mirrors straight away; developer tools such as npm, pip and Go follow after your next restart.

### Help if you're stuck

If you get stuck, you can usually find someone willing to help in the _#fristad-help_ channel on [the community Discord](https://github.com/HuntedRaven7/Fristad/discussions).
