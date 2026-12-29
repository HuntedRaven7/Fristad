#!/usr/bin/env python3
"""Check the source tree for forbidden upstream endpoints, commands, keys and
dropped-system references.

Rules live in .github/grep-gates/gates.json and explicit nominative/attribution
exceptions live in .github/grep-gates/allowlist.txt. A single line can also opt
out with `# fristad:allow=<gate-id> <reason>`.

Modes:
  --mode=strict  exit 1 when any violation is found
  --mode=report  print violations as warnings and exit 0
"""

import argparse
import fnmatch
import hashlib
import json
import os
import re
import sys
from dataclasses import dataclass
from pathlib import Path

GATE_DIR = Path(".github/grep-gates")
INLINE_ALLOW = re.compile(r"fristad:allow=([a-z0-9-]+)(?:\s+(.+?))?\s*$")
MAX_ANNOTATIONS_PER_GATE = 20


@dataclass
class Violation:
    gate: str
    path: str
    line: int
    text: str
    pattern: str


@dataclass
class AllowEntry:
    gate: str
    path_glob: str
    pattern: re.Pattern
    reason: str


def load_config(root):
    gate_dir = root / GATE_DIR
    with (gate_dir / "gates.json").open(encoding="utf-8") as fh:
        config = json.load(fh)
    allow = []
    allow_path = gate_dir / "allowlist.txt"
    if allow_path.exists():
        for lineno, raw in enumerate(allow_path.read_text(encoding="utf-8").splitlines(), 1):
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            parts = [part.strip() for part in line.split("|")]
            if len(parts) != 4 or not all(parts) or not parts[3]:
                raise ValueError(f"{allow_path}:{lineno}: expected gate | glob | regex | reason")
            allow.append(AllowEntry(parts[0], parts[1], re.compile(parts[2]), parts[3]))
    return config, allow


def path_matches(path, include, exclude):
    if include and not any(fnmatch.fnmatch(path, glob) for glob in include):
        return False
    return not any(fnmatch.fnmatch(path, glob) for glob in exclude)


def is_binary(path):
    with path.open("rb") as fh:
        return b"\0" in fh.read(8192)


def scan(root, config, allow, subtree=None):
    skip_dirs = tuple(config.get("skip_dirs", []))
    skip_suffixes = tuple(config.get("skip_suffixes", []))
    gates = []
    for gate in config["gates"]:
        gates.append((gate["id"], gate.get("include", ["**/*"]), gate.get("exclude", []),
                      [re.compile(pattern) for pattern in gate["patterns"]]))

    violations = []
    allowed_count = 0
    for path in sorted(root.rglob("*")):
        if not path.is_file():
            continue
        rel = path.relative_to(root).as_posix()
        if subtree and rel != subtree and not rel.startswith(subtree + "/"):
            continue
        if any(rel == skip or rel.startswith(skip + "/") for skip in skip_dirs):
            continue
        if path.suffix.lower() in skip_suffixes or is_binary(path):
            continue
        try:
            lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
        except OSError:
            continue

        for lineno, line in enumerate(lines, 1):
            for gate_id, include, exclude, patterns in gates:
                if not path_matches(rel, include, exclude):
                    continue
                inline = INLINE_ALLOW.search(line)
                if inline and inline.group(1) == gate_id and inline.group(2):
                    allowed_count += 1
                    continue
                if any(entry.gate == gate_id and fnmatch.fnmatch(rel, entry.path_glob)
                       and entry.pattern.search(line) for entry in allow):
                    allowed_count += 1
                    continue
                for pattern in patterns:
                    match = pattern.search(line)
                    if match:
                        violations.append(Violation(gate_id, rel, lineno, line.strip(), match.group(0)))
                        break
    return violations, allowed_count


def window_fingerprint(violations):
    rows = sorted(f"{v.gate}:{v.path}:{v.line}:{v.pattern}" for v in violations)
    return hashlib.sha256("\n".join(rows).encode()).hexdigest()[:16]


def render_summary(violations, allowed_count, mode, summary_path=None):
    by_gate = {}
    for violation in violations:
        by_gate.setdefault(violation.gate, []).append(violation)

    lines = ["## Source-tree gates", ""]
    lines.append(f"Mode: `{mode}` · violations: **{len(violations)}** · explicit allowances used: {allowed_count}")
    lines.append(f"Fingerprint: `{window_fingerprint(violations)}`")
    lines.append("")
    if not violations:
        lines.append("All gates passed.")
    for gate_id, rows in sorted(by_gate.items()):
        lines.append("")
        lines.append(f"### `{gate_id}` ({len(rows)})")
        lines.append("")
        for row in rows[:MAX_ANNOTATIONS_PER_GATE]:
            lines.append(f"- `{row.path}:{row.line}` — `{row.pattern}`")
        if len(rows) > MAX_ANNOTATIONS_PER_GATE:
            lines.append(f"- … {len(rows) - MAX_ANNOTATIONS_PER_GATE} more")
    text = "\n".join(lines) + "\n"
    if summary_path:
        Path(summary_path).open("a", encoding="utf-8").write(text)
    return text


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path.cwd())
    parser.add_argument("--subtree", default=None, help="Restrict the scan to one relative path")
    parser.add_argument("--mode", choices=("strict", "report"), default="strict")
    parser.add_argument("--format", choices=("text", "json"), default="text")
    parser.add_argument("--summary", default=os.environ.get("GITHUB_STEP_SUMMARY"))
    args = parser.parse_args(argv)

    config, allow = load_config(args.root)
    violations, allowed_count = scan(args.root, config, allow, args.subtree)
    if args.format == "json":
        print(json.dumps([vars(v) for v in violations], indent=2))
    else:
        by_gate = {}
        for violation in violations:
            by_gate.setdefault(violation.gate, []).append(violation)
        for gate_id, rows in sorted(by_gate.items()):
            annotation = "::error" if args.mode == "strict" else "::warning"
            for row in rows[:MAX_ANNOTATIONS_PER_GATE]:
                print(f"{annotation} title=Gate {gate_id}::{row.path}:{row.line}: {row.pattern} ({row.text})")
            if len(rows) > MAX_ANNOTATIONS_PER_GATE:
                print(f"grep-gates: {len(rows) - MAX_ANNOTATIONS_PER_GATE} more {gate_id} violations (see step summary)")
        print(render_summary(violations, allowed_count, args.mode, args.summary))
    return 1 if args.mode == "strict" and violations else 0


if __name__ == "__main__":
    sys.exit(main())
