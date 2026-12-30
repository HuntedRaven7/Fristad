#!/usr/bin/env python3
"""Update receipts and config-drift scan/revert for Fristad (#87).

Two related records of "what changed, and can I put it back":

* An update receipt is one JSON object per update run: variant,
  channel, image digests before/after, snapshot taken, result, timing,
  and the package changes between two manifests when they are given.
  It is written atomically and never silently overwritten, so a receipt
  found on disk is the receipt that run produced.
* Config drift compares shipped defaults (``config/``, copied to
  ``~/.config``) against the user's copies by content hash: unchanged,
  modified, missing (shipped but absent), and extra (user-only).
  Reverting restores modified/missing files from the defaults.
  **Revert is a dry run by default**; nothing is written until
  ``--apply`` is passed, extra files are never deleted, and an applied
  revert first backs up every file it replaces.

Safety rules for revert: selected paths must be plain relative paths
(no absolute path, no ``..``); a symlink at the destination, or a
symlinked parent directory under the config root, is refused rather
than followed, so a revert cannot write outside the config tree.
That is deliberately stricter than ``fristad-refresh-config``, which
follows symlinks for symlink-managed dotfiles; use that for one known
file, this for a whole-tree reset.

Usage:
    receipt.py create --output PATH --variant fristad --channel stable
        [--digest-before sha256:...] [--digest-after sha256:...]
        [--snapshot ID] [--result success|failure|rolled-back|partial]
        [--started-at ISO] [--finished-at ISO] [--note TEXT]
        [--packages-before MANIFEST] [--packages-after MANIFEST]
        [--force]
    receipt.py show PATH
    receipt.py validate PATH
    receipt.py drift-scan   [--defaults DIR] [--config DIR]
    receipt.py drift-revert [--defaults DIR] [--config DIR]
        (defaults: the shipped config/ tree beside this script's repo
         root, and ~/.config)
        [--path REL ...] [--backup-dir DIR] [--apply]
    receipt.py ... --format json|text | --json     # default: text

Exit codes: 0 ok / no drift, 1 drift found (drift-scan only),
2 bad input or refused operation. Stdlib only.
"""

import argparse
import hashlib
import json
import os
import re
import shutil
import sys
import tempfile
from datetime import datetime, timezone
from pathlib import Path

SCHEMA_VERSION = 1
RESULTS = ("success", "failure", "rolled-back", "partial")
DIGEST_RE = re.compile(r"^sha256:[0-9a-f]{64}$")
DEFAULT_DEFAULTS = Path(__file__).resolve().parent.parent / "config"
DEFAULT_CONFIG = Path.home() / ".config"


class ReceiptError(ValueError):
    """Bad input, or an operation this tool refuses to perform."""


def parse_datetime(value, label="timestamp"):
    if isinstance(value, datetime):
        parsed = value
    elif isinstance(value, str) and value.strip():
        text = value.strip()
        try:
            parsed = datetime.fromisoformat(
                text.replace("Z", "+00:00") if text.endswith("Z") else text)
        except ValueError:
            raise ReceiptError("%s is not ISO-8601: %r" % (label, value))
    else:
        raise ReceiptError("%s must be an ISO-8601 string: %r" % (label, value))
    if parsed.tzinfo is None:
        parsed = parsed.replace(tzinfo=timezone.utc)
    return parsed.astimezone(timezone.utc)


def _iso(value):
    return value.isoformat().replace("+00:00", "Z") if value else None


# ---------------------------------------------------------------- receipts

def _manifest_versions(path):
    """name -> version from a JSON or ``name version`` text manifest.

    Deliberately a small duplicate of scoreboard.py's parser: each
    script stays standalone so it can be shipped and run on its own.
    """
    try:
        text = Path(path).read_text(encoding="utf-8")
    except OSError as exc:
        raise ReceiptError("cannot read %s: %s" % (path, exc))
    versions = {}
    if text.lstrip().startswith(("{", "[")):
        try:
            data = json.loads(text)
        except json.JSONDecodeError as exc:
            raise ReceiptError("%s is not valid JSON: %s" % (path, exc))
        if isinstance(data, dict):
            raw = next((data[k] for k in ("packages", "entries", "items")
                        if k in data), data)
        else:
            raw = data
        if isinstance(raw, dict):
            pairs = [(name, v.get("version") if isinstance(v, dict) else v)
                     for name, v in raw.items()
                     if name not in ("name", "variant", "generated_at")]
        elif isinstance(raw, list):
            pairs = [(item.get("name"), item.get("version"))
                     if isinstance(item, dict) else (item, item)
                     for item in raw]
        else:
            raise ReceiptError("%s: packages must be an object or list" % path)
    else:
        pairs = []
        for line in text.splitlines():
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            name, sep, version = line.partition("=")
            if not sep:
                parts = line.split(None, 1)
                if len(parts) != 2:
                    raise ReceiptError("%s: expected 'name version': %r"
                                       % (path, line))
                name, version = parts
            pairs.append((name.strip(), version.strip()))
    for name, version in pairs:
        if not name or version is None or str(version).strip() == "":
            raise ReceiptError("%s: entry without name/version: %r"
                               % (path, name))
        if name in versions:
            raise ReceiptError("%s: duplicate entry %r" % (path, name))
        versions[str(name)] = str(version)
    return versions


