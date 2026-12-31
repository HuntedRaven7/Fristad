#!/usr/bin/env python3
"""Emit the bootc build matrix from images/variants.json.

Slice 1 (monorepo skeleton) owns images/variants.json; this script is
deliberately tolerant about its exact shape so slice 2 CI does not need a
rewrite when that file lands. Accepted shapes:

  {"variants": [{"name": "fristad", "channels": ["stable", "testing"],
                 "image": "fristad", "containerfile": "images/Containerfile",
                 "build_args": {"KEY": "value"}}, ...]}
  {"variants": ["fristad", "nvidia", ...], "channels": ["stable", "testing"]}
  [{"name": "gaming", "channel": "testing"}, ...]        (top-level list)

Entry keys: name|variant|flavor, channels|streams|channel|stream,
image (GHCR repository basename), containerfile|container_file|file,
build_args|build-args|args (object). Unknown keys are ignored.

If images/variants.json does not exist yet, fall back to the settled
2x2 matrix (fristad/fristad-nvidia/fristad-gaming/
fristad-nvidia-gaming x stable/testing) and
warn, so CI stays meaningful before slice 1 lands.

Usage:
  bootc-matrix.py [--variants PATH] [--channel CHANNEL]   # final matrix JSON
  bootc-matrix.py --target base                           # base matrix JSON
  bootc-matrix.py --names                                 # variant/image TSV

The default (final) matrix carries each variant's "base" (the
fristad-base / fristad-base-gaming image it builds FROM, from
variants.json, derived from the gaming flag when absent) and
"target": "final". --target base emits the deduplicated base
images instead (variant/image = base name, build_args pin
KERNEL/BASE_VARIANT/GAMING, "target": "base"), so CI builds
packages -> base -> final as a needs: DAG with digests passed
between jobs. Kernel/gaming for a base come from the
"base_images" entries in variants.json when present, else from
the first variant that consumes that base.

In GitHub Actions the matrix is also written to $GITHUB_OUTPUT as
`matrix=<json>`; locally it is printed to stdout.
"""

import argparse
import json
import os
import sys
from pathlib import Path

DEFAULT_VARIANTS = ["fristad", "fristad-nvidia", "fristad-gaming",
                    "fristad-nvidia-gaming"]
# CI builds testing only (PR and main): stable is never built, it is
# the promoted testing digest retagged by bootc-promote.yml.
DEFAULT_CHANNELS = ["testing"]


def image_name(variant, explicit=None):
    if explicit:
        # Accept a bare basename or a full ref (ghcr.io/owner/name:tag);
        # the matrix carries the basename and workflows add the registry.
        ref = str(explicit).lower().split("@")[0]
        return ref.rsplit("/", 1)[-1].split(":")[0]
    name = str(variant).lower()
    return name if name.startswith("fristad") else f"fristad-{name}"


def base_name(raw, variant):
    """Base image basename a variant builds FROM."""
    explicit = raw.get("base") or raw.get("base_image")
    if explicit:
        return image_name(variant, explicit)
    gaming = raw.get("gaming")
    if gaming is None:
        gaming = "gaming" in str(variant)
    return "fristad-base-gaming" if gaming else "fristad-base"


def load_entries(path):
    """Return list of dicts: variant, channels, image, containerfile,
    build_args, base."""
    if not path.exists():
        print(
            f"::warning title=variants.json missing::{path} not found; "
            "using the default 4x2 matrix until slice 1 lands it.",
            file=sys.stderr,
        )
        raw_variants, raw_channels = DEFAULT_VARIANTS, DEFAULT_CHANNELS
    else:
        data = json.loads(path.read_text(encoding="utf-8"))
        if isinstance(data, list):
            raw_variants, raw_channels = data, DEFAULT_CHANNELS
        else:
            raw_variants = data.get("variants") or data.get("images") or []
            raw_channels = (
                data.get("channels") or data.get("streams") or DEFAULT_CHANNELS
            )
    entries = []
    for raw in raw_variants:
        if isinstance(raw, str):
            raw = {"name": raw}
        variant = raw.get("name") or raw.get("variant") or raw.get("flavor")
        if not variant:
            print(f"::warning::skipping variant entry without a name: {raw!r}",
                  file=sys.stderr)
            continue
        channels = raw.get("channels")
        if isinstance(channels, dict):
            channels = sorted(channels.keys())
        channels = (
            channels or raw.get("streams")
            or ([raw["channel"]] if raw.get("channel") else None)
            or ([raw["stream"]] if raw.get("stream") else None)
            or raw_channels
        )
        build_args = dict(
            raw.get("build_args") or raw.get("build-args") or raw.get("args") or {}
        )
        # Settled variant fields (test/bootc/validate-variants.py schema)
        # become build args unless build_args already pins them.
        for field, arg in (("kernel", "KERNEL"), ("nvidia", "NVIDIA"),
                           ("gaming", "GAMING")):
            if field in raw and arg not in build_args:
                value = raw[field]
                build_args[arg] = str(value).lower() if isinstance(value, bool) else str(value)
        entries.append(
            {
                "variant": str(variant),
                "channels": [str(c) for c in channels],
                "image": image_name(variant, raw.get("image")),
                "containerfile": str(
                    raw.get("containerfile")
                    or raw.get("container_file")
                    or raw.get("file")
                    or ""
                ),
                "build_args": {str(k): str(v) for k, v in build_args.items()},
                "base": base_name(raw, variant),
            }
        )
    if not entries:
        raise SystemExit(f"no variants found in {path}")
    return entries


