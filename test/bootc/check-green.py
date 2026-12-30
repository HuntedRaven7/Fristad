#!/usr/bin/env python3
"""Evaluate digest-bound evidence against images/green-criteria.json.

Green means the exact digest works, not that it built. A criterion counts
only when its evidence says pass, names the same digest as the candidate,
and is inside its freshness SLA. Skipped, missing, failed, stale, and
digest-mismatched evidence are all not green, and each is reported by
name so a red board says why.

Evidence file shape (produced by CI, one per variant x channel):

    {"variant": "fristad", "channel": "testing",
     "digest": "sha256:<64 hex>",
     "digest_first_seen_at": "2026-12-29T00:00:00Z",
     "results": [{"criterion": "boot", "status": "pass",
                  "digest": "sha256:<64 hex>",
                  "finished_at": "2026-12-29T01:00:00Z",
                  "run_url": "https://..."}, ...],
     "manual_override": {"approved_by": "...", "reason": "...",
                         "workflow_run_url": "https://..."}}

"results" may also be an object keyed by criterion id. The manual
override may waive the stable soak only; it can never waive a criterion,
digest binding, freshness, or skipped-is-not-green.

Exit codes: 0 green, 1 not green, 2 unreadable/unparseable input.
Stdlib only.
"""

import argparse
import json
import re
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path

DIGEST_RE = re.compile(r"^sha256:[0-9a-f]{64}$")
PASS_STATUSES = {"pass", "passed", "success", "ok"}


def default_criteria_path():
    return Path(__file__).resolve().parents[2] / "images" / "green-criteria.json"


def parse_time(value):
    """Parse an ISO-8601 timestamp into an aware UTC datetime."""
    if not isinstance(value, str) or not value:
        raise ValueError("timestamp must be a non-empty string")
    text = value.strip()
    if text.endswith("Z"):
        text = text[:-1] + "+00:00"
    try:
        parsed = datetime.fromisoformat(text)
    except ValueError as exc:
        raise ValueError("invalid timestamp %r: %s" % (value, exc)) from exc
    if parsed.tzinfo is None:
        parsed = parsed.replace(tzinfo=timezone.utc)
    return parsed.astimezone(timezone.utc)


def validate_criteria(data):
    """Return errors in a green-criteria document; empty means usable."""
    errors = []
    if not isinstance(data, dict):
        return ["green criteria must be a JSON object"]
    policy = data.get("policy")
    if not isinstance(policy, dict):
        errors.append("policy must be an object")
        policy = {}
    if policy.get("digest_bound") is not True:
        errors.append("policy.digest_bound must be true")
    if policy.get("skipped_counts_as_green") is not False:
        errors.append("policy.skipped_counts_as_green must be false")
    variants = data.get("variants")
    if not isinstance(variants, list) or not variants:
        errors.append("variants must be a non-empty list")
    criteria = data.get("criteria")
    if not isinstance(criteria, list) or not criteria:
        errors.append("criteria must be a non-empty list")
        return errors
    seen = set()
    for criterion in criteria:
        if not isinstance(criterion, dict):
            errors.append("each criterion must be an object")
            continue
        cid = criterion.get("id")
        if not isinstance(cid, str) or not cid:
            errors.append("criterion id must be a non-empty string")
            continue
        if cid in seen:
            errors.append("duplicate criterion id %r" % cid)
        seen.add(cid)
        sla = criterion.get("freshness_sla_hours")
        if not isinstance(sla, (int, float)) or isinstance(sla, bool) or sla <= 0:
            errors.append("%s: freshness_sla_hours must be positive" % cid)
        required_for = criterion.get("required_for")
        if not isinstance(required_for, list) or not required_for:
            errors.append("%s: required_for must be a non-empty list" % cid)
        evidence = criterion.get("evidence")
        if not isinstance(evidence, dict) or evidence.get("digest_bound") is not True:
            errors.append("%s: evidence.digest_bound must be true" % cid)
    return errors


def normalize_results(evidence):
    """Return {criterion_id: result_dict} from either evidence shape."""
    raw = evidence.get("results")
    results = {}
    if isinstance(raw, dict):
        items = []
        for cid, result in raw.items():
            if isinstance(result, dict):
                merged = dict(result)
                merged.setdefault("criterion", cid)
                items.append(merged)
            else:
                items.append({"criterion": cid, "status": result})
    elif isinstance(raw, list):
        items = raw
    elif raw is None:
        items = []
    else:
        raise ValueError("evidence.results must be a list or an object")
    for item in items:
        if not isinstance(item, dict):
            raise ValueError("each evidence result must be an object")
        cid = item.get("criterion") or item.get("id")
        if not isinstance(cid, str) or not cid:
            raise ValueError("each evidence result needs a criterion id")
        # First result wins; duplicates are a CI bug, not a second chance
        # to turn a failure green by appending a pass.
        results.setdefault(cid, item)
    return results