def package_changes(before, after):
    """Added/removed/changed between two name -> version maps."""
    return {
        "added": [{"name": n, "version": after[n]}
                  for n in sorted(after) if n not in before],
        "removed": [{"name": n, "version": before[n]}
                    for n in sorted(before) if n not in after],
        "changed": [{"name": n, "from": before[n], "to": after[n]}
                    for n in sorted(before)
                    if n in after and before[n] != after[n]],
        "unchanged_count": sum(1 for n in before
                               if n in after and before[n] == after[n]),
    }


def build_receipt(variant, channel, result="success", digest_before=None,
                  digest_after=None, snapshot=None, started_at=None,
                  finished_at=None, note=None, packages_before=None,
                  packages_after=None, now=None):
    """Build (but do not write) a validated update receipt dict."""
    if not variant or not str(variant).strip():
        raise ReceiptError("variant must be a non-empty string")
    if not channel or not str(channel).strip():
        raise ReceiptError("channel must be a non-empty string")
    if result not in RESULTS:
        raise ReceiptError("result must be one of %s" % (", ".join(RESULTS)))
    for label, digest in (("digest-before", digest_before),
                          ("digest-after", digest_after)):
        if digest is not None and not DIGEST_RE.match(digest):
            raise ReceiptError("%s must be sha256:<64 hex>: %r" % (label, digest))
    started = parse_datetime(started_at, "started-at") if started_at else None
    finished = parse_datetime(finished_at, "finished-at") if finished_at else None
    if started and finished and finished < started:
        raise ReceiptError("finished-at is before started-at")
    created = parse_datetime(now, "now") if now else datetime.now(timezone.utc)
    receipt = {
        "schema_version": SCHEMA_VERSION,
        "kind": "fristad-update-receipt",
        "created_at": _iso(created),
        "variant": str(variant).strip(),
        "channel": str(channel).strip(),
        "result": result,
        "digest_before": digest_before,
        "digest_after": digest_after,
        "snapshot": snapshot,
        "started_at": _iso(started),
        "finished_at": _iso(finished),
        "duration_seconds": round((finished - started).total_seconds(), 3)
        if started and finished else None,
        "note": note,
        "packages": None,
    }
    if packages_before is not None or packages_after is not None:
        if packages_before is None or packages_after is None:
            raise ReceiptError("packages-before and packages-after go together")
        before = _manifest_versions(packages_before)
        after = _manifest_versions(packages_after)
        receipt["packages"] = dict(
            package_changes(before, after),
            before_count=len(before), after_count=len(after))
    # Content-derived id: same run recorded twice is recognisably the
    # same receipt, and no randomness is needed to mint one.
    canonical = json.dumps(receipt, sort_keys=True).encode("utf-8")
    receipt["id"] = hashlib.sha256(canonical).hexdigest()[:16]
    return receipt


def validate_receipt(receipt):
    """Return errors in a receipt dict; empty means usable."""
    errors = []
    if not isinstance(receipt, dict):
        return ["receipt must be a JSON object"]
    if receipt.get("kind") != "fristad-update-receipt":
        errors.append("kind must be 'fristad-update-receipt'")
    if receipt.get("schema_version") != SCHEMA_VERSION:
        errors.append("schema_version must be %d" % SCHEMA_VERSION)
    for field in ("variant", "channel", "created_at"):
        if not receipt.get(field):
            errors.append("%s is required" % field)
    if receipt.get("result") not in RESULTS:
        errors.append("result must be one of %s" % (", ".join(RESULTS)))
    for field in ("digest_before", "digest_after"):
        value = receipt.get(field)
        if value is not None and not (isinstance(value, str)
                                      and DIGEST_RE.match(value)):
            errors.append("%s must be sha256:<64 hex> or null" % field)
    for field in ("created_at", "started_at", "finished_at"):
        if receipt.get(field):
            try:
                parse_datetime(receipt[field], field)
            except ReceiptError as exc:
                errors.append(str(exc))
    return errors


