#!/usr/bin/env python3
"""Enforce images/ratchets.json: warning/skip budgets only shrink.

Two checks, both blocking on increase only:

1. Counts versus budgets. Supply counts from CI (--counts FILE, a JSON
   object of metric id to integer), from ShellCheck JSON
   (--shellcheck-json FILE), and/or by scanning the bootc slice in this
   repo (--scan). A count above its budget fails. A count below its
   budget warns that the budget should be lowered in the same change
   (--require-tighten makes that a failure too).
2. Budgets versus a baseline ratchets file (--baseline FILE, e.g. the
   version on the base branch). Any budget increase, or a removed
   metric, fails. This is what makes "only shrink" mechanical instead of
   a promise: a raise has to be a deliberate, reviewed edit that this
   check still flags.

Metrics with no supplied count are reported as uncounted, never as zero:
an absent counter must not look like a clean one.

Exit codes: 0 within budgets, 1 a budget was exceeded/raised,
2 unreadable/unparseable input. Stdlib only.
"""

import argparse
import json
import re
import sys
from pathlib import Path

# Built by concatenation so this file does not count itself when scanned.
_MARKER = "TO" + "DO|FIX" + "ME|X" + "XX"
MARKER_RE = re.compile(r"\b(?:" + _MARKER + r")\b")
SKIP_RE = re.compile(
    r"^\s*@(?:unittest\.)?(?:skip|skipIf|skipUnless|expectedFailure)\b"
    r"|^\s*raise\s+(?:unittest\.)?SkipTest\b",
    re.MULTILINE,
)
DISCARDED_RE = re.compile(
    r"^\s*except\b[^:\n]*:\s*(?:#[^\n]*)?\n\s+pass\s*(?:#[^\n]*)?$",
    re.MULTILINE,
)
SCAN_SUFFIXES = {".py", ".sh", ".json", ".md"}


def default_ratchets_path():
    return Path(__file__).resolve().parents[2] / "images" / "ratchets.json"


def repo_root():
    return Path(__file__).resolve().parents[2]


def validate_ratchets(data):
    """Return errors in a ratchets document; empty means usable."""
    errors = []
    if not isinstance(data, dict):
        return ["ratchets must be a JSON object"]
    policy = data.get("policy")
    if not isinstance(policy, dict):
        errors.append("policy must be an object")
        policy = {}
    if policy.get("direction") != "only_shrink":
        errors.append("policy.direction must be 'only_shrink'")
    if policy.get("blocking_on_increase") is not True:
        errors.append("policy.blocking_on_increase must be true")
    metrics = data.get("metrics")
    if not isinstance(metrics, list) or not metrics:
        errors.append("metrics must be a non-empty list")
        return errors
    seen = set()
    for metric in metrics:
        if not isinstance(metric, dict):
            errors.append("each metric must be an object")
            continue
        mid = metric.get("id")
        if not isinstance(mid, str) or not mid:
            errors.append("metric id must be a non-empty string")
            continue
        if mid in seen:
            errors.append("duplicate metric id %r" % mid)
        seen.add(mid)
        budget = metric.get("budget")
        if not isinstance(budget, int) or isinstance(budget, bool) or budget < 0:
            errors.append("%s: budget must be a non-negative integer" % mid)
    return errors


def budgets_of(data):
    return {m["id"]: m["budget"] for m in data.get("metrics") or []}


def compare_budgets(current, baseline):
    """Problems when current budgets grew versus baseline budgets."""
    problems = []
    for mid, baseline_budget in sorted(baseline.items()):
        if mid not in current:
            problems.append(
                "%s: metric removed (baseline budget %d); removing a "
                "ratchet is a raise to infinity" % (mid, baseline_budget)
            )
        elif current[mid] > baseline_budget:
            problems.append(
                "%s: budget raised %d -> %d; ratchets only shrink"
                % (mid, baseline_budget, current[mid])
            )
    return problems


def compare_counts(budgets, counts, require_tighten=False):
    """Return (problems, warnings, rows) for counts versus budgets."""
    problems = []
    warnings = []
    rows = []
    for mid, budget in sorted(budgets.items()):
        if mid not in counts:
            rows.append({"metric": mid, "budget": budget, "count": None,
                         "state": "uncounted"})
            continue
        count = counts[mid]
        if not isinstance(count, int) or isinstance(count, bool) or count < 0:
            problems.append("%s: count %r is not a non-negative integer"
                            % (mid, count))
            rows.append({"metric": mid, "budget": budget, "count": count,
                         "state": "invalid"})
        elif count > budget:
            problems.append(
                "%s: count %d exceeds budget %d (blocking on increase)"
                % (mid, count, budget)
            )
            rows.append({"metric": mid, "budget": budget, "count": count,
                         "state": "over-budget"})
        elif count < budget:
            message = (
                "%s: count %d is below budget %d; lower the budget to %d "
                "in this change so the ratchet keeps the gain"
                % (mid, count, budget, count)
            )
            if require_tighten:
                problems.append(message)
            else:
                warnings.append(message)
            rows.append({"metric": mid, "budget": budget, "count": count,
                         "state": "below-budget"})
        else:
            rows.append({"metric": mid, "budget": budget, "count": count,
                         "state": "at-budget"})
    for mid in sorted(set(counts) - set(budgets)):
        problems.append("%s: count supplied for unknown metric" % mid)
    return problems, warnings, rows


