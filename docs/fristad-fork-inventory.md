# Fristad fork / don't-fork inventory (omacom ecosystem)

This is the authoritative inventory of `omacom` repositories relevant to Fristad, with a verdict and a license-verification status for each. Its purpose is to ensure nothing is forked by inertia: Fristad forks the minimum (core, plus ISO later), adapts package recipes into Gems, consumes a handful of small upstream pieces, and skips everything else.

Authoritative decisions come from issue #2 (Route A overview), issue #3 (this inventory), and issue #13 (scope cuts & settled decisions). Topical decisions live in #4 (no oma- apps), #5 (rebrand), #6 (Gems package factory), #7 (channels & repo layout), #8 (ISO, superseded by #57), #10 (themes & shell, no catalogs), #11 (no manual/site), and #12 (CI / release / drift detection).

## License verification method and rule

Checked on 2026-12-29 against `https://github.com/omacom` using `gh repo list omacom --limit 120 --json name,licenseInfo,isArchived,description`, spot-checked with `gh repo view omacom/<repo> --json licenseInfo`, and confirmed with `gh api repos/omacom/<repo>/license` (a 404 means the repo has no detectable LICENSE file). The org had 113 repos at check time; issue #3 was written when it had 101. The `research/ecosystem.md` referenced by issue #3 is not part of the imported tree, so verification was done directly against GitHub.

Rule: **repos with no LICENSE are never lifted** — no code, assets, or recipes. Public distribution starts at v1, so this inventory is the license gate for any import beyond the core repo (which is MIT and already forked as Fristad). Re-verify a repo's license at the moment code is actually imported; an MIT badge today does not settle asset-level provenance for bundled wallpapers or videos.

## Per-repo verdict table