def write_receipt(receipt, output, force=False):
    """Write a receipt atomically; refuse to overwrite without force."""
    errors = validate_receipt(receipt)
    if errors:
        raise ReceiptError("; ".join(errors))
    output = Path(output)
    if output.exists() and not force:
        raise ReceiptError("%s already exists (pass --force to replace it)"
                           % output)
    output.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=str(output.parent),
                               prefix=output.name + ".", suffix=".tmp")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            json.dump(receipt, handle, indent=2, sort_keys=True)
            handle.write("\n")
        os.replace(tmp, output)
    except BaseException:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise
    return output


def load_receipt(path):
    try:
        data = json.loads(Path(path).read_text(encoding="utf-8"))
    except OSError as exc:
        raise ReceiptError("cannot read %s: %s" % (path, exc))
    except json.JSONDecodeError as exc:
        raise ReceiptError("%s is not valid JSON: %s" % (path, exc))
    errors = validate_receipt(data)
    if errors:
        raise ReceiptError("%s: %s" % (path, "; ".join(errors)))
    return data


def render_receipt(receipt):
    lines = [
        "Update receipt %s: %s (%s channel) — %s"
        % (receipt.get("id", "?"), receipt["variant"], receipt["channel"],
           receipt["result"]),
        "  created: %s" % receipt["created_at"],
    ]
    if receipt.get("digest_before") or receipt.get("digest_after"):
        lines.append("  digest: %s -> %s"
                     % (receipt.get("digest_before") or "(none)",
                        receipt.get("digest_after") or "(none)"))
    if receipt.get("snapshot"):
        lines.append("  snapshot: %s" % receipt["snapshot"])
    if receipt.get("duration_seconds") is not None:
        lines.append("  duration: %ss" % receipt["duration_seconds"])
    if receipt.get("note"):
        lines.append("  note: %s" % receipt["note"])
    packages = receipt.get("packages")
    if packages:
        lines.append("  packages: %d -> %d (+%d -%d ~%d, %d unchanged)"
                     % (packages["before_count"], packages["after_count"],
                        len(packages["added"]), len(packages["removed"]),
                        len(packages["changed"]), packages["unchanged_count"]))
        for row in packages["changed"]:
            lines.append("    changed: %s %s -> %s"
                         % (row["name"], row["from"], row["to"]))
        for row in packages["added"]:
            lines.append("    added: %s %s" % (row["name"], row["version"]))
        for row in packages["removed"]:
            lines.append("    removed: %s %s" % (row["name"], row["version"]))
    return "\n".join(lines) + "\n"


# ------------------------------------------------------------- config drift

def _hash_file(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(65536), b""):
            digest.update(chunk)
    return digest.hexdigest()


def _tree(root, label):
    """relative path -> {sha256|symlink target} for files under root.

    Symlinked directories are recorded, never descended into.
    """
    root = Path(root)
    if not root.is_dir():
        raise ReceiptError("%s is not a directory: %s" % (label, root))
    found = {}
    for dirpath, dirnames, filenames in os.walk(root, followlinks=False):
        dirnames.sort()
        for name in list(dirnames):
            path = Path(dirpath) / name
            if path.is_symlink():
                found[str(path.relative_to(root))] = {
                    "type": "symlink", "target": os.readlink(path)}
                dirnames.remove(name)
        for name in sorted(filenames):
            path = Path(dirpath) / name
            rel = str(path.relative_to(root))
            if path.is_symlink():
                found[rel] = {"type": "symlink", "target": os.readlink(path)}
            else:
                found[rel] = {"type": "file", "sha256": _hash_file(path)}
    return found


def scan_drift(defaults, config):
    """Compare shipped defaults against user config; return the report."""
    shipped = _tree(defaults, "defaults")
    user = _tree(config, "config")
    unchanged, modified, missing, extra = [], [], [], []
    for rel in sorted(shipped):
        if rel not in user:
            missing.append(rel)
        elif shipped[rel] == user[rel]:
            unchanged.append(rel)
        else:
            modified.append({
                "path": rel,
                "default": shipped[rel],
                "config": user[rel],
            })
    extra = sorted(rel for rel in user if rel not in shipped)
    return {
        "defaults": str(defaults),
        "config": str(config),
        "unchanged": unchanged,
        "modified": modified,
        "missing": missing,
        "extra": extra,
        "drift_count": len(modified) + len(missing),
        "has_drift": bool(modified or missing),
    }


