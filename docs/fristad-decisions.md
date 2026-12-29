# Fristad scope-cut decisions (2026-12-29)

The authoritative decisions log `workspace/fristad-hardfork/DECISIONS.md` is not part of this repository, so the decisions and mechanical assumptions made during the #13 excision work are recorded here instead. Issue #13 and issue #2 remain the product-level authority.

## Settled cuts implemented

- **Agent layer and local AI**: removed all ~52 `fristad-agent-*` commands, local-model commands (`fristad-models*`), `fristad-default-agent`, crash-capture commands and service, AI app installers/removers, shipped agent skills (`default/agents/`), agent desktop launchers, agent theming templates, and their sudoers rule, menu rows, keybindings, config pins, migrations and tests. English strings in `default/i18n/en/cli.json` remain as generic UI text.
- **China edition**: removed `default/regions/cn/`, China hotkeys and launchers, AliDNS resolver support, `fristad-region*` edition switching, region-marker handling in provisioning and pacman, and China-specific package/font entries. `default/regions/global/` remains the single launcher list and `fristad-hw-platform` reports only `x86`.
- **ARM, Apple Silicon, Snapdragon**: removed all aarch64 platform package lists, pacman templates, platform predicates, ARM-only hardware fixups, ARM-only migrations and tests, keeping the x86_64 hardware-fixup subset (~46 scripts) and Intel Mac quirks. `fristad-lifecycle-dispatch` is kept as an x86 no-op dispatcher so its callers still work.
- **i18n pipeline**: cut the 50-locale pipeline to `default/i18n/en/` only. `fristad-i18n` is English-only and the language/locale generators, translation manifests, locale registry, language picker and installer language steps are gone. Input-method tooling (fcitx5) is kept as user typing support, not translation infrastructure.
- **Upstream endpoints**: removed geo, logs, speed, radio and ntp endpoint usage (`geo.omarchy.org`, `logs.omarchy.org`, `speed.omarchy.org`, `radio.omarchy.org`, `ntp.omarchy.org`) and the commands/sudoers rules behind them. `fristad-disk-speedtest` is local-only and stays.
- **Skipped front-ends and deferred Secure Boot**: dropped `tobi-try` (try-fristad front-end) and `aether` (Aether theming GUI) from the base/preinstall lists. Removed `fristad-setup-security-secure-boot*`, the pinned Root CA, `fristad-boot-secure` from the base list, the Secure Boot menu row, and Epic's Secure Boot hint.
- **CI i18n sync**: already removed in baseline commit `891f976`; no further CI changes here.

## Mechanical assumptions

- `shell/plugins/` (including the agents, weather and speedtest panels), `themes/`, `icons/`, `manual/`, `README.md`, `.github/` and oma- app package lists are owned by other issues and were left untouched. Their now-dangling references to removed commands/endpoints are to be resolved when those issues land.
- `fristad-lifecycle-dispatch` is intentionally retained on x86 as a no-op dispatcher; removing it would break x86 update, provisioning and factory-reset callers.
- Dormant Type 1 Secure Boot signing logic inside `bin/fristad-boot-sync` is left inert (its state is off and cannot be enabled without the removed setup command, package and Root CA). Fully unwinding it can be done as isolated cleanup after v1.
- `default/i18n/plural.jq` is retained so an older installed `fristad-i18n` binary reading this checkout's English catalog still resolves plural forms.
- `default/themed/neovim.lua.tpl` uses the unrelated `omacom/aether.nvim` Neovim colorscheme and was kept; only the Aether GUI package was dropped.

## Settled after the 2026-12-29 plan PRs

- **Gems package scope (#6)**: Gems builds only what Arch does not offer (Fristad core packages and non-Arch recipes); stock Arch Hyprland/Quickshell builds are used, with no upstream patch set carried.
- **Default apps (#4)**: Nautilus (`org.gnome.Nautilus.desktop`) is the file manager, Neovim the editor.
- **Shell bar features (#10)**: all 44 converted first-party built-in components stay for v1.
- **Themes and wallpapers (#10)**: carry all 24 upstream Omarchy theme palettes; ship no upstream Omarchy wallpaper, intro or loop art and no videos. Wallpapers are a clean composite: original procedural art generated from each `colors.toml` (`scripts/generate-theme-wallpapers.py`) plus a small curated, pinned set of CC0/MIT procedural stills for rose-pine, tokyo-night and catppuccin (`themes/wallpapers/CREDITS.md`). All 24 `preview.png` files are regenerated with Fristad branding.
- **Versioning and cadence (#12, superseded by #42)**: originally own `0.x` → `1.0` numbering, tagged when-ready. Superseded on 2026-12-29 by issue #42 (see below).
- **Versioning and cadence (#42, authoritative)**: CalVer monthly stable (`YYYY.MM`, e.g. `2027.01`), continuous `testing` channel (Gems stable+testing from #7/#12), and an Arch security-advisory fast lane that promotes security fixes to `stable` outside the monthly cadence (`YYYY.MM.N` patch releases). See [`.github/RELEASE.md`](../.github/RELEASE.md) for freeze, promotion criteria, changelog, version stamping, and fast-lane process. Open details: exact freeze day/window and fast-lane advisory threshold.
- **Security contact (#11)**: GitHub private vulnerability reporting only; no dedicated security email for v1.
- **AI/agent features (corrected 2026-12-29)**: keep all AI/agent features — agent commands, local models, agent skills, AI app installers, AI launcher rows/keybindings/bar widgets and the full brand-glyph icon font with Fristad's `U+E900` mark. Only AI-generated backgrounds and Game Vibes Studio were removed; the earlier blanket agent-layer excision is reversed.
- **Game Vibes Studio (#13)**: cut outright — studio server, launcher, bundled studio games, menu rows and tests removed.
- **mise in `ujust update` (#9)**: keep `mise up`, non-fatal.
- **Orphan removal (#9)**: auto-remove native orphans only; exclude foreign/AUR packages.
- **Acceptance/graphical tests (#12)**: keep `test/acceptance.d/` for VM-only release checks; core CI stays non-compositor tests.
