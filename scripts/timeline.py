#!/usr/bin/env python3
"""Unify system history into one timeline, and validate workspaces (#89).

Fristad has two rollback stories that users experience as one question --
"what changed, and what can I go back to?":

* Snapper snapshots on the mutable Arch track, and
* bootc deployments (booted / rollback / staged) on the image track.

This script normalises JSON from both (``snapper --jsonout list`` and
``bootc status --json``; simpler hand-written shapes are accepted too, see
``docs/launcher-timeline.md``) into one sorted timeline document. It is
read-only: it never creates, deletes, boots or rolls back anything, and
the rollback action stays with ``ujust restore-snapshot`` / bootc itself.

It also owns the workspace-project save/restore schema: a JSON document
describing a project's workspaces and the windows/apps in each, validated
strictly on save and on load. "Restore" emits a *plan* (the commands that
would run, per workspace) rather than launching anything, so a caller can
show it, diff it, or execute it under its own policy.

    python3 scripts/timeline.py timeline --snapper snapper.json --bootc bootc.json
    python3 scripts/timeline.py timeline --snapper - < snapper.json
    python3 scripts/timeline.py workspace validate project.json
    python3 scripts/timeline.py workspace save --input draft.json --output project.json
    python3 scripts/timeline.py workspace restore project.json --json

Exit status: 0 on success, 2 on bad input.
"""

import argparse
import json
import os
import re
import sys
import tempfile
from datetime import datetime, timezone
from pathlib import Path

TIMELINE_VERSION = 1
WORKSPACE_VERSION = 1

_SLUG = re.compile(r"^[a-z0-9][a-z0-9_-]*$")


# --------------------------------------------------------------------------
# Timestamps
# --------------------------------------------------------------------------

def parse_timestamp(value):
    """Parse a timestamp to an aware UTC datetime, or None if absent.

    Accepts ISO 8601 (with ``Z`` or an offset), Snapper's
    ``YYYY-MM-DD HH:MM:SS`` local-naive form (treated as UTC for ordering;
    the original string is kept in metadata), and epoch seconds.
    Anything else raises ValueError -- a silently mis-sorted timeline is
    worse than a loud failure.
    """
    if value is None or value == "":
        return None
    if isinstance(value, (int, float)) and not isinstance(value, bool):
        return datetime.fromtimestamp(value, tz=timezone.utc)
    if not isinstance(value, str):
        raise ValueError(f"timestamp must be a string or epoch, got {value!r}")
    text = value.strip()
    try:
        parsed = datetime.fromisoformat(text.replace("Z", "+00:00"))
    except ValueError:
        try:
            parsed = datetime.strptime(text, "%Y-%m-%d %H:%M:%S")
        except ValueError:
            raise ValueError(f"unparseable timestamp: {value!r}") from None
    if parsed.tzinfo is None:
        parsed = parsed.replace(tzinfo=timezone.utc)
    return parsed.astimezone(timezone.utc)


def _iso(moment):
    return moment.isoformat().replace("+00:00", "Z") if moment else None


# --------------------------------------------------------------------------
# Snapper input
# --------------------------------------------------------------------------

def parse_snapper(data):
    """Normalise snapper JSON into timeline entries.

    Accepted shapes: ``snapper --jsonout list`` output
    (``{"root": [{...}, ...]}``, keyed by config name), ``{"snapshots":
    [...]}``, or a bare list. Snapshot 0 (the live root) is skipped: it
    is not a point you can roll back *to* distinctly from now.
    """
    if isinstance(data, dict) and "snapshots" in data:
        groups = {"root": data["snapshots"]}
    elif isinstance(data, dict):
        groups = data
    elif isinstance(data, list):
        groups = {"root": data}
    else:
        raise ValueError("snapper input must be an object or a list")
    entries = []
    for config, snapshots in sorted(groups.items()):
        if not isinstance(snapshots, list):
            raise ValueError(f"snapper config {config!r}: must be a list")
        for index, snap in enumerate(snapshots):
            where = f"snapper[{config}][{index}]"
            if not isinstance(snap, dict):
                raise ValueError(f"{where}: must be an object")
            number = snap.get("number", snap.get("id"))
            if isinstance(number, bool) or not isinstance(number, int):
                raise ValueError(f"{where}: 'number' must be an integer")
            if number == 0:
                continue
            moment = parse_timestamp(snap.get("date", snap.get("timestamp")))
            description = snap.get("description") or ""
            if not isinstance(description, str):
                raise ValueError(f"{where}: 'description' must be a string")
            entries.append({
                "id": f"snapper:{config}:{number}",
                "kind": "snapper",
                "timestamp": _iso(moment),
                "title": f"Snapshot {number}" + (f" — {description}" if description else ""),
                "description": description,
                "rollback": True,
                "current": False,
                "metadata": {
                    "config": config,
                    "number": number,
                    "cleanup": snap.get("cleanup"),
                    "userdata": snap.get("userdata") or {},
                    "raw_date": snap.get("date"),
                },
            })
    return entries