def load_base_images(path, entries):
    """Deduplicated base entries: name, kernel, gaming, channels.

    variants.json "base_images" wins; otherwise derive one entry per
    distinct variant "base", taking kernel/gaming from its first
    consuming variant.
    """
    declared = {}
    if path.exists():
        data = json.loads(path.read_text(encoding="utf-8"))
        if isinstance(data, dict):
            for raw in data.get("base_images") or []:
                if isinstance(raw, dict) and raw.get("name"):
                    declared[str(raw["name"])] = raw
    bases = {}
    for entry in entries:
        name = entry["base"]
        if name in bases:
            continue
        raw = declared.get(name, {})
        gaming = raw.get("gaming")
        if gaming is None:
            gaming = entry["build_args"].get("GAMING") == "true" or "gaming" in name
        kernel = raw.get("kernel") or entry["build_args"].get("KERNEL") or (
            "linux-cachyos" if gaming else "linux"
        )
        channels = raw.get("channels") or entry["channels"]
        bases[name] = {
            "name": name,
            "kernel": str(kernel),
            "gaming": bool(gaming),
            "channels": [str(c) for c in channels],
        }
    return list(bases.values())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--variants", type=Path, default=Path("images/variants.json"))
    parser.add_argument("--channel", default="",
                        help="only emit this channel (e.g. testing on schedule)")
    parser.add_argument("--target", choices=["final", "base"], default="final",
                        help="final variants (default) or the base images "
                             "they build FROM")
    parser.add_argument("--names", action="store_true",
                        help="print variant<TAB>image lines instead of the matrix")
    args = parser.parse_args()

    entries = load_entries(args.variants)
    if args.names:
        for entry in entries:
            print(f"{entry['variant']}\t{entry['image']}")
        return

    # Stable comes from promotion, not a build: even if variants.json
    # declares both channels, the build matrix is testing-only unless
    # a caller explicitly asks for another channel.
    channel_filter = args.channel or "testing"
    include = []
    if args.target == "base":
        for base in load_base_images(args.variants, entries):
            for channel in base["channels"]:
                if channel != channel_filter:
                    continue
                include.append(
                    {
                        "variant": base["name"],
                        "channel": channel,
                        "image": base["name"],
                        "base": base["name"],
                        "target": "base",
                        "containerfile": "",
                        "build_args": json.dumps(
                            {
                                "KERNEL": base["kernel"],
                                "BASE_VARIANT": base["name"],
                                "GAMING": str(base["gaming"]).lower(),
                            },
                            sort_keys=True,
                        ),
                    }
                )
        if not include:
            raise SystemExit(
                f"base matrix is empty (channel filter: {args.channel!r})"
            )
        matrix = json.dumps({"include": include})
        print(matrix)
        output = os.environ.get("GITHUB_OUTPUT")
        if output:
            with open(output, "a", encoding="utf-8") as fh:
                fh.write(f"matrix={matrix}\n")
        return
    for entry in entries:
        for channel in entry["channels"]:
            if channel != channel_filter:
                continue
            include.append(
                {
                    "variant": entry["variant"],
                    "channel": channel,
                    "image": entry["image"],
                    "base": entry["base"],
                    "target": "final",
                    "containerfile": entry["containerfile"],
                    "build_args": json.dumps(entry["build_args"], sort_keys=True),
                }
            )
    if not include:
        raise SystemExit(f"matrix is empty (channel filter: {args.channel!r})")
    matrix = json.dumps({"include": include})
    print(matrix)
    output = os.environ.get("GITHUB_OUTPUT")
    if output:
        with open(output, "a", encoding="utf-8") as fh:
            fh.write(f"matrix={matrix}\n")


if __name__ == "__main__":
    main()