def _check_relative(rel):
    path = Path(rel)
    if path.is_absolute() or ".." in path.parts or not path.parts \
            or str(path) == ".":
        raise ReceiptError("path must be a plain relative path: %r" % rel)
    return str(path)


def plan_revert(defaults, config, paths=None):
    """Files a revert would restore: modified + missing (or a subset)."""
    report = scan_drift(defaults, config)
    restorable = sorted([row["path"] for row in report["modified"]]
                        + report["missing"])
    if paths:
        selected = [_check_relative(p) for p in paths]
        unknown = [p for p in selected if p not in restorable]
        if unknown:
            raise ReceiptError(
                "not modified or missing, nothing to revert: %s"
                % ", ".join(sorted(unknown)))
        restorable = sorted(set(selected))
    actions = []
    for rel in restorable:
        kind = "missing" if rel in report["missing"] else "modified"
        actions.append({"path": rel, "action": "restore", "reason": kind})
    return report, actions


def _refuse_symlink_escape(config_root, rel):
    """Refuse if any existing component of config/rel is a symlink."""
    current = Path(config_root)
    for part in Path(rel).parts:
        current = current / part
        if current.is_symlink():
            raise ReceiptError(
                "refusing to revert through a symlink: %s" % current)
        if not current.exists():
            break


def apply_revert(defaults, config, actions, backup_dir=None, now=None):
    """Restore planned files from defaults, backing up replaced files."""
    defaults, config = Path(defaults), Path(config)
    # Validate everything before writing anything.
    for action in actions:
        _check_relative(action["path"])
        _refuse_symlink_escape(config, action["path"])
        source = defaults / action["path"]
        if source.is_symlink() or not source.is_file():
            raise ReceiptError("default is not a regular file: %s" % source)
    if backup_dir is None:
        stamp = (parse_datetime(now, "now") if now
                 else datetime.now(timezone.utc)).strftime("%Y%m%dT%H%M%SZ")
        backup_dir = config.parent / (".fristad-config-backup-" + stamp)
    backup_dir = Path(backup_dir)
    backed_up, restored = [], []
    for action in actions:
        rel = action["path"]
        source, dest = defaults / rel, config / rel
        if dest.exists():
            backup = backup_dir / rel
            backup.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(dest, backup)
            backed_up.append(rel)
        dest.parent.mkdir(parents=True, exist_ok=True)
        fd, tmp = tempfile.mkstemp(dir=str(dest.parent),
                                   prefix=dest.name + ".", suffix=".tmp")
        try:
            with os.fdopen(fd, "wb") as out, open(source, "rb") as inp:
                shutil.copyfileobj(inp, out)
            shutil.copymode(source, tmp)
            os.replace(tmp, dest)
        except BaseException:
            try:
                os.unlink(tmp)
            except OSError:
                pass
            raise
        restored.append(rel)
    return {"backup_dir": str(backup_dir) if backed_up else None,
            "backed_up": backed_up, "restored": restored}


def revert_drift(defaults, config, paths=None, apply=False,
                 backup_dir=None, now=None):
    """Plan a revert; write only when ``apply`` is true (dry-run default)."""
    report, actions = plan_revert(defaults, config, paths=paths)
    result = {
        "defaults": str(defaults),
        "config": str(config),
        "dry_run": not apply,
        "actions": actions,
        "extra_kept": report["extra"],
        "backup_dir": None,
        "backed_up": [],
        "restored": [],
    }
    if apply and actions:
        result.update(apply_revert(defaults, config, actions,
                                   backup_dir=backup_dir, now=now))
    elif apply:
        result["restored"] = []
    return result


def render_drift(report):
    lines = ["Config drift: %d file(s) differ from shipped defaults "
             "(%d modified, %d missing, %d unchanged, %d extra kept)"
             % (report["drift_count"], len(report["modified"]),
                len(report["missing"]), len(report["unchanged"]),
                len(report["extra"]))]
    for row in report["modified"]:
        lines.append("  modified: %s" % row["path"])
    for rel in report["missing"]:
        lines.append("  missing: %s" % rel)
    for rel in report["extra"]:
        lines.append("  extra (yours, kept): %s" % rel)
    return "\n".join(lines) + "\n"