# --------------------------------------------------------------------------
# bootc input
# --------------------------------------------------------------------------

def _bootc_entry(role, deployment):
    if not isinstance(deployment, dict):
        raise ValueError(f"bootc {role}: deployment must be an object or null")
    image = deployment.get("image") or {}
    if isinstance(image, str):
        image = {"image": image}
    if not isinstance(image, dict):
        raise ValueError(f"bootc {role}: 'image' must be an object")
    reference = image.get("image") or deployment.get("image_reference") or ""
    digest = image.get("digest") or deployment.get("digest") or ""
    moment = parse_timestamp(
        deployment.get("timestamp", deployment.get("created")))
    label = {"booted": "Current deployment",
             "rollback": "Rollback deployment",
             "staged": "Staged deployment"}.get(role, f"{role} deployment")
    return {
        "id": f"bootc:{role}:{digest or reference or 'unknown'}",
        "kind": "bootc",
        "timestamp": _iso(moment),
        "title": label + (f" — {reference}" if reference else ""),
        "description": reference,
        "rollback": role == "rollback",
        "current": role == "booted",
        "metadata": {
            "role": role,
            "image": reference,
            "digest": digest,
            "version": deployment.get("version")
                       or image.get("version"),
            "incompatible": bool(deployment.get("incompatible", False)),
        },
    }


def parse_bootc(data):
    """Normalise bootc JSON into timeline entries.

    Accepted shapes: ``bootc status --json``
    (``{"status": {"booted": {...}, "rollback": {...}|null,
    "staged": {...}|null}}``), the same without the ``status`` wrapper,
    ``{"deployments": [{"role": "booted", ...}, ...]}``, or a bare list
    of deployments (first is booted, second rollback, rest staged --
    the order ``bootc status`` prints them in).
    """
    if isinstance(data, dict) and isinstance(data.get("status"), dict):
        data = data["status"]
    entries = []
    if isinstance(data, dict) and "deployments" in data:
        data = data["deployments"]
    if isinstance(data, list):
        roles = ["booted", "rollback", "staged"]
        for index, deployment in enumerate(data):
            if not isinstance(deployment, dict):
                raise ValueError(f"bootc deployments[{index}]: must be an object")
            role = deployment.get("role") or (
                roles[index] if index < len(roles) else "staged")
            entries.append(_bootc_entry(role, deployment))
        return entries
    if isinstance(data, dict):
        for role in ("booted", "rollback", "staged"):
            deployment = data.get(role)
            if deployment is not None:
                entries.append(_bootc_entry(role, deployment))
        if not entries and data:
            raise ValueError(
                "bootc input has no booted/rollback/staged deployment")
        return entries
    raise ValueError("bootc input must be an object or a list")


# --------------------------------------------------------------------------
# Unified timeline
# --------------------------------------------------------------------------

def unify(*entry_groups):
    """Merge entry groups into one timeline document, newest first.

    Entries are deduplicated by id (first occurrence wins, so callers can
    layer fresher data first). Undated entries (a bootc deployment with
    no timestamp) sort after dated ones rather than pretending to be
    epoch-old; among themselves, current before rollback before staged.
    """
    seen = set()
    entries = []
    for group in entry_groups:
        for entry in group:
            if entry["id"] in seen:
                continue
            seen.add(entry["id"])
            entries.append(entry)
    role_rank = {"booted": 0, "rollback": 1, "staged": 2}

    def sort_key(entry):
        moment = parse_timestamp(entry["timestamp"])
        return (
            moment is None,
            -(moment.timestamp()) if moment else 0,
            role_rank.get(entry["metadata"].get("role"), 3),
            entry["id"],
        )

    entries.sort(key=sort_key)
    return {"version": TIMELINE_VERSION, "entries": entries}


# --------------------------------------------------------------------------
# Workspace project schema
# --------------------------------------------------------------------------

