# Massive PR coverage map

Edward asked for one massive PR for all open issues, fixing and building everything. This map is the honest state: implemented here, already covered on main (issue left open for Edward to close), or blocked on a decision/external gate.

## Implemented in this PR

- #84 server image: `fristad-server` + `fristad-server-nvidia` in the variant matrix (6 variants, 12 CI cells), headless package list, sshd key-only + Docker overlay applied only to server variants, `ujust.d/server.just`, `docs/server.md` with open defaults for veto (rootful Docker, no docker.sock to agent container, Dokploy via SSH tunnel only, Tailscale opt-in, no inference).
- #86 scoreboards: `scripts/scoreboard.py` parity + freshness with gates, tests, docs, ujust recipes.
- #87 receipts: `scripts/receipt.py` update receipts + config drift scan/revert (dry-run default), tests, docs, ujust recipes.
- #88 launcher as settings: `scripts/launcher-index.py` fuzzy index over ujust recipes + toggles, tests, docs, ujust recipes.
- #89 timeline + workspaces: `scripts/timeline.py` unified Snapper/bootc timeline and workspace project schema/save/restore-plan, tests, docs, ujust recipes.

## Already covered on main, issues not closed

#9, #27, #30, #31, #36, #40, #42, #48, #49, #50, #57, #58, #60, #74, #75, #76, #77, #78, #79, #80, #81, #82 were covered by merged work including PR #83 (bootc monorepo, common layer, evidence machinery, gaming matrix, freshness, ADRs) and Edward/agent merges. Closing them is Edward's call; this PR does not close issues automatically.

## Not implementable here

- #56 CI lint findings: warn-and-issue by design; findings need triage, not a blanket fix.
- #85 Renovate Dependency Dashboard: bot-owned; major Go module update (bubbletea/lipgloss v2) needs a deliberate migration, not an unattended bump.
- Workflow-file changes and publishing variables: GitHub App lacks workflows permission; Edward/agent activates.
- Server promotion green criteria: server variants are in the build matrix but not yet in `images/green-criteria.json`; promotion criteria for headless variants need Edward's decision before stable promotion.
- Scoreboard/receipt CI wiring and status-page publishing: tools and schemas land here; wiring into workflows is a follow-up because workflow edits are permission-blocked.
