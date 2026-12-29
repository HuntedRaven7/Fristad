#!/usr/bin/env python3
"""Blocking CI gate for asset provenance and license allowlisting.

Any added or modified asset under ``themes/*/backgrounds/``, ``assets/``,
``default/plymouth/`` or ``icons/`` must have an entry in the nearest relevant
``CREDITS.md``, and the section holding that entry must name an allowed license:

    MIT, CC0, CC-BY, Apache-2.0, PD, Fristad-original

Modes:
  default   check files added/changed between --base and --head (git diff)
  --files   check an explicit list of relative paths (offline / tests)
  --all     audit every asset in the checkout

A single backticked filename or glob in CREDITS.md counts as an entry, e.g.
``- `fristad-gradient.png` — procedural art (MIT, Fristad)``. Credit files
themselves and text/config files are not treated as assets.
"""

import argparse
import fnmatch
import hashlib
import json
import os
import re
import subprocess
import sys
from dataclasses import dataclass
from pathlib import Path, PurePosixPath

ALLOWED_LICENSES = {
    "MIT": re.compile(r"\bMIT\b", re.I),
    "CC0": re.compile(r"\bCC0(?:\s*(?:1\.0|public\s+domain))?\b", re.I),
    "CC-BY": re.compile(r"\bCC[\s-]?BY(?:[\s-]?[0-9]\.[0-9]|[\s-]?(?:SA|NC|ND|4\.0))*\b", re.I),
    "Apache-2.0": re.compile(r"\bApache[\s-]?2\.0\b", re.I),
    "PD": re.compile(r"\b(?:PD|public\s+domain)\b", re.I),
    "Fristad-original": re.compile(r"\bFristad[\s-]?original\b", re.I),
}
LICENSE_LIST = ", ".join(ALLOWED_LICENSES)
DISALLOWED_ENTRY = re.compile(r"\b(?:all\s+rights\s+reserved|proprietary|unlicensed)\b", re.I)
HEADING = re.compile(r"^#{1,6}\s")
NON_ASSET_SUFFIXES = {".md", ".txt", ".json", ".toml", ".yml", ".yaml", ".py", ".sh",
                      ".plymouth", ".script", ".conf"}
NON_ASSET_NAMES = {"credits.md", "license", "license.md", "readme.md", "notice"}


@dataclass
class Violation:
    path: str
    reason: str
    credit_path: str = ""


def in_scope(rel):
    """Whether a relative POSIX path lies under a gated asset directory."""
    parts = PurePosixPath(rel).parts
    if len(parts) >= 4 and parts[0] == "themes" and parts[2] == "backgrounds":
        return True
    if len(parts) >= 2 and parts[0] in ("assets", "icons"):
        return True
    return len(parts) >= 3 and parts[:2] == ("default", "plymouth")


def is_asset(rel):
    path = PurePosixPath(rel)
    if not in_scope(rel):
        return False
    if path.name.lower() in NON_ASSET_NAMES:
        return False
    return path.suffix.lower() not in NON_ASSET_SUFFIXES


def credit_candidates(rel):
    """Nearest CREDITS.md first, walking from the asset's directory to root."""
    parent = PurePosixPath(rel).parent
    while True:
        yield (parent / "CREDITS.md").as_posix()
        if parent == PurePosixPath("."):
            return
        parent = parent.parent


def find_credit_file(root, rel):
    for candidate in credit_candidates(rel):
        if (root / candidate).is_file():
            return candidate
    return None


def sections(text):
    """Split a credit file into (heading, [(lineno, line), ...]) sections."""
    result = []
    heading = "(preamble)"
    body = []
    for lineno, line in enumerate(text.splitlines(), 1):
        if HEADING.match(line):
            if body:
                result.append((heading, body))
            heading = line
            body = []
        body.append((lineno, line))
    if body:
        result.append((heading, body))
    return result


def mentions_asset(line, rel, basename):
    for token in re.findall(r"`([^`]+)`", line):
        token = token.strip()
        if token in (rel, basename):
            return True
        if fnmatch.fnmatchcase(basename, token) or fnmatch.fnmatchcase(rel, token):
            return True
        if token.endswith("/") and rel.startswith(token):
            return True
    bare = re.search(r"(?<![A-Za-z0-9_.-])" + re.escape(basename) + r"(?![A-Za-z0-9_.-])", line)
    return bool(bare)


def allowed_licenses(text):
    return sorted(name for name, pattern in ALLOWED_LICENSES.items() if pattern.search(text))


