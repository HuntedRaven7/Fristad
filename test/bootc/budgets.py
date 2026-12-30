#!/usr/bin/env python3
"""Measure and compare Fristad bootc image budgets.

Three budgets per variant digest: image size, boot time, and update
delta (bytes a client must download to move from the previous published
digest to this one). CI measures; this tool parses the measurements and
decides whether they regressed. A regression fails the budgets green
criterion and, per the warn+issue posture, CI files/updates one deduped
issue with this report rather than silently absorbing the growth.

Measurement record (one JSON object per variant digest):

    {"variant": "fristad", "digest": "sha256:<64 hex>",
     "image_size_bytes": 1234567890, "boot_seconds": 21.5,
     "update_delta_bytes": 12345678, "measured_at": "2026-12-29T00:00:00Z"}

Regression thresholds are relative with an absolute floor, so small
images are not failed by noise and large ones cannot grow by a
"small percentage" that is really hundreds of megabytes. Thresholds are
defaults to tune with real data; changing them is a reviewed edit here,
not a per-run flag CI can quietly widen.

Exit codes: 0 within budgets, 1 regression, 2 bad input. Stdlib only.
"""

import argparse
import json
import re
import sys
from pathlib import Path

MIB = 1024 * 1024
# metric -> (max relative growth, max absolute growth)
THRESHOLDS = {
    "image_size_bytes": (0.02, 50 * MIB),
    "boot_seconds": (0.10, 2.0),
    "update_delta_bytes": (0.05, 25 * MIB),
}
METRICS = tuple(THRESHOLDS)
DIGEST_RE = re.compile(r"^sha256:[0-9a-f]{64}$")


def validate_measurement(record, label="measurement"):
    """Return errors in a measurement record; empty means usable."""
    errors = []
    if not isinstance(record, dict):
        return ["%s must be a JSON object" % label]
    if not isinstance(record.get("variant"), str) or not record.get("variant"):
        errors.append("%s: variant must be a non-empty string" % label)
    digest = record.get("digest")
    if digest is not None and not (
        isinstance(digest, str) and DIGEST_RE.match(digest)
    ):
        errors.append("%s: digest must be sha256:<64 hex>" % label)
    for metric in METRICS:
        value = record.get(metric)
        if value is None:
            errors.append("%s: missing %s (unmeasured is not within budget)"
                          % (label, metric))
        elif not isinstance(value, (int, float)) or isinstance(value, bool):
            errors.append("%s: %s must be a number" % (label, metric))
        elif value < 0:
            errors.append("%s: %s must not be negative" % (label, metric))
    return errors


def compare_measurements(current, baseline, thresholds=None):
    """Compare current against baseline; return a report dict.

    A metric regresses when growth exceeds both the relative and the
    absolute allowance (i.e. allowed growth is the larger of the two).
    Improvements and in-allowance growth pass. Variant mismatch is a
    problem, not a comparison.
    """
    thresholds = thresholds or THRESHOLDS
    problems = []
    rows = []
    if current.get("variant") != baseline.get("variant"):
        problems.append(
            "variant mismatch: current %r vs baseline %r"
            % (current.get("variant"), baseline.get("variant"))
        )
    for metric in METRICS:
        cur = current.get(metric)
        base = baseline.get(metric)
        if not isinstance(cur, (int, float)) or not isinstance(
            base, (int, float)
        ):
            problems.append("%s: missing current or baseline value" % metric)
            continue
        rel, absolute = thresholds[metric]
        allowed = max(base * rel, absolute)
        growth = cur - base
        regressed = growth > allowed
        rows.append(
            {
                "metric": metric,
                "baseline": base,
                "current": cur,
                "growth": growth,
                "growth_percent": round(100.0 * growth / base, 2) if base else None,
                "allowed_growth": allowed,
                "regressed": regressed,
            }
        )
        if regressed:
            problems.append(
                "%s regressed: %s -> %s (+%s, allowed +%s)"
                % (metric, base, cur, growth, allowed)
            )
    return {
        "variant": current.get("variant"),
        "digest": current.get("digest"),
        "baseline_digest": baseline.get("digest"),
        "within_budgets": not problems,
        "rows": rows,
        "problems": problems,
    }


def parse_systemd_analyze_time(text):
    """Parse `systemd-analyze time` output into total boot seconds.

    Handles lines like:
      Startup finished in 3.2s (firmware) + 1.1s (loader) + 2.0s
      (kernel) + 9.4s (userspace) = 15.7s
    and millisecond/minute units. Raises ValueError when no total or
    component sum can be found; a boot time that cannot be parsed is a
    failed measurement, not a zero.
    """
    if not isinstance(text, str):
        raise ValueError("boot time output must be text")
    unit_seconds = {"ms": 0.001, "s": 1.0, "min": 60.0}
    total_match = re.search(r"=\s*([0-9]+(?:\.[0-9]+)?)\s*(ms|min|s)\b", text)
    if total_match:
        return float(total_match.group(1)) * unit_seconds[total_match.group(2)]
    components = re.findall(
        r"([0-9]+(?:\.[0-9]+)?)\s*(ms|min|s)\s*\(", text
    )
    if components:
        return sum(float(v) * unit_seconds[u] for v, u in components)
    raise ValueError("no boot time found in systemd-analyze output")