def scan_counts(root=None):
    """Count the mechanically countable metrics in the bootc slice."""
    root = Path(root) if root else repo_root()
    counts = {"skipped_tests": 0, "todo_fixme": 0, "discarded_errors": 0}
    targets = []
    bootc_dir = root / "test" / "bootc"
    if bootc_dir.is_dir():
        targets.extend(
            p for p in sorted(bootc_dir.rglob("*"))
            if p.is_file() and p.suffix in SCAN_SUFFIXES
        )
    for extra in ("images/green-criteria.json", "images/ratchets.json",
                  "docs/bootc-testing.md"):
        path = root / extra
        if path.is_file():
            targets.append(path)
    for path in targets:
        try:
            text = path.read_text(encoding="utf-8")
        except (OSError, UnicodeDecodeError):
            continue
        counts["todo_fixme"] += len(MARKER_RE.findall(text))
        if path.suffix == ".py":
            counts["skipped_tests"] += len(SKIP_RE.findall(text))
            counts["discarded_errors"] += len(DISCARDED_RE.findall(text))
    return counts


def shellcheck_count(data):
    """Count warnings in ShellCheck --format=json output (list or dict)."""
    if isinstance(data, dict):
        comments = data.get("comments")
        if not isinstance(comments, list):
            raise ValueError("shellcheck JSON object has no 'comments' list")
        return len(comments)
    if isinstance(data, list):
        return len(data)
    raise ValueError("shellcheck JSON must be a list or an object")


def load_json(path):
    return json.loads(Path(path).read_text(encoding="utf-8"))


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument(
        "--ratchets",
        default=str(default_ratchets_path()),
        help="ratchets.json (default: images/ratchets.json)",
    )
    parser.add_argument("--baseline", help="baseline ratchets.json to shrink from")
    parser.add_argument("--counts", help="JSON object of metric id to count")
    parser.add_argument("--shellcheck-json", help="ShellCheck JSON output file")
    parser.add_argument(
        "--scan",
        action="store_true",
        help="count skipped tests, markers, and discarded errors in-tree",
    )
    parser.add_argument("--scan-root", help="repo root for --scan")
    parser.add_argument(
        "--require-tighten",
        action="store_true",
        help="fail when a count is below its budget until it is lowered",
    )
    parser.add_argument("--json", action="store_true", help="emit JSON report")
    args = parser.parse_args(argv)

    try:
        data = load_json(args.ratchets)
        errors = validate_ratchets(data)
        if errors:
            for error in errors:
                print("FAIL: ratchets: %s" % error, file=sys.stderr)
            return 2
        budgets = budgets_of(data)
        problems = []
        if args.baseline:
            baseline = load_json(args.baseline)
            baseline_errors = validate_ratchets(baseline)
            if baseline_errors:
                for error in baseline_errors:
                    print("FAIL: baseline: %s" % error, file=sys.stderr)
                return 2
            problems.extend(compare_budgets(budgets, budgets_of(baseline)))
        counts = {}
        if args.scan:
            counts.update(scan_counts(args.scan_root))
        if args.shellcheck_json:
            counts["shellcheck_warnings"] = shellcheck_count(
                load_json(args.shellcheck_json)
            )
        if args.counts:
            supplied = load_json(args.counts)
            if not isinstance(supplied, dict):
                raise ValueError("--counts must be a JSON object")
            counts.update(supplied)
    except (OSError, UnicodeDecodeError, json.JSONDecodeError, ValueError) as exc:
        print("FAIL: %s" % exc, file=sys.stderr)
        return 2

    count_problems, warnings, rows = compare_counts(
        budgets, counts, require_tighten=args.require_tighten
    )
    problems.extend(count_problems)
    report = {
        "ok": not problems,
        "rows": rows,
        "warnings": warnings,
        "problems": problems,
    }
    if args.json:
        print(json.dumps(report, indent=2, sort_keys=True))
    else:
        for row in rows:
            count = "uncounted" if row["count"] is None else str(row["count"])
            print("  %-22s count=%-10s budget=%d %s"
                  % (row["metric"], count, row["budget"], row["state"]))
        for warning in warnings:
            print("  warn: %s" % warning)
        for problem in problems:
            print("  FAIL: %s" % problem)
        print("OK: ratchets hold" if not problems else "FAIL: ratchet broken")
    return 0 if not problems else 1


if __name__ == "__main__":
    sys.exit(main())