def validate_workspace(data):
    """Validate a workspace-project document; return it normalised.

    Raises ValueError listing *every* problem found, so a hand-edited
    file can be fixed in one pass. Unknown fields are rejected: a typo'd
    key that silently does nothing on restore is the failure mode this
    schema exists to prevent.
    """
    errors = []

    def fail(message):
        errors.append(message)

    if not isinstance(data, dict):
        raise ValueError("workspace document must be an object")
    for key in data:
        if key not in ("version", "project", "name", "root", "workspaces"):
            fail(f"unknown top-level field {key!r}")
    version = data.get("version", WORKSPACE_VERSION)
    if version != WORKSPACE_VERSION:
        fail(f"version must be {WORKSPACE_VERSION}, got {version!r}")

    project = data.get("project", data)
    if not isinstance(project, dict):
        fail("'project' must be an object")
        project = {}
    else:
        for key in project:
            if key not in ("name", "root", "workspaces", "version"):
                fail(f"unknown project field {key!r}")
    name = project.get("name")
    if not isinstance(name, str) or not _SLUG.match(name or ""):
        fail("project 'name' must be a slug like 'fristad-dev'")
    root = project.get("root")
    if root is not None and (not isinstance(root, str) or not root):
        fail("project 'root' must be a non-empty path string")

    workspaces = project.get("workspaces")
    if not isinstance(workspaces, list) or not workspaces:
        fail("project 'workspaces' must be a non-empty list")
        workspaces = []
    normalised_workspaces = []
    seen_ids = set()
    for w_index, workspace in enumerate(workspaces):
        where = f"workspaces[{w_index}]"
        if not isinstance(workspace, dict):
            fail(f"{where}: must be an object")
            continue
        for key in workspace:
            if key not in ("id", "name", "monitor", "layout", "windows"):
                fail(f"{where}: unknown field {key!r}")
        ws_id = workspace.get("id", workspace.get("name"))
        if isinstance(ws_id, bool) or not isinstance(ws_id, (int, str)) \
                or (isinstance(ws_id, str) and not ws_id):
            fail(f"{where}: 'id' must be an integer or non-empty string")
            ws_id = w_index + 1
        if ws_id in seen_ids:
            fail(f"{where}: duplicate workspace id {ws_id!r}")
        seen_ids.add(ws_id)
        for field in ("name", "monitor", "layout"):
            value = workspace.get(field)
            if value is not None and not isinstance(value, str):
                fail(f"{where}: {field!r} must be a string")
        windows = workspace.get("windows", [])
        if not isinstance(windows, list):
            fail(f"{where}: 'windows' must be a list")
            windows = []
        normalised_windows = []
        for win_index, window in enumerate(windows):
            win_where = f"{where}.windows[{win_index}]"
            if not isinstance(window, dict):
                fail(f"{win_where}: must be an object")
                continue
            for key in window:
                if key not in ("app", "command", "title", "cwd", "args"):
                    fail(f"{win_where}: unknown field {key!r}")
            app = window.get("app")
            command = window.get("command")
            if app is not None and (not isinstance(app, str) or not app):
                fail(f"{win_where}: 'app' must be a non-empty string")
            if command is not None and (not isinstance(command, str)
                                        or not command):
                fail(f"{win_where}: 'command' must be a non-empty string")
            if not app and not command:
                fail(f"{win_where}: needs 'app' or 'command'")
            args = window.get("args", [])
            if not isinstance(args, list) or not all(
                    isinstance(a, str) for a in args):
                fail(f"{win_where}: 'args' must be a list of strings")
                args = []
            for field in ("title", "cwd"):
                value = window.get(field)
                if value is not None and not isinstance(value, str):
                    fail(f"{win_where}: {field!r} must be a string")
            normalised_windows.append({
                "app": app,
                "command": command or app,
                "title": window.get("title"),
                "cwd": window.get("cwd") or root,
                "args": args,
            })
        normalised_workspaces.append({
            "id": ws_id,
            "name": workspace.get("name"),
            "monitor": workspace.get("monitor"),
            "layout": workspace.get("layout"),
            "windows": normalised_windows,
        })

    if errors:
        raise ValueError("invalid workspace document:\n  - "
                         + "\n  - ".join(errors))
    return {
        "version": WORKSPACE_VERSION,
        "project": {
            "name": name,
            "root": root,
            "workspaces": normalised_workspaces,
        },
    }


