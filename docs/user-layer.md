# The user layer: Homebrew and mise

Pacman (and Gems) build the system. Homebrew and mise are the user's own layer: they live in the user's home area, are installed and updated without root, and never replace a system package. Issue #58.

## mise

mise is the Arch `mise` package in `install/fristad-base.packages`. bash activation is already in place: `/etc/skel/.bashrc` sources `default/bash/rc`, whose `init` runs `mise activate bash`; `etc/profile.d/fristad.sh` and `default/bash/env-bootstrap` put the shims on PATH for login shells and sessions. See [mise-tools.md](../agents/skills/mise-tools.md) for what Fristad does and does not declare.

`ujust setup-dev` (`fristad-setup-dev`) installs the toolchain listed in `system_files/usr/share/fristad/mise/setup-dev.tools`: Node.js, Python and Go, each through `fristad-install-dev-env` into the user's own mise config. Rust, Ruby and the rest stay one-by-one under Install > Development. A failed tool is reported and the rest continue.

The Arch package builds mise without self-update, so `ujust update` runs `mise up` only (`fristad-update-mise`).

## Homebrew

`ujust setup-brew` (`fristad-setup-brew`, also Install > Homebrew > Set up Homebrew) installs Homebrew for the current user and then its preinstall bundle. It is opt-in; nothing installs brew on its own.

### Prefix and multi-user policy

- The prefix is `/home/linuxbrew/.linuxbrew`, the same on mutable Arch and on bootc.
- Brew is owned by the user who installed it. It is not made shared or group-writable. A second account that runs `ujust setup-brew` is told the prefix belongs to someone else. `default/bash/brew-env` wires brew into a shell only when the prefix is owned by that user, so other accounts see no brew PATH at all.
- The installer script is downloaded from a pinned `Homebrew/install` commit and checked against a pinned sha256 (`installer.pin`); a mismatch aborts. The installer then clones Homebrew/brew itself, which cannot be pinned this way: this is the one unpinned fetch.

### PATH ordering

`brew shellenv` prepends brew to PATH. Fristad does not use it. `brew-env` appends `bin` and `sbin` after the system directories, so a tool in pacman always wins over a brew tool of the same name, and brew can never shadow `gcc`, `git` or libc tools. The mise shims and `~/.local/bin` (see `env-bootstrap`) stay ahead of both. SSH commands that run no shell setup (PAM PATH, `install/config/ssh-command-path.sh`) do not see brew; a login shell does.

### Bundle policy

Shipped Brewfiles live in `system_files/usr/share/fristad/homebrew/` (installed at `/usr/share/fristad/homebrew/`):

- homebrew/core formulae only. No `tap`, `cask` or `vscode` lines; third-party taps are the user's own choice.
- Bottles only: every entry carries `args: ["force-bottle"]`, and `brew-env` sets `HOMEBREW_FORBIDDEN_FORMULAE="gcc glibc"` so brew never builds or installs its own compiler or libc, even as a dependency.
- Nothing already in `install/fristad-base.packages`, and preferably no formula with dependencies.
- The first line is `# description: ...`; the Install > Homebrew menu row for a bundle uses the same name. `test/shell.d/common-layer-test.sh` enforces these.

Bundles: `preinstall` (installed with brew: `yq`, `hyperfine`), `cli` (`bottom`, `dust`, `duf`, `procs`, `xh`) and `dev` (`shfmt`, `tokei`, `watchexec`). `ujust install-bundle` lists them; `ujust install-bundle cli` installs one with `brew bundle --no-upgrade`. Adding a bundle is a new `<name>.Brewfile` plus a menu row and its `menu.json` label.

### Updates

`ujust update` runs `fristad-update-brew` after `fristad-update-mise`: `brew update && brew upgrade` when the user has brew, nothing otherwise. A failure warns and never skips boot verification or the reboot prompt.
