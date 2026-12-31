#!/usr/bin/env python3
"""Parity and freshness scoreboards for Fristad (#86).

Two questions, answered from manifests alone (no network, stdlib only):

* Parity: how much of a reference manifest does a candidate reproduce,
  at the same version? ``parity_percent`` is matched-at-same-version
  over reference entries; ``coverage_percent`` only requires presence.
  Missing, version-mismatched, and extra entries are named, so a score
  below 100 explains itself.
* Freshness: how many days behind the reference is the candidate?
  Computed from manifest ``generated_at`` timestamps and, where both
  sides carry per-entry dates, per entry. A candidate newer than the
  reference is 0 days behind, never negative.

Manifest shapes accepted (JSON, or plain text lines ``name version`` /
``name=version`` with ``#`` comments):

    {"name": "fristad", "generated_at": "2026-12-30T00:00:00Z",
     "packages": {"hyprland": "0.52.0", "quickshell": "0.2.0"}}
    {"packages": [{"name": "hyprland", "version": "0.52.0",
                   "released_at": "2026-12-20T00:00:00Z"}]}
    {"hyprland": "0.52.0"}            # bare name -> version map
    [{"name": "hyprland", "version": "0.52.0"}]

``entries`` / ``items`` / ``files`` are accepted in place of
``packages``; per-entry dates may be ``released_at``, ``updated_at``,
or ``date``. Duplicate entry names are bad input, not last-one-wins.

Usage:
    scoreboard.py parity    REFERENCE CANDIDATE [--min-parity 95]
    scoreboard.py freshness REFERENCE CANDIDATE [--max-days-behind 7]
    scoreboard.py REFERENCE CANDIDATE          # both, combined
    scoreboard.py ... --format json|text       # default: text
    scoreboard.py ... --json                   # shorthand for JSON
    scoreboard.py ... --now 2026-12-30T00:00:00Z   # reproducible age

Exit codes: 0 within thresholds, 1 threshold breached, 2 bad input.
"""

import argparse
import json
import sys
from datetime import datetime, timezone
from pathlib import Path

ENTRY_KEYS = ("packages", "entries", "items", "files")
DATE_KEYS = ("released_at", "updated_at", "date")
MANIFEST_DATE_KEYS = ("generated_at", "created_at", "date")


class ManifestError(ValueError):
    """A manifest that cannot be read as name -> entry."""


def parse_datetime(value, label="timestamp"):
    """Parse an ISO-8601 timestamp; naive values are taken as UTC."""
    if isinstance(value, datetime):
        parsed = value
    elif isinstance(value, str) and value.strip():
        text = value.strip()
        try:
            parsed = datetime.fromisoformat(text.replace("Z", "+00:00")
                                            if text.endswith("Z") else text)
        except ValueError:
            raise ManifestError("%s is not ISO-8601: %r" % (label, value))
    else:
        raise ManifestError("%s must be an ISO-8601 string: %r" % (label, value))
    if parsed.tzinfo is None:
        parsed = parsed.replace(tzinfo=timezone.utc)
    return parsed.astimezone(timezone.utc)


def _entry(name, version, date=None, label="manifest"):
    if not isinstance(name, str) or not name.strip():
        raise ManifestError("%s: entry name must be a non-empty string" % label)
    if version is None or (isinstance(version, str) and not version.strip()):
        raise ManifestError("%s: entry %r has no version" % (label, name))
    entry = {"name": name.strip(), "version": str(version).strip()}
    if date is not None:
        entry["date"] = parse_datetime(date, "%s: %s date" % (label, name))
    return entry


def _entries_from(value, label):
    entries = {}
    if isinstance(value, dict):
        pairs = [(name, {"version": version}) if not isinstance(version, dict)
                 else (name, version) for name, version in value.items()]
    elif isinstance(value, list):
        pairs = []
        for item in value:
            if isinstance(item, str):
                pairs.append((item, {"version": item}))
            elif isinstance(item, dict):
                pairs.append((item.get("name"), item))
            else:
                raise ManifestError("%s: entries must be objects or strings"
                                    % label)
    else:
        raise ManifestError("%s: entries must be an object or a list" % label)
    for name, raw in pairs:
        if not isinstance(raw, dict):
            raw = {"version": raw}
        date = next((raw[key] for key in DATE_KEYS if raw.get(key)), None)
        entry = _entry(name, raw.get("version", raw.get("value")), date, label)
        if entry["name"] in entries:
            raise ManifestError("%s: duplicate entry %r" % (label, entry["name"]))
        entries[entry["name"]] = entry
    return entries