def image_size_from_inspect(data):
    """Extract image size bytes from podman/docker/skopeo inspect JSON.

    Accepts a single object or a one-element list (podman/docker image
    inspect shape), with Size/size fields. Raises ValueError otherwise.
    """
    if isinstance(data, list):
        if len(data) != 1:
            raise ValueError("inspect list must contain exactly one image")
        data = data[0]
    if not isinstance(data, dict):
        raise ValueError("inspect output must be an object")
    for field in ("Size", "size", "VirtualSize"):
        value = data.get(field)
        if isinstance(value, (int, float)) and not isinstance(value, bool):
            if value < 0:
                raise ValueError("image size must not be negative")
            return int(value)
    raise ValueError("no Size field in inspect output")


def layers_of(data):
    """Return [(digest, size), ...] from an OCI manifest-like dict."""
    if not isinstance(data, dict):
        raise ValueError("manifest must be an object")
    layers = data.get("layers")
    if not isinstance(layers, list):
        raise ValueError("manifest has no layers list")
    result = []
    for layer in layers:
        if not isinstance(layer, dict):
            raise ValueError("each layer must be an object")
        digest = layer.get("digest")
        size = layer.get("size")
        if not isinstance(digest, str) or not digest:
            raise ValueError("each layer needs a digest")
        if not isinstance(size, (int, float)) or isinstance(size, bool) or size < 0:
            raise ValueError("each layer needs a non-negative size")
        result.append((digest, int(size)))
    return result


def update_delta_bytes(old_manifest, new_manifest):
    """Bytes to download moving old -> new: sizes of new-only layers.

    Layers already present by digest are not re-downloaded, which is
    exactly why chunkah rechunking matters: stable layer boundaries keep
    this number small even when the image changes every day.
    """
    old_digests = {digest for digest, _ in layers_of(old_manifest)}
    return sum(
        size for digest, size in layers_of(new_manifest)
        if digest not in old_digests
    )


def load_json(path):
    return json.loads(Path(path).read_text(encoding="utf-8"))


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--current", help="current measurement JSON")
    parser.add_argument("--baseline", help="baseline measurement JSON")
    parser.add_argument(
        "--parse-boot",
        metavar="FILE",
        help="print boot seconds parsed from systemd-analyze output",
    )
    parser.add_argument(
        "--inspect",
        metavar="FILE",
        help="print image size bytes from inspect JSON",
    )
    parser.add_argument(
        "--delta",
        nargs=2,
        metavar=("OLD_MANIFEST", "NEW_MANIFEST"),
        help="print update delta bytes between two manifests",
    )
    parser.add_argument("--json", action="store_true", help="emit JSON report")
    args = parser.parse_args(argv)

    try:
        if args.parse_boot:
            seconds = parse_systemd_analyze_time(
                Path(args.parse_boot).read_text(encoding="utf-8")
            )
            print(json.dumps({"boot_seconds": seconds}) if args.json else seconds)
            return 0
        if args.inspect:
            size = image_size_from_inspect(load_json(args.inspect))
            print(json.dumps({"image_size_bytes": size}) if args.json else size)
            return 0
        if args.delta:
            delta = update_delta_bytes(
                load_json(args.delta[0]), load_json(args.delta[1])
            )
            print(
                json.dumps({"update_delta_bytes": delta}) if args.json else delta
            )
            return 0
        if not args.current or not args.baseline:
            parser.error("--current and --baseline are required together")
        current = load_json(args.current)
        baseline = load_json(args.baseline)
        errors = validate_measurement(current, "current") + validate_measurement(
            baseline, "baseline"
        )
        if errors:
            for error in errors:
                print("FAIL: %s" % error, file=sys.stderr)
            return 2
        report = compare_measurements(current, baseline)
    except (OSError, UnicodeDecodeError, json.JSONDecodeError, ValueError) as exc:
        print("FAIL: %s" % exc, file=sys.stderr)
        return 2

    if args.json:
        print(json.dumps(report, indent=2, sort_keys=True))
    else:
        verdict = "WITHIN BUDGETS" if report["within_budgets"] else "REGRESSION"
        print("%s: %s %s" % (verdict, report["variant"], report["digest"]))
        for row in report["rows"]:
            print(
                "  %-20s %s -> %s (+%s, allowed +%s)%s"
                % (
                    row["metric"],
                    row["baseline"],
                    row["current"],
                    row["growth"],
                    row["allowed_growth"],
                    " REGRESSED" if row["regressed"] else "",
                )
            )
        for problem in report["problems"]:
            print("  problem: %s" % problem)
    return 0 if report["within_budgets"] else 1


if __name__ == "__main__":
    sys.exit(main())