def render_revert(result):
    verb = "Would restore" if result["dry_run"] else "Restored"
    lines = ["%s %d file(s) from shipped defaults%s"
             % (verb, len(result["actions"]),
                " (dry run; pass --apply to write)" if result["dry_run"]
                else "")]
    for action in result["actions"]:
        lines.append("  %s: %s" % (action["reason"], action["path"]))
    if result.get("backup_dir"):
        lines.append("  backups: %s" % result["backup_dir"])
    if result["extra_kept"]:
        lines.append("  extra files kept: %d" % len(result["extra_kept"]))
    return "\n".join(lines) + "\n"


# --------------------------------------------------------------------- CLI

def _emit(payload, text, args):
    if getattr(args, "json", False) or getattr(args, "format", "text") == "json":
        print(json.dumps(payload, indent=2, sort_keys=True))
    else:
        sys.stdout.write(text)


def build_parser():
    parser = argparse.ArgumentParser(
        description="Update receipts and config-drift scan/revert.")
    sub = parser.add_subparsers(dest="command", required=True)

    def output_args(p):
        p.add_argument("--format", choices=("json", "text"), default="text")
        p.add_argument("--json", action="store_true",
                       help="shorthand for --format json")

    create = sub.add_parser("create", help="write an update receipt")
    create.add_argument("--output", required=True)
    create.add_argument("--variant", required=True)
    create.add_argument("--channel", required=True)
    create.add_argument("--result", choices=RESULTS, default="success")
    create.add_argument("--digest-before")
    create.add_argument("--digest-after")
    create.add_argument("--snapshot")
    create.add_argument("--started-at")
    create.add_argument("--finished-at")
    create.add_argument("--note")
    create.add_argument("--packages-before")
    create.add_argument("--packages-after")
    create.add_argument("--now", help="ISO-8601 creation time (testing)")
    create.add_argument("--force", action="store_true",
                        help="replace an existing receipt file")
    output_args(create)

    for name, help_text in (("show", "print a receipt"),
                            ("validate", "check a receipt is well-formed")):
        p = sub.add_parser(name, help=help_text)
        p.add_argument("path")
        output_args(p)

    scan = sub.add_parser("drift-scan",
                          help="report config drift (exit 1 if any)")
    scan.add_argument("--defaults", default=str(DEFAULT_DEFAULTS),
                      help="shipped defaults directory (default: config/)")
    scan.add_argument("--config", default=str(DEFAULT_CONFIG),
                      help="user config directory (default: ~/.config)")
    output_args(scan)

    revert = sub.add_parser(
        "drift-revert",
        help="restore drifted config from defaults (dry run by default)")
    revert.add_argument("--defaults", default=str(DEFAULT_DEFAULTS))
    revert.add_argument("--config", default=str(DEFAULT_CONFIG))
    revert.add_argument("--path", action="append", default=[],
                        help="only revert this relative path (repeatable)")
    revert.add_argument("--backup-dir",
                        help="where replaced files are backed up on --apply")
    revert.add_argument("--apply", action="store_true",
                        help="actually write (default is a dry run)")
    revert.add_argument("--now", help="ISO-8601 time for the backup dir name")
    output_args(revert)
    return parser


def main(argv=None):
    args = build_parser().parse_args(argv)
    try:
        if args.command == "create":
            receipt = build_receipt(
                variant=args.variant, channel=args.channel, result=args.result,
                digest_before=args.digest_before,
                digest_after=args.digest_after, snapshot=args.snapshot,
                started_at=args.started_at, finished_at=args.finished_at,
                note=args.note, packages_before=args.packages_before,
                packages_after=args.packages_after, now=args.now)
            write_receipt(receipt, args.output, force=args.force)
            _emit(receipt, render_receipt(receipt)
                  + "  written: %s\n" % args.output, args)
            return 0
        if args.command in ("show", "validate"):
            receipt = load_receipt(args.path)
            _emit(receipt, render_receipt(receipt), args)
            return 0
        if args.command == "drift-scan":
            report = scan_drift(args.defaults, args.config)
            _emit(report, render_drift(report), args)
            return 1 if report["has_drift"] else 0
        if args.command == "drift-revert":
            result = revert_drift(args.defaults, args.config, paths=args.path,
                                  apply=args.apply,
                                  backup_dir=args.backup_dir, now=args.now)
            _emit(result, render_revert(result), args)
            return 0
    except ReceiptError as exc:
        print("receipt: %s" % exc, file=sys.stderr)
        return 2
    return 2


if __name__ == "__main__":
    sys.exit(main())