| Upstream repo | License (verified 2026-12-29) | Verdict | Rationale |
|---|---|---|---|
| `fristad` | MIT | **Forked** → Fristad | distro core: commands (→ `fristad-*`, #5), shell, themes, migrations (MIT) |
| `fristad-iso` | MIT | **Fork later** → fristad-iso | Gunner installer; deferred, v1 doesn't block on it (#8). License verified now; re-check when #8 starts importing code |
| `fristad-pkgs` | MIT | **Adapt** → Gems | PKGBUILD factory model; reuse recipes/patches per-package license; own build/sign/host; existing Gems key |
| `fristad-mirror` | **No LICENSE** (404) | **Skip** | no own mirror; public Arch mirrors (#7). Flagged as no-LICENSE in addition to the skip decision |
| `fristad-site` | **No LICENSE** (404) | **Skip** (no LICENSE) | no manual/site at all (#11) |
| `fristad-plugin-marketplace` | MIT | **Skip** | no plugin system (#10) |
| `fristad-plugin-registry` | **No LICENSE** (404) | **Skip** (no LICENSE) | no plugin system (#10) |
| `fristad-theme-registry` / `fristad-theme-marketplace` | MIT / MIT | **Skip** | bundled themes only, no catalog (#10) |
| `fristad-themes-backgrounds` / `-loops` / `-intros` | MIT / MIT / MIT (repo-level; asset provenance unverified) | **Audit, mostly skip** | wallpaper/video licensing unclear; public v1 needs verified-license or own backgrounds |
| `aether` | MIT | **Skip** | no catalog/manual surface to justify it; revisit only if wanted |
| `try-fristad` / `try-fristad-windows` | MIT / MIT | **Skip** | cut in scope decisions (#13) |
| `fristad-mac-installer` / `-mac-pkgs` | MIT / MIT | **Skip** | Apple Silicon cut (#13) |
| `fristad-zsh` / `fristad-fish` | MIT / MIT | **Consume/adapt trivially** | shell configs, rebrand strings to Fristad |
| `fristad-local-ai` | MIT | **Skip** | agent layer cut (#13) |
| `fristad-hyprland-titlebars` | BSD-3-Clause | **Consume upstream** | hyprbars fork; attribution required (BSD-3-Clause notice) |
| `mesa` (integration branch) | **No LICENSE** (404; stock mirror of freedesktop Mesa) | **Don't fork** | consume Arch mesa; patches only via Gems if needed |
| `openpgpkey`, `homebrew-mac` | **No LICENSE** / **No LICENSE** (404) | **Replace/skip** | Gems key already published; no mac tap |
| ~40 first-party oma- apps | MIT or `other` (e.g. `folio`, `fantasi`, `flowtunes`); none no-LICENSE | **Skip all** | no oma- apps at all (#4) |
| basecamp hey/basecamp plugins | not in `omacom` (37signals) | **Skip** | 37signals products; no plugin system anyway |
| archived (`omakub`, `omaterm`, `omamac`, …) | mostly **No LICENSE** | **Skip** | historical |

Note on the oma- app row: #4's triage lists 29 first-party app/tool repos in `omacom` (`omacut`, `omasnap`, `fristad-splashd`, `fristad-boot-secure`, `omawrite`, `folio`, `hype`, `monologue`, `signed`, `omacalc`, `omareel`, `gliff`, `ttfx`, `plain`, `fantasi`, `flowtunes`, `omaview`, `omafind`, `fristad-dictation`, `fristad-audio-tuner`, `fristad-ui`, `omamox`, `fristad-android-control`, `fristad-screensaver`, `fristad-speedtest`, `fristad-tiny-launcher`, `fristad-tiny-status`, `fristad-tiny-background`, `fristad-theme-sync`), plus the dropped radio/speedtest endpoints. All are skipped regardless of license status.

## Explicit no-LICENSE register

Repos in the verdict table with no detectable LICENSE file (GitHub license API returns 404), so they are never lifted:

- `fristad-mirror` — skipped anyway (#7); note that issue #3's table did not mark this one explicitly.
- `fristad-site` — skipped (#11).
- `fristad-plugin-registry` — skipped (#10).
- `mesa` — stock mirror; consume Arch `mesa` instead.
- `openpgpkey`, `homebrew-mac` — replaced by Gems key; no mac tap.
- Other no-LICENSE repos in the org include archived and historical projects (`omakub`, `omaterm`, `omamac`, `omadots`, `fristad-mac`, `fristad-lotr-theme`, `fristad-amiga-screensaver`, `fristad-configurator`, `fristad-lazyvim`, `fristad-synthwave84-theme`, `omacon`, `asdcontrol-git`, `radio.fristad.org`, `shim-review`, `owe`, `wecanfixeverything`, `website`, and others) — 34 of the 113 `omacom` repos have no LICENSE at all. All of these are out of scope.

`fristad-themes-backgrounds`, `-loops`, and `-intros` do have repo-level MIT licenses, so they are not in the no-LICENSE register. The open question is asset-level provenance, tracked below.

## Work checklist for this repo (issue #3)

- [x] **Record per-repo license check before any code import beyond core** — done in the table above. `fristad-iso` (MIT) is verified ahead of #8, but its license must be re-checked when #8 begins importing code. When #6 adapts recipes from `fristad-pkgs` into Gems, check each individual package's upstream license, not just the `fristad-pkgs` repo license.
- [x] **Delete/ignore upstream CI that assumes omacom infra** — documented here as an explicit ignore list for #12; CI files are not changed in this PR. In the imported baseline these upstream assumptions are:
  - `.github/workflows/test.yml`: `SITE: https://nightly.fristad.org` (upstream release metadata/VM image), `repository: omacom/fristad-pkgs` checkout, and `sed -i "1i Server = https://mirror.fristad.org/..."` (skipped mirror).
  - `.github/ci-qemu/Dockerfile`: `mirror.fristad.org` pacman mirror (superseded by public Arch mirrors, #7).
  - `.github/workflows/ci-qemu-image.yml`: stale comment referring to `ghcr.io/omacom/fristad-ci-qemu:latest` (the actual `REGISTRY_IMAGE` is already `ghcr.io/huntedraven7/fristad-ci-qemu`).
  - `.github/ISSUE_TEMPLATE/config.yml` and `.github/SECURITY.md`: links to `omacom/fristad` discussions/issues and `fristad.org` security contacts (handled by #5 / #11 / #12 rebrand).
  - `.github/workflows/visual-evidence.yml`: gates on `github.event.pull_request.user.type != 'Bot'` (normal GitHub Actions bot guard, not omacom infra; keep unless #12 replaces it).
- [ ] **Grep gate** — tracked by #12, not implemented here. Once #5's rename and the #4/#7/#10/#11/#13 excisions land, #12's grep gate should assert that no references to skipped repos' services (mirror, catalog, marketplace, manual endpoints) remain in the shipped tree. Baseline hits that the gate will need to account for include `mirror.fristad.org`, `stable-mirror.fristad.org`, `rc-mirror.fristad.org`, `arm-*-mirror.fristad.org`, `nightly.fristad.org`, `logs.fristad.org`, `geo.fristad.org`, `ntp.fristad.org`, `radio.fristad.org`, `plugins.fristad.org`, and `fristad.org/themes/` / `fristad.org/manual/`. Per #7 and #13, geo/logs/speed/radio/ntp endpoints are cut along with the mirror and catalogs, so all of these are gate targets rather than kept services.

## Open blockers / questions

- **Wallpaper/background asset licenses (`fristad-themes-backgrounds`, `-loops`, `-intros`)** — audit before bundling any (#10). GitHub reports MIT at the repo level, but individual wallpaper and video assets have unverified provenance; public v1 requires verified-license assets or Fristad's own backgrounds. This is the one unsettled product/legal question from issue #3.
