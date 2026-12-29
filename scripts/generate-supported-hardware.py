#!/usr/bin/env python3
"""Generate the Supported hardware section of README.md from the hardware profile registry.

Usage:
  python3 scripts/generate-supported-hardware.py          # update README.md
  python3 scripts/generate-supported-hardware.py --check  # verify README.md is current
"""

import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REGISTRY = ROOT / "install/hardware/profiles/registry.json"
README = ROOT / "README.md"
BEGIN = "<!-- BEGIN SUPPORTED HARDWARE -->"
END = "<!-- END SUPPORTED HARDWARE -->"

DMI_LABELS = {
    "sys_vendor": "DMI vendor",
    "product_name": "DMI product name",
    "product_family": "DMI product family",
    "board_name": "DMI board name",
    "bios_vendor": "DMI BIOS vendor",
}


def render_block(profiles):
    lines = [
        BEGIN,
        "Fristad supports x86_64 machines. Detection reads DMI identifiers and PCI/battery capabilities from the running machine via `fristad hw profile` (or `FRISTAD_DMI_ROOT` for testing), and applies the matching profile's fixups via `fristad-apply-hardware` during install, on an image's first boot, and after a hardware change (`sudo fristad apply hardware --defer-provisioning`). Generic hardware leaves (NVIDIA/AMD/Intel drivers, Bluetooth, zram, boot setup) run on every machine.",
        "",
        "**Tier-1** profiles have dedicated fixups and fixture detection/application tests. **Best-effort** profiles are recognized and receive shared or generic fixups, but have not had their model-specific behaviour verified on hardware.",
        "",
        "| Profile | Hardware matched | Tier | Fixups |",
        "| --- | --- | --- | --- |",
    ]

    for profile in profiles:
        rules = []
        dmi = profile.get("dmi", {})
        for field, pattern in dmi.items():
            label = DMI_LABELS.get(field, f"DMI {field}")
            rules.append(f"{label} `{pattern}`")
        hardware = profile.get("hardware", {})
        if hardware.get("nvidia_gpu"):
            rules.append("NVIDIA display controller")
        if hardware.get("hybrid_gpu"):
            rules.append("multiple display controllers")
        if hardware.get("battery"):
            rules.append("system battery")
        for spec in hardware.get("pci", []):
            rules.append(f"PCI `{spec}`")
        matched = "; ".join(rules) if rules else "all machines"
        fixups = len(profile.get("fixups", []))
        fixup_text = "none (generic leaves)" if fixups == 0 else str(fixups)
        lines.append(
            f"| `{profile['id']}` | {profile['name']} — {matched} | {profile['tier']} | {fixup_text} |"
        )

    lines.append(END)
    return "\n".join(lines)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="exit 1 if README.md is out of date")
    args = parser.parse_args(argv)

    with REGISTRY.open(encoding="utf-8") as fh:
        profiles = json.load(fh)["profiles"]
    block = render_block(profiles)
    readme = README.read_text(encoding="utf-8")
    if BEGIN not in readme or END not in readme:
        print(f"error: {README} is missing the supported-hardware markers", file=sys.stderr)
        return 1
    if readme.index(BEGIN) > readme.index(END):
        print(f"error: supported-hardware markers are out of order in {README}", file=sys.stderr)
        return 1

    start = readme.index(BEGIN)
    end = readme.index(END) + len(END)
    updated = readme[:start] + block + readme[end:]
    if updated == readme:
        print("Supported hardware section is up to date")
        return 0
    if args.check:
        print(f"error: {README} supported-hardware section is out of date", file=sys.stderr)
        return 1
    README.write_text(updated, encoding="utf-8")
    print(f"Updated supported-hardware section in {README}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