def save_workspace(data, path):
    """Validate then atomically write a workspace document to ``path``."""
    document = validate_workspace(data)
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp_name = tempfile.mkstemp(dir=str(path.parent),
                                    prefix=path.name + ".", suffix=".tmp")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            json.dump(document, handle, indent=2, sort_keys=True)
            handle.write("\n")
        os.replace(tmp_name, path)
    except BaseException:
        try:
            os.unlink(tmp_name)
        except OSError:
            pass
        raise
    return document


def load_workspace(path):
    """Read and validate a workspace document from ``path``."""
    try:
        data = json.loads(Path(path).read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise ValueError(f"cannot read workspace document: {exc}") from exc
    return validate_workspace(data)


def restore_plan(document):
    """Turn a validated document into an ordered restore plan.

    The plan is data, not execution: one step per window with the argv a
    caller would run and the workspace it belongs on. Executing it (and
    deciding how windows are placed) is the compositor caller's policy.
    """
    document = validate_workspace(document)
    project = document["project"]
    steps = []
    for workspace in project["workspaces"]:
        for window in workspace["windows"]:
            steps.append({
                "workspace": workspace["id"],
                "monitor": workspace["monitor"],
                "layout": workspace["layout"],
                "argv": [window["command"], *window["args"]],
                "cwd": window["cwd"],
                "title": window["title"],
            })
    return {"version": WORKSPACE_VERSION, "project": project["name"],
            "root": project["root"], "steps": steps}


# --------------------------------------------------------------------------
# CLI
# --------------------------------------------------------------------------

def _read_json(source, label):
    try:
        text = sys.stdin.read() if source == "-" else \
            Path(source).read_text(encoding="utf-8")
        return json.loads(text)
    except (OSError, json.JSONDecodeError) as exc:
        raise ValueError(f"cannot read {label} JSON: {exc}") from exc


def main(argv=None):
    parser = argparse.ArgumentParser(
        description="Unified Snapper/bootc timeline and workspace projects.")
    sub = parser.add_subparsers(dest="command", required=True)

    timeline = sub.add_parser("timeline", help="unify snapper/bootc history")
    timeline.add_argument("--snapper", help="snapper JSON file (or - for stdin)")
    timeline.add_argument("--bootc", help="bootc status JSON file (or -)")
    timeline.add_argument("--json", action="store_true")

    workspace = sub.add_parser("workspace", help="workspace project documents")
    workspace_sub = workspace.add_subparsers(dest="action", required=True)
    validate = workspace_sub.add_parser("validate")
    validate.add_argument("file")
    save = workspace_sub.add_parser("save")
    save.add_argument("--input", required=True)
    save.add_argument("--output", required=True)
    restore = workspace_sub.add_parser("restore",
                                       help="print the restore plan (no execution)")
    restore.add_argument("file")
    restore.add_argument("--json", action="store_true")

    args = parser.parse_args(argv)
    try:
        if args.command == "timeline":
            if not args.snapper and not args.bootc:
                raise ValueError(
                    "give at least one of --snapper / --bootc")
            groups = []
            if args.snapper:
                groups.append(parse_snapper(_read_json(args.snapper, "snapper")))
            if args.bootc:
                groups.append(parse_bootc(_read_json(args.bootc, "bootc")))
            document = unify(*groups)
            if args.json:
                print(json.dumps(document, indent=2, sort_keys=True))
            else:
                for entry in document["entries"]:
                    when = entry["timestamp"] or "undated"
                    marker = " (rollback)" if entry["rollback"] else \
                        " (current)" if entry["current"] else ""
                    print(f"{when}  [{entry['kind']}] {entry['title']}{marker}")
            return 0

        if args.action == "validate":
            document = load_workspace(args.file)
            print(f"ok: {document['project']['name']} "
                  f"({len(document['project']['workspaces'])} workspace(s))")
            return 0
        if args.action == "save":
            document = save_workspace(_read_json(args.input, "workspace"),
                                      args.output)
            print(f"saved {document['project']['name']} to {args.output}")
            return 0
        if args.action == "restore":
            plan = restore_plan(load_workspace(args.file))
            if args.json:
                print(json.dumps(plan, indent=2, sort_keys=True))
            else:
                for step in plan["steps"]:
                    cwd = f" (cwd {step['cwd']})" if step["cwd"] else ""
                    print(f"workspace {step['workspace']}: "
                          f"{' '.join(step['argv'])}{cwd}")
            return 0
    except ValueError as exc:
        print(f"timeline: {exc}", file=sys.stderr)
        return 2
    return 2


if __name__ == "__main__":
    sys.exit(main())