def parse_manifest(data, label="manifest"):
    """Normalize parsed JSON data into {name, generated_at, entries}."""
    name = None
    generated_at = None
    if isinstance(data, dict):
        name = data.get("name") or data.get("variant")
        for key in MANIFEST_DATE_KEYS:
            if data.get(key):
                generated_at = parse_datetime(data[key], "%s %s" % (label, key))
                break
        for key in ENTRY_KEYS:
            if key in data:
                entries = _entries_from(data[key], label)
                break
        else:
            # Bare name -> version map; metadata keys are not entries.
            bare = {k: v for k, v in data.items()
                    if k not in ("name", "variant") + MANIFEST_DATE_KEYS}
            entries = _entries_from(bare, label)
    elif isinstance(data, list):
        entries = _entries_from(data, label)
    else:
        raise ManifestError("%s must be a JSON object or list" % label)
    return {"name": name, "generated_at": generated_at, "entries": entries}


def parse_text_manifest(text, label="manifest"):
    """Parse ``name version`` / ``name=version`` lines; ``#`` comments."""
    entries = {}
    for lineno, line in enumerate(text.splitlines(), 1):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        if "=" in line:
            name, _, version = line.partition("=")
        else:
            parts = line.split(None, 1)
            if len(parts) != 2:
                raise ManifestError("%s:%d: expected 'name version'"
                                    % (label, lineno))
            name, version = parts
        entry = _entry(name, version, label="%s:%d" % (label, lineno))
        if entry["name"] in entries:
            raise ManifestError("%s: duplicate entry %r" % (label, entry["name"]))
        entries[entry["name"]] = entry
    return {"name": None, "generated_at": None, "entries": entries}


def load_manifest(path):
    """Load a manifest file; JSON if it parses as such, else text lines."""
    try:
        text = Path(path).read_text(encoding="utf-8")
    except OSError as exc:
        raise ManifestError("cannot read %s: %s" % (path, exc))
    stripped = text.lstrip()
    if stripped.startswith(("{", "[")):
        try:
            return parse_manifest(json.loads(text), label=str(path))
        except json.JSONDecodeError as exc:
            raise ManifestError("%s is not valid JSON: %s" % (path, exc))
    return parse_text_manifest(text, label=str(path))


def _percent(part, whole):
    return round(100.0 * part / whole, 2) if whole else 100.0


def parity(reference, candidate):
    """Compare candidate against reference; return the parity report."""
    ref = reference["entries"]
    cand = candidate["entries"]
    matched, mismatched, missing = [], [], []
    for name in sorted(ref):
        if name not in cand:
            missing.append({"name": name, "reference_version": ref[name]["version"]})
        elif cand[name]["version"] == ref[name]["version"]:
            matched.append(name)
        else:
            mismatched.append({
                "name": name,
                "reference_version": ref[name]["version"],
                "candidate_version": cand[name]["version"],
            })
    extra = [{"name": name, "candidate_version": cand[name]["version"]}
             for name in sorted(cand) if name not in ref]
    # An empty reference is trivially at parity only if the candidate is
    # empty too; extra entries against nothing are not 100% parity.
    parity_percent = (_percent(len(matched), len(ref)) if ref
                      else (100.0 if not cand else 0.0))
    return {
        "reference": reference.get("name"),
        "candidate": candidate.get("name"),
        "reference_entries": len(ref),
        "candidate_entries": len(cand),
        "matched": matched,
        "matched_count": len(matched),
        "missing": missing,
        "version_mismatched": mismatched,
        "extra": extra,
        "parity_percent": parity_percent,
        "coverage_percent": _percent(len(ref) - len(missing), len(ref)) if ref
        else parity_percent,
    }


def freshness(reference, candidate, now=None):
    """Days the candidate lags the reference, manifest- and entry-level."""
    now = parse_datetime(now, "--now") if now is not None \
        else datetime.now(timezone.utc)
    ref_at, cand_at = reference.get("generated_at"), candidate.get("generated_at")
    manifest_days = None
    if ref_at and cand_at:
        manifest_days = round(max(0.0, (ref_at - cand_at).total_seconds()
                                  / 86400.0), 2)
    stale = []
    for name in sorted(reference["entries"]):
        ref_entry = reference["entries"][name]
        cand_entry = candidate["entries"].get(name)
        if not cand_entry or "date" not in ref_entry or "date" not in cand_entry:
            continue
        days = (ref_entry["date"] - cand_entry["date"]).total_seconds() / 86400.0
        if days > 0:
            stale.append({
                "name": name,
                "reference_version": ref_entry["version"],
                "candidate_version": cand_entry["version"],
                "days_behind": round(days, 2),
            })
    stale.sort(key=lambda row: (-row["days_behind"], row["name"]))
    entry_days = [row["days_behind"] for row in stale]
    # Headline number: the worst evidence we have. Entry dates can show
    # lag a fresh manifest timestamp hides, and vice versa.
    candidates = [d for d in [manifest_days] + entry_days if d is not None]
    return {
        "reference": reference.get("name"),
        "candidate": candidate.get("name"),
        "reference_generated_at": ref_at.isoformat() if ref_at else None,
        "candidate_generated_at": cand_at.isoformat() if cand_at else None,
        "candidate_age_days": round(max(0.0, (now - cand_at).total_seconds()
                                        / 86400.0), 2) if cand_at else None,
        "manifest_days_behind": manifest_days,
        "stale_entries": stale,
        "max_entry_days_behind": max(entry_days) if entry_days else None,
        "mean_stale_entry_days_behind": round(sum(entry_days) / len(entry_days), 2)
        if entry_days else None,
        "days_behind": max(candidates) if candidates else None,
    }


