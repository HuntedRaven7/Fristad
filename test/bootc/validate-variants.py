#!/usr/bin/env python3
"""Validate the Fristad bootc variant matrix (images/variants.json).

The matrix is the Dakota-style desktop 2x2 settled for Fristad (NVIDIA
or not, gaming or not: fristad / fristad-nvidia / fristad-gaming /
fristad-nvidia-gaming) plus the server pair from #84 (fristad-server /
fristad-server-nvidia, server=true, gaming=false), each published to the
stable and testing channels. Gaming variants use the CachyOS kernel;
desktop non-gaming and both server variants use stock Arch linux.

Expected schema (owned by the monorepo slice; this validator is tolerant
about extra fields so the schema can grow):

    {"variants": [{"name": "fristad", "image": "ghcr.io/.../fristad",
                   "kernel": "linux", "nvidia": false, "gaming": false,
                   "server": false, "channels": ["stable", "testing"]},
                  ...]}

A bare top-level list of variants is also accepted. If the file does not
exist yet the validator skips gracefully (exit 0 with a SKIP line) unless
--require is given; CI for a change that touches images/ should pass
--require so a missing matrix can never look like a passing one. That
skip is a scaffolding convenience only: skipped is never green
(images/green-criteria.json).

Stdlib only. Exit codes: 0 valid (or skipped without --require),
1 invalid, 2 unreadable/unparseable input.
"""

import argparse
import json
import re
import sys
from pathlib import Path

# Keyed by (nvidia, gaming, server). There is deliberately no
# server+gaming cell: a gaming server is not a settled variant.
EXPECTED_NAMES = {
    (False, False, False): "fristad",
    (True, False, False): "fristad-nvidia",
    (False, True, False): "fristad-gaming",
    (True, True, False): "fristad-nvidia-gaming",
    (False, False, True): "fristad-server",
    (True, False, True): "fristad-server-nvidia",
}
EXPECTED_CHANNELS = {"stable", "testing"}
PACKAGE_RE = re.compile(r"^[a-z0-9][a-z0-9@._+-]*$")


def default_variants_path():
    return Path(__file__).resolve().parents[2] / "images" / "variants.json"


def parse_variants(data):
    """Normalize parsed JSON into a list of variant dicts.

    Raises ValueError on anything that is not recognizably a variant
    matrix; never raises other exception types for bad input shapes.
    """
    if isinstance(data, dict):
        raw = data.get("variants")
        if raw is None:
            raise ValueError("top-level object has no 'variants' list")
    elif isinstance(data, list):
        raw = data
    else:
        raise ValueError("variant matrix must be an object or a list")
    if not isinstance(raw, list):
        raise ValueError("'variants' must be a list")
    variants = []
    for index, entry in enumerate(raw):
        if not isinstance(entry, dict):
            raise ValueError("variant #%d is not an object" % index)
        channels = entry.get("channels")
        if isinstance(channels, dict):
            channels = sorted(channels.keys())
        variants.append(
            {
                "name": entry.get("name"),
                "image": entry.get("image"),
                "kernel": entry.get("kernel"),
                "nvidia": entry.get("nvidia"),
                "gaming": entry.get("gaming"),
                "server": entry.get("server"),
                "channels": channels,
            }
        )
    return variants


def is_cachyos_kernel(kernel):
    return isinstance(kernel, str) and "cachyos" in kernel.lower()


