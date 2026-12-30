#!/usr/bin/env python3
"""Small shared `gh` helper: one deduplicated issue per marker.

Used by CI scripts that keep a single open issue per concern (release
checklists, mirror health alerts, nightly failures). The marker is an HTML
comment in the issue body, so unrelated issues can never collide with it.
`gh` talks to the repository named in GH_REPO or the checkout's remote; the
`run` callable is injectable so tests stay offline.
"""

import json
import re
import subprocess


def subprocess_gh(cmd):
    result = subprocess.run(cmd, capture_output=True, text=True, check=False)
    if result.returncode != 0:
        raise RuntimeError(result.stderr.strip() or f"gh failed: {' '.join(cmd)}")
    return result.stdout.strip()


def with_marker(marker, body):
    return body if marker in body else f"{marker}\n\n{body}"


class Issues:
    def __init__(self, run=subprocess_gh):
        self.run = run

    def find_open(self, marker):
        out = self.run(["gh", "issue", "list", "--state", "open", "--limit", "200",
                        "--json", "number,title,body"])
        found = [issue for issue in json.loads(out or "[]") if marker in (issue.get("body") or "")]
        return sorted(found, key=lambda issue: issue["number"])

    def ensure_label(self, name, color="d73a4a", description=""):
        self.run(["gh", "label", "create", name, "--force", "--color", color,
                  "--description", description])

    def create(self, title, body, labels=()):
        cmd = ["gh", "issue", "create", "--title", title, "--body", body]
        for label in labels:
            cmd += ["--label", label]
        url = self.run(cmd)
        match = re.search(r"/issues/(\d+)\s*$", url)
        return int(match.group(1)) if match else None

    def edit(self, number, body, title=None):
        cmd = ["gh", "issue", "edit", str(number), "--body", body]
        if title:
            cmd += ["--title", title]
        self.run(cmd)

    def comment(self, number, body):
        self.run(["gh", "issue", "comment", str(number), "--body", body])

    def close(self, number, comment):
        self.run(["gh", "issue", "close", str(number), "--comment", comment])

    def upsert(self, marker, title, body, labels=(), comment_on_update=None):
        """Create the issue, or update the oldest open one carrying the marker.

        Newer duplicates are closed. Returns (action, number); action is
        created, updated or unchanged.
        """
        body = with_marker(marker, body)
        open_issues = self.find_open(marker)
        if not open_issues:
            return "created", self.create(title, body, labels)
        primary = open_issues[0]
        for extra in open_issues[1:]:
            self.close(extra["number"], f"Duplicate of #{primary['number']}.")
        if (primary.get("body") or "").strip() == body.strip() and primary.get("title") == title:
            return "unchanged", primary["number"]
        self.edit(primary["number"], body, title)
        if comment_on_update:
            self.comment(primary["number"], comment_on_update)
        return "updated", primary["number"]

    def resolve(self, marker, comment):
        """Close every open issue carrying the marker. Returns their numbers."""
        closed = []
        for issue in self.find_open(marker):
            self.close(issue["number"], comment)
            closed.append(issue["number"])
        return closed