def scoreboard(reference, candidate, now=None):
    """Combined parity + freshness report (the #86 scoreboard)."""
    return {"parity": parity(reference, candidate),
            "freshness": freshness(reference, candidate, now=now)}


def render_text(report):
    lines = []
    if "parity" in report:
        p = report["parity"]
        lines += [
            "Parity: %.2f%% (%d/%d at reference version, coverage %.2f%%)"
            % (p["parity_percent"], p["matched_count"], p["reference_entries"],
               p["coverage_percent"]),
        ]
        for row in p["missing"]:
            lines.append("  missing: %s (reference %s)"
                         % (row["name"], row["reference_version"]))
        for row in p["version_mismatched"]:
            lines.append("  version mismatch: %s candidate %s != reference %s"
                         % (row["name"], row["candidate_version"],
                            row["reference_version"]))
        for row in p["extra"]:
            lines.append("  extra: %s (%s)"
                         % (row["name"], row["candidate_version"]))
    if "freshness" in report:
        f = report["freshness"]
        if f["days_behind"] is None:
            lines.append("Freshness: unknown (no comparable timestamps)")
        else:
            lines.append("Freshness: %.2f days behind" % f["days_behind"])
        if f["candidate_age_days"] is not None:
            lines.append("  candidate age: %.2f days" % f["candidate_age_days"])
        for row in f["stale_entries"]:
            lines.append("  stale: %s candidate %s is %.2f days behind %s"
                         % (row["name"], row["candidate_version"],
                            row["days_behind"], row["reference_version"]))
    return "\n".join(lines) + "\n"


def build_parser():
    parser = argparse.ArgumentParser(
        description="Parity and freshness scoreboards from two manifests.")
    parser.add_argument("command", nargs="?",
                        choices=("parity", "freshness", "scoreboard"),
                        help="default: scoreboard (both)")
    parser.add_argument("reference", help="reference manifest (JSON or text)")
    parser.add_argument("candidate", help="candidate manifest (JSON or text)")
    parser.add_argument("--format", choices=("json", "text"), default="text")
    parser.add_argument("--json", action="store_true",
                        help="shorthand for --format json")
    parser.add_argument("--min-parity", type=float, default=None,
                        help="exit 1 if parity_percent is below this")
    parser.add_argument("--max-days-behind", type=float, default=None,
                        help="exit 1 if days_behind exceeds this "
                             "(unknown freshness also fails)")
    parser.add_argument("--now", default=None,
                        help="ISO-8601 'now' for candidate age (testing)")
    return parser


def main(argv=None):
    argv = list(sys.argv[1:] if argv is None else argv)
    # Shorthand: two manifests with no subcommand means the full board.
    if argv and argv[0] not in ("parity", "freshness", "scoreboard",
                                "-h", "--help"):
        argv.insert(0, "scoreboard")
    args = build_parser().parse_args(argv)
    try:
        reference = load_manifest(args.reference)
        candidate = load_manifest(args.candidate)
        report = {}
        if args.command in ("parity", "scoreboard"):
            report["parity"] = parity(reference, candidate)
        if args.command in ("freshness", "scoreboard"):
            report["freshness"] = freshness(reference, candidate, now=args.now)
    except ManifestError as exc:
        print("scoreboard: %s" % exc, file=sys.stderr)
        return 2
    if args.json or args.format == "json":
        print(json.dumps(report, indent=2, sort_keys=True))
    else:
        sys.stdout.write(render_text(report))
    if args.min_parity is not None and "parity" in report \
            and report["parity"]["parity_percent"] < args.min_parity:
        print("scoreboard: parity %.2f%% is below %.2f%%"
              % (report["parity"]["parity_percent"], args.min_parity),
              file=sys.stderr)
        return 1
    if args.max_days_behind is not None and "freshness" in report:
        days = report["freshness"]["days_behind"]
        if days is None or days > args.max_days_behind:
            print("scoreboard: freshness %s exceeds %.2f days behind"
                  % ("unknown" if days is None else "%.2f days" % days,
                     args.max_days_behind), file=sys.stderr)
            return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
