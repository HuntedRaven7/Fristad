#!/usr/bin/env python3
"""Collect warn-only CI lint findings and maintain one rolling GitHub issue.

Linters (shellcheck, shfmt, qmllint, Hyprland config parse, bar.toml schema)
run as warnings in CI and never fail the workflow. This script normalises their
output, prints GitHub warning annotations, and uses ``gh`` (with GH_TOKEN) to
keep a single deduplicated issue:

  - findings present: create one rolling issue, or update its body when the
    fingerprint changes; never open a second issue for the same findings
  - no findings: close the rolling issue with a "clean" comment

The rolling issue is identified by a marker in its body, so it cannot collide
with unrelated issues carrying a lint label.
"""

import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path

MARKER = "<!-- fristad-lint-issue: rolling -->"
DEFAULT_TITLE = "CI lint findings (non-blocking)"
MAX_PER_CATEGORY = 80
MAX_ANNOTATIONS = 50
GCC_LINE = re.compile(
    r"^(?P<path>[^:\s][^:]*):(?P<line>\d+):(?:(?P<column>\d+):)?\s*"
    r"(?:(?P<severity>error|warning|note|style):\s*)?(?P<message>.*)$"
)
HUNK = re.compile(r"^@@ -\d+(?:,\d+)? \+(?P<line>\d+)(?:,\d+)? @@")


@dataclass(frozen=True)
class Finding:
    category: str
    path: str
    line: int
    column: int
    message: str


def parse_gcc(text, category="lint"):
    findings = []
    for raw in text.splitlines():
        line = raw.strip()
        if not line:
            continue
        match = GCC_LINE.match(line)
        if match:
            findings.append(Finding(
                category,
                match.group("path"),
                int(match.group("line")),
                int(match.group("column") or 0),
                match.group("message").strip(),
            ))
        else:
            findings.append(Finding(category, "", 0, 0, line))
    return findings


def parse_shfmt_diff(text, category="shfmt"):
    """Turn `shfmt -d` unified diff hunks into file:line warnings."""
    findings = []
    path = ""
    for line in text.splitlines():
        if line.startswith("--- "):
            path = line[4:].split("\t", 1)[0].strip()
        elif line.startswith("+++ "):
            continue
        else:
            hunk = HUNK.match(line)
            if hunk and path:
                findings.append(Finding(
                    category, path, int(hunk.group("line")), 0,
                    "shfmt formatting differs; run shfmt -w on this script",
                ))
    return findings


def parse_json(text, default_category="lint"):
    data = json.loads(text)
    if isinstance(data, dict):
        data = data.get("findings") or []
    findings = []
    for item in data:
        if isinstance(item, str):
            findings.extend(parse_gcc(item, default_category))
            continue
        findings.append(Finding(
            str(item.get("category") or default_category),
            str(item.get("path") or ""),
            int(item.get("line") or 0),
            int(item.get("column") or 0),
            str(item.get("message") or "").strip(),
        ))
    return findings


TOOL_CATEGORIES = ("shellcheck", "shfmt", "qmllint", "hyprland", "bar-toml")


def load_file(path, default_category="lint"):
    text = Path(path).read_text(encoding="utf-8", errors="replace")
    name = Path(path).name.lower()
    for tool in TOOL_CATEGORIES:
        if tool in name:
            default_category = tool
            break
    stripped = text.lstrip()
    if "shfmt" in name and ("--- " in text or "+++ " in text):
        return parse_shfmt_diff(text, "shfmt")
    if stripped.startswith(("[", "{")):
        try:
            return parse_json(text, default_category)
        except (ValueError, TypeError):
            pass
    return parse_gcc(text, default_category)


def load_findings(paths, default_category="lint"):
    seen = set()
    findings = []
    for path in paths:
        for finding in load_file(path, default_category):
            if finding not in seen:
                seen.add(finding)
                findings.append(finding)
    return sorted(findings, key=lambda f: (f.category, f.path, f.line, f.column, f.message))


def fingerprint(findings):
    rows = sorted(f"{f.category}|{f.path}|{f.line}|{f.column}|{f.message}" for f in findings)
    return hashlib.sha256("\n".join(rows).encode()).hexdigest()[:16]


def render_body(findings, fp, context):
    lines = [
        MARKER,
        "",
        f"# {context.get('title', DEFAULT_TITLE)}",
        "",
        "Lint findings are warnings and do **not** block merges. This rolling issue is "
        "updated when findings change and closed automatically once every lint check is clean.",
        "",
        f"- Fingerprint: `{fp}`",
        f"- Findings: **{len(findings)}**",
        f"- Last seen: `{context.get('commit') or 'unknown'}`",
    ]
    if context.get("run_url"):
        lines.append(f"- Run: {context['run_url']}")
    lines.append(f"- Updated: {datetime.now(timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')}")
    lines.append("")

    by_category = {}
    for finding in findings:
        by_category.setdefault(finding.category, []).append(finding)
    if not by_category:
        lines.append("No lint findings.")
    for category, rows in sorted(by_category.items()):
        lines.extend([f"## `{category}` ({len(rows)})", ""])
        for row in rows[:MAX_PER_CATEGORY]:
            loc = f"`{row.path}:{row.line}:{row.column}`" if row.path else "(general)"
            lines.append(f"- {loc} — {row.message}")
        if len(rows) > MAX_PER_CATEGORY:
            lines.append(f"- … {len(rows) - MAX_PER_CATEGORY} more")
        lines.append("")
    return "\n".join(lines).rstrip() + "\n"


def body_fingerprint(body):
    match = re.search(r"^- Fingerprint: `([0-9a-f]{16})`$", body or "", flags=re.M)
    return match.group(1) if match else None


