# Launcher settings index and unified timeline

Two read-only pieces of plumbing behind the launcher and history UI: a searchable index of every setting/action Fristad already exposes (#88), and one timeline unifying the two rollback stories — Snapper snapshots on the mutable track and bootc deployments on the image track — plus the workspace-project save/restore schema (#89). Neither script changes system state: the index only reads recipe files and a registry, the timeline only normalises JSON it is handed, and workspace "restore" emits a plan for a caller to execute under its own policy rather than launching windows itself.

## Launcher index (`scripts/launcher-index.py`)

The index is built from sources of truth that already exist, so it cannot drift from the real command surface: every recipe in `ujust.d/*.just` (name, parameters, and the one-line `#` comment above it as the description — the same convention `ujust --list` and `docs/ujust-catalogue.md` use, with the file stem as the category), and the feature toggles. Toggles come from a registry JSON document when one is supplied with `--toggles`, and are otherwise discovered from `bin/fristad-toggle-*` (excluding the `enabled`/`disabled` query helpers) so a bare checkout still indexes completely.

The toggles registry is a list, or an object with a `toggles` list. Each entry needs a slug `id` (or `name`); `description`, `category`, `command` (default `fristad-toggle <id>`), boolean `default`, and extra `keywords` are optional. Duplicate ids, non-slug ids, and wrongly typed fields are hard errors (exit 2), never silent skips — a dropped toggle is a setting the launcher cannot find.

```json
{"toggles": [{"id": "nightlight", "description": "Warm colours at night", "default": false, "keywords": ["blue-light"]}]}
```

Search (`ujust search-settings <query>`, or the script directly) is a deterministic fuzzy matcher with no dependencies: exact name beats name prefix beats name substring beats keyword hit beats subsequence match (word-boundary and consecutive characters score higher, so `csnap` finds `create-snapshot`). Ties break on kind, category, then name, so the launcher UI and the CLI rank identically. `--kind recipe|toggle` filters, `--limit` caps results, and `--json` (also `ujust launcher-index`) emits the versioned index document — `{version, query, results}` where each entry carries `id` (`recipe:<name>` / `toggle:<id>`), `kind`, `name`, `title`, `description`, `category`, `command`, `params`, `source`, `keywords`, and a `score` when searching. A UI should render `title`/`description` and run `command`; it should not maintain its own catalogue.

## Unified timeline (`scripts/timeline.py timeline`)

Inputs are JSON files (or `-` for stdin), at least one of `--snapper` / `--bootc`:

- Snapper: `snapper --jsonout list` output keyed by config name (`{"root": [...]}`), or `{"snapshots": [...]}`, or a bare list. Snapshot 0, the live root, is skipped because it is not a distinct rollback point. Snapper's naive `YYYY-MM-DD HH:MM:SS` dates are treated as UTC for ordering, with the raw string kept in metadata.
- bootc: `bootc status --json` (`{"status": {"booted": ..., "rollback": ..., "staged": ...}}`), the same without the `status` wrapper, `{"deployments": [...]}`, or a bare list in printed order (booted, rollback, staged). Image reference and digest are extracted; deployments usually carry no timestamp.

The output document is `{version, entries}`, newest first, deduplicated by entry id. Each entry has a stable `id` (`snapper:<config>:<number>`, `bootc:<role>:<digest>`), `kind`, ISO-8601 `timestamp` or `null`, `title`, `description`, `rollback` / `current` flags, and kind-specific `metadata`. Undated entries sort after dated ones (current before rollback before staged) rather than pretending to be epoch-old. Unparseable timestamps and malformed inputs fail with exit 2 instead of silently mis-sorting. Rolling back stays with the existing paths — `ujust restore-snapshot` and bootc itself; the timeline only answers "what changed, and what can I go back to?".

```sh
snapper --jsonout list > /tmp/snapper.json
bootc status --json > /tmp/bootc.json
ujust show-timeline --snapper /tmp/snapper.json --bootc /tmp/bootc.json
```

## Workspace projects (`scripts/timeline.py workspace`)

A workspace project document describes how a project's windows were arranged, so a session can be saved and later restored. The schema is version 1, validated strictly on save and on load, with every problem reported in one pass and unknown fields rejected — a typo'd key that silently does nothing on restore is exactly the failure this prevents.

```json
{
  "version": 1,
  "project": {
    "name": "fristad-dev",
    "root": "/home/user/Fristad",
    "workspaces": [
      {"id": 1, "name": "code", "layout": "dwindle", "windows": [
        {"app": "foot", "args": ["-e", "nvim"]},
        {"command": "firefox", "title": "docs"}
      ]},
      {"id": 2, "windows": [{"app": "btop"}]}
    ]
  }
}
```

Rules: `name` is a slug; `root` is an optional path that becomes each window's default `cwd`; `workspaces` is a non-empty list with unique `id`s (integer or string) and optional `name`/`monitor`/`layout`; each window needs an `app` or a `command`, with optional string-list `args`, `title`, and `cwd`. The flat shape without the `project` wrapper is also accepted and normalised to the wrapped form. `workspace save --input draft.json --output project.json` validates, normalises, and writes atomically (temp file plus rename, no partial documents); `workspace validate <file>` (also `ujust validate-workspace`) just checks.

`workspace restore <file>` (also `ujust restore-workspace`) prints the restore *plan* — one step per window with its workspace, monitor, layout, argv, cwd, and title, as text or `--json` — and launches nothing. Placing windows is compositor policy; the caller that owns the session decides whether and how to execute the plan.

## Tests

`test/bootc/test_launcher_timeline.py` covers recipe parsing against the real `ujust.d/` and `bin/` trees, registry validation, fuzzy ranking tiers, snapper/bootc normalisation and unification ordering, workspace validation/save/load round-trips, and both CLIs' exit codes.