def check_asset(root, rel):
    """Return a Violation for one asset path, or None when properly credited."""
    credit_path = find_credit_file(root, rel)
    if not credit_path:
        parent = PurePosixPath(rel).parent.as_posix()
        return Violation(rel, f"no {parent}/CREDITS.md entry (create a credit file with source, author and license)")
    text = (root / credit_path).read_text(encoding="utf-8", errors="replace")
    basename = PurePosixPath(rel).name
    matches = []
    for heading, body in sections(text):
        section_text = "\n".join([heading] + [line for _, line in body])
        licenses = allowed_licenses(section_text)
        for lineno, line in body:
            if mentions_asset(line, rel, basename):
                if DISALLOWED_ENTRY.search(line):
                    return Violation(rel, f"disallowed rights statement in {credit_path}:{lineno}", credit_path)
                if not licenses:
                    return Violation(
                        rel,
                        f"entry in {credit_path}:{lineno} has no allowed license ({LICENSE_LIST})",
                        credit_path,
                    )
                matches.append((lineno, licenses))
    if not matches:
        return Violation(rel, f"missing entry in {credit_path} for `{basename}`", credit_path)
    return None


def check_paths(root, paths):
    violations = []
    for raw in sorted(set(paths)):
        rel = str(raw).replace("\\", "/")
        while rel.startswith("./"):
            rel = rel[2:]
        rel = rel.lstrip("/")
        if not is_asset(rel):
            continue
        if not (root / rel).is_file():
            continue
        violation = check_asset(root, rel)
        if violation:
            violations.append(violation)
    return violations


def changed_paths(root, base, head):
    """Paths added or modified between two git refs."""
    cmd = ["git", "diff", "--name-only", "--diff-filter=ACMR", base, head]
    result = subprocess.run(cmd, cwd=root, capture_output=True, text=True, check=False)
    if result.returncode != 0:
        raise RuntimeError(result.stderr.strip() or "git diff failed")
    return [line.strip() for line in result.stdout.splitlines() if line.strip()]


def all_paths(root):
    return [path.relative_to(root).as_posix() for path in root.rglob("*") if path.is_file()]


def fingerprint(violations):
    rows = sorted(f"{v.path}:{v.reason}" for v in violations)
    return hashlib.sha256("\n".join(rows).encode()).hexdigest()[:16]


def render_summary(violations, mode):
    lines = [
        "## Asset credits and license gate",
        "",
        f"Scope: `{mode}` · violations: **{len(violations)}**",
        f"Fingerprint: `{fingerprint(violations)}`",
        "",
        f"Allowed licenses: {LICENSE_LIST}.",
        "",
    ]
    if not violations:
        lines.append("All checked assets are credited with an allowed license.")
    else:
        lines.append("| Asset | Problem |")
        lines.append("| --- | --- |")
        for row in violations[:100]:
            reason = row.reason.replace("|", "\\|")
            lines.append(f"| `{row.path}` | {reason} |")
        if len(violations) > 100:
            lines.append(f"| … | {len(violations) - 100} more |")
    return "\n".join(lines) + "\n"


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path.cwd())
    parser.add_argument("--base", default="HEAD~1", help="Base git ref for changed-asset mode")
    parser.add_argument("--head", default="HEAD", help="Head git ref for changed-asset mode")
    parser.add_argument("--files", nargs="+", help="Explicit relative paths to check instead of git diff")
    parser.add_argument("--all", action="store_true", help="Audit every asset in the checkout")
    parser.add_argument("--format", choices=("text", "json"), default="text")
    parser.add_argument("--summary", default=os.environ.get("GITHUB_STEP_SUMMARY"))
    args = parser.parse_args(argv)
    root = args.root.resolve()

    if args.all:
        mode = "all"
        paths = all_paths(root)
    elif args.files:
        mode = "explicit"
        paths = args.files
    else:
        mode = f"{args.base}..{args.head}"
        try:
            paths = changed_paths(root, args.base, args.head)
        except RuntimeError as exc:
            print(f"credits-gate: {exc}", file=sys.stderr)
            return 2

    violations = check_paths(root, paths)
    if args.format == "json":
        print(json.dumps([vars(v) for v in violations], indent=2))
    else:
        for row in violations:
            print(f"::error title=Asset credits gate::{row.path}: {row.reason}")
        summary = render_summary(violations, mode)
        print(summary, end="")
        if args.summary:
            with open(args.summary, "a", encoding="utf-8") as fh:
                fh.write(summary)
    return 1 if violations else 0


if __name__ == "__main__":
    sys.exit(main())