def evaluate(criteria_data, evidence, channel=None, now=None):
    """Evaluate evidence; return a report dict with a boolean 'green'."""
    if not isinstance(evidence, dict):
        raise ValueError("evidence must be a JSON object")
    now = now or datetime.now(timezone.utc)
    policy = criteria_data.get("policy") or {}
    promotion = policy.get("promotion") or {}
    skew = timedelta(seconds=policy.get("evidence_clock_skew_seconds") or 0)
    variant = evidence.get("variant")
    channel = channel or evidence.get("channel")
    digest = evidence.get("digest")
    problems = []
    checks = []

    if variant not in (criteria_data.get("variants") or []):
        problems.append("unknown variant %r" % (variant,))
    if channel not in (criteria_data.get("channels") or ["stable", "testing"]):
        problems.append("unknown channel %r" % (channel,))
    if not isinstance(digest, str) or not DIGEST_RE.match(digest):
        problems.append("candidate digest %r is not sha256:<64 hex>" % (digest,))

    results = normalize_results(evidence)
    for criterion in criteria_data.get("criteria") or []:
        cid = criterion["id"]
        if channel not in (criterion.get("required_for") or []):
            checks.append({"criterion": cid, "state": "not-required"})
            continue
        result = results.get(cid)
        if result is None:
            checks.append({"criterion": cid, "state": "missing"})
            problems.append("%s: missing evidence (missing is not green)" % cid)
            continue
        status = str(result.get("status") or "").lower()
        if status not in PASS_STATUSES:
            state = "skipped" if status in ("skip", "skipped") else "failed"
            checks.append({"criterion": cid, "state": state, "status": status})
            problems.append(
                "%s: status %r is not green (skipped is not green)"
                % (cid, status or "<none>")
            )
            continue
        if result.get("digest") != digest:
            checks.append({"criterion": cid, "state": "digest-mismatch"})
            problems.append(
                "%s: evidence digest %r does not match candidate %r"
                % (cid, result.get("digest"), digest)
            )
            continue
        required_fields = (criterion.get("evidence") or {}).get(
            "required_fields"
        ) or []
        missing_fields = [f for f in required_fields if not result.get(f)]
        if missing_fields:
            checks.append({"criterion": cid, "state": "incomplete"})
            problems.append(
                "%s: evidence missing field(s) %s" % (cid, ", ".join(missing_fields))
            )
            continue
        try:
            finished = parse_time(result.get("finished_at"))
        except ValueError as exc:
            checks.append({"criterion": cid, "state": "bad-timestamp"})
            problems.append("%s: %s" % (cid, exc))
            continue
        age = now - finished
        sla = timedelta(hours=criterion["freshness_sla_hours"])
        if age < -skew:
            checks.append({"criterion": cid, "state": "from-the-future"})
            problems.append("%s: evidence finished in the future" % cid)
        elif age > sla:
            checks.append(
                {
                    "criterion": cid,
                    "state": "stale",
                    "age_hours": round(age.total_seconds() / 3600, 2),
                    "freshness_sla_hours": criterion["freshness_sla_hours"],
                }
            )
            problems.append(
                "%s: evidence is %.1fh old, past its %sh freshness SLA "
                "(stale is not green)"
                % (cid, age.total_seconds() / 3600, criterion["freshness_sla_hours"])
            )
        else:
            checks.append(
                {
                    "criterion": cid,
                    "state": "pass",
                    "age_hours": round(max(age.total_seconds(), 0) / 3600, 2),
                }
            )

    soak = {"required_days": promotion.get("soak_days"), "state": "not-required"}
    if channel == "stable":
        soak_days = promotion.get("soak_days")
        override = evidence.get("manual_override")
        override_ok = (
            isinstance(override, dict)
            and all(
                override.get(field)
                for field in ("approved_by", "reason", "workflow_run_url")
            )
        )
        first_seen_raw = evidence.get("digest_first_seen_at")
        soaked = False
        if first_seen_raw:
            try:
                first_seen = parse_time(first_seen_raw)
                soaked = now - first_seen >= timedelta(days=soak_days or 0)
                soak["age_days"] = round(
                    (now - first_seen).total_seconds() / 86400, 2
                )
            except ValueError as exc:
                problems.append("digest_first_seen_at: %s" % exc)
        if soaked:
            soak["state"] = "soaked"
        elif override_ok:
            soak["state"] = "manual-override"
            soak["approved_by"] = override["approved_by"]
        else:
            soak["state"] = "soaking"
            problems.append(
                "stable promotion needs a %s-day soak of this digest or a "
                "manual override with approved_by, reason, and "
                "workflow_run_url" % soak_days
            )

    return {
        "variant": variant,
        "channel": channel,
        "digest": digest,
        "green": not problems,
        "checks": checks,
        "soak": soak,
        "problems": problems,
    }


def load_json(path):
    return json.loads(Path(path).read_text(encoding="utf-8"))


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("evidence", help="evidence JSON file for one variant")
    parser.add_argument(
        "--criteria",
        default=str(default_criteria_path()),
        help="green-criteria.json (default: images/green-criteria.json)",
    )
    parser.add_argument("--channel", choices=["stable", "testing"])
    parser.add_argument("--now", help="ISO-8601 evaluation time (default: now)")
    parser.add_argument("--json", action="store_true", help="emit JSON report")
    args = parser.parse_args(argv)
    try:
        criteria = load_json(args.criteria)
        criteria_errors = validate_criteria(criteria)
        if criteria_errors:
            for error in criteria_errors:
                print("FAIL: criteria: %s" % error, file=sys.stderr)
            return 2
        evidence = load_json(args.evidence)
        now = parse_time(args.now) if args.now else None
        report = evaluate(criteria, evidence, channel=args.channel, now=now)
    except (OSError, UnicodeDecodeError, json.JSONDecodeError, ValueError) as exc:
        print("FAIL: %s" % exc, file=sys.stderr)
        return 2
    if args.json:
        print(json.dumps(report, indent=2, sort_keys=True))
    else:
        verdict = "GREEN" if report["green"] else "NOT GREEN"
        print(
            "%s: %s %s %s"
            % (verdict, report["variant"], report["channel"], report["digest"])
        )
        for check in report["checks"]:
            print("  %-18s %s" % (check["criterion"], check["state"]))
        print("  %-18s %s" % ("soak", report["soak"]["state"]))
        for problem in report["problems"]:
            print("  problem: %s" % problem)
    return 0 if report["green"] else 1


if __name__ == "__main__":
    sys.exit(main())
