# Fristad scope-cut decisions (2026-12-29)

The authoritative decisions log `workspace/omarchy-hardfork/DECISIONS.md` is not part of this repository, so the decisions and mechanical assumptions made during the #13 excision work are recorded here instead. Issue #13 and issue #2 remain the product-level authority.

## Settled cuts implemented

- **Agent layer and local AI**: removed all ~52 `omarchy-agent-*` commands, local-model commands (`omarchy-models*`), `omarchy-default-agent`, crash-capture commands and service, AI app installers/removers, shipped agent skills (`default/agents/`), agent desktop launchers, agent theming templates, and their sudoers rule, menu rows, keybindings, config pins, migrations and tests. English strings in `default/i18n/en/cli.json` remain as generic UI text.
- **China edition**: removed `default/regions/cn/`, China hotkeys and launchers, AliDNS resolver support, `omarchy-region*` edition switching, region-marker handling in provisioning and pacman, and China-specific package/font entries. `default/regions/global/` remains the single launcher list and `omarchy-hw-platform` reports only `x86`.
- **ARM, Apple Silicon, Snapdragon**: removed all aarch64 platform package lists, pacman templates, platform predicates, ARM-only hardware fixups, ARM-only migrations and tests, keeping the x86_64 hardware-fixup subset (~46 scripts) and Intel Mac quirks. `omarchy-lifecycle-dispatch` is kept as an x86 no-op dispatcher so its callers still work.
- **i18n pipeline**: cut the 50-locale pipeline to `default/i18n/en/` only. `omarchy-i18n` is English-only and the language/locale generators, translation manifests, locale registry, language picker and installer language steps are gone. Input-method tooling (fcitx5) is kept as user typing support, not translation infrastructure.
- **Upstream endpoints**: removed geo, logs, speed, radio and ntp endpoint usage (`geo.omarchy.org`, `logs.omarchy.org`, `speed.omarchy.org`, `radio.omarchy.org`, `ntp.omarchy.org`) and the commands/sudoers rules behind them. `omarchy-disk-speedtest` is local-only and stays.
- **Skipped front-ends and deferred Secure Boot**: dropped `tobi-try` (try-omarchy front-end) and `aether` (Aether theming GUI) from the base/preinstall lists. Removed `omarchy-setup-security-secure-boot*`, the pinned Root CA, `omarchy-boot-secure` from the base list, the Secure Boot menu row, and Epic's Secure Boot hint.
- **CI i18n sync**: already removed in baseline commit `891f976`; no further CI changes here.

## Mechanical assumptions

- `shell/plugins/` (including the agents, weather and speedtest panels), `themes/`, `icons/`, `manual/`, `README.md`, `.github/` and oma- app package lists are owned by other issues and were left untouched. Their now-dangling references to removed commands/endpoints are to be resolved when those issues land.
- `omarchy-lifecycle-dispatch` is intentionally retained on x86 as a no-op dispatcher; removing it would break x86 update, provisioning and factory-reset callers.
- Dormant Type 1 Secure Boot signing logic inside `bin/omarchy-boot-sync` is left inert (its state is off and cannot be enabled without the removed setup command, package and Root CA). Fully unwinding it can be done as isolated cleanup after v1.
- `default/i18n/plural.jq` is retained so an older installed `omarchy-i18n` binary reading this checkout's English catalog still resolves plural forms.
- `default/themed/neovim.lua.tpl` uses the unrelated `omacom/aether.nvim` Neovim colorscheme and was kept; only the Aether GUI package was dropped.

## Open question for the coordinator

- Game Vibes Studio (`default/games/vibes-server.mjs`) still contains AI-agent game-generation code that calls `omarchy-agent-*` and reads `default/agents/skills/omarchy-make-game/SKILL.md`. Decide whether to strip the AI-generation path and keep the bundled games, or cut Game Vibes Studio outright.