def validate_variants(variants):
    """Return a list of human-readable errors; empty means valid."""
    errors = []
    if len(variants) != 6:
        errors.append(
            "matrix must have exactly 6 variants "
            "(desktop 2x2 + server pair), found %d" % len(variants)
        )
    seen_combos = {}
    seen_names = set()
    seen_images = set()
    for variant in variants:
        name = variant.get("name")
        label = name if isinstance(name, str) and name else "<unnamed>"
        nvidia = variant.get("nvidia")
        gaming = variant.get("gaming")
        server = variant.get("server")
        if not isinstance(name, str) or not name:
            errors.append("%s: name must be a non-empty string" % label)
        elif name in seen_names:
            errors.append("%s: duplicate variant name" % label)
        else:
            seen_names.add(name)
        image = variant.get("image")
        if not isinstance(image, str) or not image:
            errors.append("%s: image must be a non-empty string" % label)
        elif "@" in image or image.rsplit("/", 1)[-1].count(":"):
            errors.append(
                "%s: image must be a bare repository (no tag/digest); "
                "channels and digests are applied at publish time" % label
            )
        elif image in seen_images:
            errors.append("%s: duplicate image %s" % (label, image))
        else:
            seen_images.add(image)
        if not all(isinstance(v, bool) for v in (nvidia, gaming, server)):
            errors.append(
                "%s: nvidia, gaming and server must be booleans" % label
            )
            continue
        if server and gaming:
            errors.append(
                "%s: server variants are never gaming variants" % label
            )
            continue
        combo = (nvidia, gaming, server)
        if combo in seen_combos:
            errors.append(
                "%s: duplicate matrix cell nvidia=%s gaming=%s server=%s "
                "(also %s)" % (label, nvidia, gaming, server,
                               seen_combos[combo])
            )
        else:
            seen_combos[combo] = label
        expected_name = EXPECTED_NAMES[combo]
        if name != expected_name:
            errors.append(
                "%s: name must be %r for nvidia=%s gaming=%s server=%s"
                % (label, expected_name, nvidia, gaming, server)
            )
        kernel = variant.get("kernel")
        if not isinstance(kernel, str) or not kernel:
            errors.append("%s: kernel must be a non-empty string" % label)
        elif gaming and not is_cachyos_kernel(kernel):
            errors.append(
                "%s: gaming variants use the CachyOS kernel, found %r"
                % (label, kernel)
            )
        elif not gaming and is_cachyos_kernel(kernel):
            errors.append(
                "%s: non-gaming variants use stock Arch linux, found %r"
                % (label, kernel)
            )
        channels = variant.get("channels")
        if not isinstance(channels, list) or not all(
            isinstance(c, str) for c in channels
        ):
            errors.append("%s: channels must be a list of strings" % label)
        elif set(channels) != EXPECTED_CHANNELS or len(channels) != len(
            EXPECTED_CHANNELS
        ):
            errors.append(
                "%s: channels must be exactly stable and testing, found %r"
                % (label, channels)
            )
    for combo, expected_name in sorted(EXPECTED_NAMES.items()):
        if combo not in seen_combos:
            errors.append(
                "matrix is missing %s (nvidia=%s gaming=%s server=%s)"
                % (expected_name, combo[0], combo[1], combo[2])
            )
    return errors


def parse_package_list(text):
    """Parse a one-package-per-line list (# comments and blanks ignored).

    Returns (packages, errors). Duplicates are errors: package lists are
    single-source, and a duplicate usually means two slices both claimed
    the package. Invalid names are errors, not silently dropped.
    """
    if not isinstance(text, str):
        raise ValueError("package list must be text")
    packages = []
    errors = []
    seen = set()
    for lineno, line in enumerate(text.splitlines(), 1):
        entry = line.split("#", 1)[0].strip()
        if not entry:
            continue
        if not PACKAGE_RE.match(entry):
            errors.append("line %d: invalid package name %r" % (lineno, entry))
        elif entry in seen:
            errors.append("line %d: duplicate package %r" % (lineno, entry))
        else:
            seen.add(entry)
            packages.append(entry)
    return packages, errors


def generate_ci_matrix(variants):
    """Deterministic CI matrix generated from the variant matrix.

    One cell per variant x channel, sorted so generation is stable
    regardless of input order (golden-tested in test_golden.py).
    """
    include = []
    for variant in sorted(variants, key=lambda v: str(v.get("name"))):
        for channel in sorted(variant.get("channels") or []):
            include.append(
                {
                    "variant": variant.get("name"),
                    "image": variant.get("image"),
                    "kernel": variant.get("kernel"),
                    "nvidia": variant.get("nvidia"),
                    "gaming": variant.get("gaming"),
                    "server": variant.get("server"),
                    "channel": channel,
                    "tag": channel,
                }
            )
    return {"include": include}


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument(
        "path",
        nargs="?",
        default=str(default_variants_path()),
        help="variants.json to validate (default: images/variants.json)",
    )
    parser.add_argument(
        "--require",
        action="store_true",
        help="fail if the file is missing instead of skipping gracefully",
    )
    parser.add_argument("--json", action="store_true", help="emit JSON")
    parser.add_argument(
        "--emit-matrix",
        action="store_true",
        help="print the generated CI matrix JSON for a valid matrix",
    )
    args = parser.parse_args(argv)

    path = Path(args.path)
    if not path.is_file():
        message = "SKIP: %s does not exist yet (variant matrix not landed)" % path
        if args.require:
            print("FAIL: %s does not exist and --require was given" % path)
            return 1
        print(json.dumps({"skipped": True, "reason": message}) if args.json else message)
        return 0
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
        variants = parse_variants(data)
    except (OSError, UnicodeDecodeError, json.JSONDecodeError, ValueError) as exc:
        print("FAIL: cannot parse %s: %s" % (path, exc), file=sys.stderr)
        return 2
    errors = validate_variants(variants)
    if errors:
        if args.json:
            print(json.dumps({"valid": False, "errors": errors}, indent=2))
        else:
            for error in errors:
                print("FAIL: %s" % error)
        return 1
    if args.emit_matrix:
        print(json.dumps(generate_ci_matrix(variants), indent=2, sort_keys=True))
    elif args.json:
        print(json.dumps({"valid": True, "variants": [v["name"] for v in variants]}))
    else:
        print(
            "OK: %s is a complete desktop 2x2 + server pair matrix (%s)"
            % (path, ", ".join(sorted(v["name"] for v in variants)))
        )
    return 0


if __name__ == "__main__":
    sys.exit(main())