def render_summary(findings, fp, action):
    lines = [
        "## Lint warnings (non-blocking)",
        "",
        f"Findings: **{len(findings)}** · fingerprint: `{fp}` · issue action: `{action}`",
        "",
    ]
    if not findings:
        lines.append("All lint checks are clean.")
        return "\n".join(lines) + "\n"
    by_category = {}
    for finding in findings:
        by_category.setdefault(finding.category, []).append(finding)
    for category, rows in sorted(by_category.items()):
        lines.append(f"### `{category}` ({len(rows)})")
        lines.append("")
        for row in rows[:30]:
            loc = f"`{row.path}:{row.line}:{row.column}`" if row.path else "(general)"
            lines.append(f"- {loc} — {row.message}")
        if len(rows) > 30:
            lines.append(f"- … {len(rows) - 30} more")
        lines.append("")
    return "\n".join(lines) + "\n"


def subprocess_gh(cmd):
    result = subprocess.run(cmd, capture_output=True, text=True, check=False)
    if result.returncode != 0:
        raise RuntimeError(result.stderr.strip() or f"gh failed: {' '.join(cmd)}")
    return result.stdout.strip()


class GhClient:
    """Small `gh` issue client, injectable for offline tests."""

    def __init__(self, run=subprocess_gh):
        self.run = run

    def list_open(self):
        out = self.run(["gh", "issue", "list", "--state", "open", "--limit", "100",
                        "--json", "number,body"])
        return json.loads(out or "[]")

    def create(self, title, body, labels=()):
        cmd = ["gh", "issue", "create", "--title", title, "--body", body]
        for label in labels:
            cmd.extend(["--label", label])
        return json.loads(self.run(cmd) or "{}")

    def edit(self, number, body):
        self.run(["gh", "issue", "edit", str(number), "--body", body])

    def close(self, number, comment):
        self.run(["gh", "issue", "close", str(number), "--comment", comment])


def sync_issue(findings, client, context=None, dry_run=False, labels=()):
    """Create, update or close the single rolling lint issue."""
    context = context or {}
    fp = fingerprint(findings)
    rolling = [issue for issue in client.list_open() if MARKER in (issue.get("body") or "")]
    rolling.sort(key=lambda issue: issue.get("number", 0))
    title = context.get("title", DEFAULT_TITLE)
    ref = context.get("run_url") or context.get("commit") or "CI"

    if not findings:
        for issue in rolling:
            if not dry_run:
                client.close(issue["number"], f"CI lint is clean as of {ref}; closing this rolling issue.")
        return {"action": "closed" if rolling else "clean", "fingerprint": fp, "number": None}

    body = render_body(findings, fp, context)
    if rolling:
        primary = rolling[0]
        if body_fingerprint(primary.get("body")) == fp:
            action = "deduped"
        else:
            action = "updated"
            if not dry_run:
                client.edit(primary["number"], body)
        for extra in rolling[1:]:
            if not dry_run:
                client.close(extra["number"], f"Superseded by rolling lint issue #{primary['number']}.")
        return {"action": action, "fingerprint": fp, "number": primary["number"]}

    number = None
    if not dry_run:
        number = client.create(title, body, labels).get("number")
    return {"action": "dry-run-created" if dry_run else "created", "fingerprint": fp, "number": number}


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--findings", action="append", default=[], help="Linter output file (repeatable)")
    parser.add_argument("--category", default="lint", help="Default category for unlabelled findings")
    parser.add_argument("--title", default=DEFAULT_TITLE)
    parser.add_argument("--label", action="append", default=[], help="Label for a newly created issue")
    parser.add_argument("--commit", default=os.environ.get("GITHUB_SHA", ""))
    parser.add_argument("--run-url", default="")
    parser.add_argument("--output", type=Path, help="Write the issue body to this file")
    parser.add_argument("--summary", default=os.environ.get("GITHUB_STEP_SUMMARY"))
    parser.add_argument("--dry-run", action="store_true", help="Report without mutating issues")
    parser.add_argument("--skip-issue", action="store_true", help="Collect and report findings only")
    parser.add_argument("--format", choices=("text", "json"), default="text")
    args = parser.parse_args(argv)

    findings = load_findings(args.findings, args.category)
    fp = fingerprint(findings)
    context = {"title": args.title, "commit": args.commit, "run_url": args.run_url}

    if args.skip_issue:
        result = {"action": "skipped", "fingerprint": fp, "number": None}
    else:
        try:
            result = sync_issue(findings, GhClient(), context, args.dry_run, args.label)
        except (RuntimeError, ValueError) as exc:
            print(f"::warning title=CI lint issue sync failed::{exc}", file=sys.stderr)
            result = {"action": "sync-failed", "fingerprint": fp, "number": None}

    if args.output:
        args.output.write_text(render_body(findings, fp, context), encoding="utf-8")

    summary = render_summary(findings, fp, result["action"])
    if args.summary:
        with open(args.summary, "a", encoding="utf-8") as fh:
            fh.write(summary)

    if args.format == "json":
        print(json.dumps({"action": result["action"], "fingerprint": fp,
                          "count": len(findings), "findings": [vars(f) for f in findings]}, indent=2))
    else:
        for finding in findings[:MAX_ANNOTATIONS]:
            loc = f"{finding.path}:{finding.line}:{finding.column}" if finding.path else "CI"
            print(f"::warning title=CI lint ({finding.category})::{loc}: {finding.message}")
        if len(findings) > MAX_ANNOTATIONS:
            print(f"lint.py: {len(findings) - MAX_ANNOTATIONS} more warnings (see step summary)")
        print(summary, end="")
        print(f"lint.py: {result['action']} ({len(findings)} findings, fingerprint {fp})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
