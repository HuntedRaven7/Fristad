#!/usr/bin/env python3
"""Weekly upstream drift report for Fristad.

Fetches changes from omacom/omarchy since the last successful run, summarizes
releases and notable merged PRs/commits as manual cherry-pick candidates, and
opens a single GitHub issue with the window's provenance. Stale drift issues are
closed with a pointer to the new one.

There is no automatic upstream sync: Fristad pins its baseline at upstream
v4.6.3 and cherry-picks deliberately, applying the s/omarchy/fristad/ rename.
"""

import argparse
import hashlib
import json
import os
import re
import sys
import urllib.error
import urllib.request
from datetime import datetime, timedelta, timezone
from pathlib import Path

UPSTREAM = "omacom/omarchy"
BASELINE = "v4.6.3"
LABEL = "upstream-drift"
TITLE_PREFIX = "Upstream drift:"
API_BASE = "https://api.github.com"
MARKER = "<!-- drift-window: {} -->"

HIGH_SIGNALS = ("security", "cve", "regression", "crash", "vulnerab", "broken", "break", "fix")
AREA_SIGNALS = (
    ("boot/install", ("boot", "limine", "installer", "iso", "uki", "snapper")),
    ("updates/packages", ("pacman", "update", "migration", "keyring", "package", "repo")),
    ("desktop/shell", ("hyprland", "quickshell", "wayland", "panel", "bar", "lock", "sleep")),
    ("hardware", ("nvidia", "amd", "intel", "bluetooth", "wifi", "audio", "fingerprint")),
    ("themes", ("theme", "wallpaper", "colors.toml", "plymouth")),
)
NOISE_SIGNALS = ("translate", "translation", "typo", "readme", "i18n", "chore", "bump", "lint", "docs")


def utcnow():
    return datetime.now(timezone.utc).replace(microsecond=0)


def parse_iso(value):
    return datetime.fromisoformat(value.replace("Z", "+00:00")).astimezone(timezone.utc)


def iso(date):
    return date.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def api_get(url, token=None, api_base=API_BASE):
    full = url if url.startswith("https://") else api_base.rstrip("/") + url
    headers = {"Accept": "application/vnd.github+json", "User-Agent": "fristad-upstream-drift/1.0"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    req = urllib.request.Request(full, headers=headers)
    with urllib.request.urlopen(req, timeout=30) as resp:
        return json.load(resp)


def api_write(method, url, payload, token, api_base=API_BASE):
    full = url if url.startswith("https://") else api_base.rstrip("/") + url
    body = json.dumps(payload).encode("utf-8")
    headers = {
        "Accept": "application/vnd.github+json",
        "Content-Type": "application/json",
        "User-Agent": "fristad-upstream-drift/1.0",
        "Authorization": f"Bearer {token}",
    }
    req = urllib.request.Request(full, data=body, headers=headers, method=method)
    with urllib.request.urlopen(req, timeout=30) as resp:
        return json.load(resp)


class IssueClient:
    """Minimal GitHub issues client, injectable for offline tests."""

    def __init__(self, owner, repo, token, api_base=API_BASE):
        self.owner = owner
        self.repo = repo
        self.token = token
        self.api_base = api_base

    def endpoint(self, suffix=""):
        return f"/repos/{self.owner}/{self.repo}/issues{suffix}"

    def list_open(self, label):
        issues = []
        for page in range(1, 6):
            batch = api_get(
                f"{self.endpoint()}?state=open&labels={label}&per_page=100&page={page}",
                self.token, self.api_base,
            )
            issues.extend(batch)
            if len(batch) < 100:
                break
        return issues

    def create(self, title, body, labels):
        return api_write("POST", self.endpoint(), {"title": title, "body": body, "labels": labels},
                         self.token, self.api_base)

    def add_comment(self, number, body):
        return api_write("POST", self.endpoint(f"/{number}/comments"), {"body": body},
                         self.token, self.api_base)

    def close(self, number, comment=None):
        if comment:
            self.add_comment(number, comment)
        return api_write("PATCH", self.endpoint(f"/{number}"), {"state": "closed"},
                         self.token, self.api_base)


def paginate(api_get, path, token, api_base, pages=3):
    rows = []
    for page in range(1, pages + 1):
        sep = "&" if "?" in path else "?"
        batch = api_get(f"{path}{sep}per_page=100&page={page}", token, api_base)
        rows.extend(batch)
        if len(batch) < 100:
            break
    return rows


def last_success(api_get, owner, repo, token, api_base):
    """Timestamp of the last successful drift workflow run, with 1h overlap."""
    try:
        data = api_get(f"/repos/{owner}/{repo}/actions/workflows/upstream-drift.yml/runs"
                       f"?status=success&per_page=1", token, api_base)
        runs = data.get("workflow_runs") or []
        if runs:
            return parse_iso(runs[0]["created_at"]) - timedelta(hours=1)
    except (urllib.error.URLError, KeyError, ValueError):
        pass
    return None


def collect(api_get, since, until, token=None, api_base=API_BASE):
    """Fetch releases, commits and merged PRs from the upstream repo in a window."""
    start, end = iso(since), iso(until)
    releases = [
        item for item in paginate(api_get, f"/repos/{UPSTREAM}/releases", token, api_base)
        if item.get("published_at") and start <= item["published_at"] <= end
    ]
    commits_raw = paginate(api_get, f"/repos/{UPSTREAM}/commits?since={start}&until={end}",
                           token, api_base, pages=3)
    commits = [
        item for item in commits_raw
        if item.get("sha") and not item.get("commit", {}).get("message", "").startswith("Merge ")
    ]
    pulls = [
        item for item in paginate(api_get, f"/repos/{UPSTREAM}/pulls?state=closed&sort=updated&direction=desc",
                                  token, api_base, pages=5)
        if item.get("merged_at") and start <= item["merged_at"] <= end
    ]
    return {"releases": releases, "commits": commits, "pulls": pulls,
            "head_sha": commits_raw[0]["sha"] if commits_raw else None}


def score(text, labels=()):
    lowered = f"{text} {' '.join(labels)}".lower()
    points = 3 * sum(1 for word in HIGH_SIGNALS if word in lowered)
    points += sum(1 for _, words in AREA_SIGNALS if any(word in lowered for word in words))
    points -= 2 * sum(1 for word in NOISE_SIGNALS if word in lowered)
    return max(points, 0)


def area(text):
    lowered = text.lower()
    for name, words in AREA_SIGNALS:
        if any(word in lowered for word in words):
            return name
    return "other"


def field(item, key):
    return key(item) if callable(key) else item.get(key)


def notable(items, limit, title_key, date_key, label_key=None):
    ranked = []
    for item in items:
        title = field(item, title_key) or ""
        labels = [l["name"] if isinstance(l, dict) else str(l)
                  for l in (item.get(label_key) or [])] if label_key else []
        points = score(title, labels)
        if points == 0:
            continue
        ranked.append((points, field(item, date_key) or "", item))
    ranked.sort(key=lambda row: (row[0], row[1]), reverse=True)
    return ranked[:limit]


def cell(text):
    return re.sub(r"\s+", " ", str(text or "")).replace("|", "\\|").strip()


def window_fingerprint(since, until, head_sha):
    raw = f"{iso(since)}|{iso(until)}|{head_sha or ''}"
    return hashlib.sha256(raw.encode()).hexdigest()[:16]


def render(since, until, changes, head_sha, prev_sha=None, limit=20):
    start, end = iso(since), iso(until)
    fingerprint = window_fingerprint(since, until, head_sha)
    lines = [
        MARKER.format(fingerprint),
        f"# {TITLE_PREFIX} {start} to {end}",
        "",
        f"Fristad is pinned to upstream baseline `{BASELINE}`. This is a manual "
        "cherry-pick digest of `omacom/omarchy` changes, not an automatic sync. "
        "For any patch you take, apply the `s/omarchy/fristad/` rename (#5) and "
        "verify it against our trimmed scope (#13).",
        "",
        f"- Window: `{start}` → `{end}`",
        f"- Upstream head at scan: `{head_sha or 'unknown'}`",
        f"- Release tags: **{len(changes['releases'])}** · merged PRs: **{len(changes['pulls'])}** · commits: **{len(changes['commits'])}**",
    ]
    if prev_sha and head_sha and prev_sha != head_sha:
        lines.append(f"- Compare: https://github.com/{UPSTREAM}/compare/{prev_sha}...{head_sha}")
    lines.append(f"- Full upstream log: https://github.com/{UPSTREAM}/commits/quattro?since={start}&until={end}")
    lines.append("")

    if not any(changes.values()):
        lines.append("No upstream releases, merged PRs, or commits in this window.")
        return "\n".join(lines) + "\n"

    lines.extend(["## Releases", ""])
    if changes["releases"]:
        lines.append("| Tag | Published | Prerelease | Link |")
        lines.append("| --- | --- | --- | --- |")
        for release in changes["releases"][:10]:
            lines.append(f"| `{cell(release.get('tag_name'))}` | {cell(release.get('published_at'))} | "
                         f"{'yes' if release.get('prerelease') else 'no'} | {release.get('html_url', '')} |")
    else:
        lines.append("None in this window.")

    pulls = notable(changes["pulls"], limit, "title", "merged_at", "labels")
    lines.extend(["", "## Notable merged PRs (cherry-pick candidates)", ""])
    if pulls:
        lines.append("| Score | Area | PR | Merged |")
        lines.append("| --- | --- | --- | --- |")
        for points, date, pr in pulls:
            lines.append(f"| {points} | {area(pr.get('title', ''))} | "
                         f"[#{pr['number']} {cell(pr.get('title'))}]({pr.get('html_url', '')}) | "
                         f"{cell(date[:10])} |")
    else:
        lines.append("None scored above the noise threshold.")

    commits = notable(changes["commits"], limit, lambda c: c.get("commit", {}).get("message", "").splitlines()[0],
                      lambda c: c.get("commit", {}).get("committer", {}).get("date", ""))
    lines.extend(["", "## Notable commits", ""])
    if commits:
        lines.append("| Score | Area | Commit | Date |")
        lines.append("| --- | --- | --- | --- |")
        for points, date, commit in commits:
            title = commit.get("commit", {}).get("message", "").splitlines()[0]
            lines.append(f"| {points} | {area(title)} | "
                         f"[`{commit['sha'][:9]}` {cell(title)}]({commit.get('html_url', '')}) | "
                         f"{cell(date[:10])} |")
    else:
        lines.append("None scored above the noise threshold.")

    lines.extend([
        "",
        "## Triage checklist",
        "",
        "- [ ] Review candidates and pick only what fits Fristad's scope (#13)",
        "- [ ] Cherry-pick manually, applying the `s/omarchy/fristad/` rename (#5)",
        "- [ ] Run core CI, grep gates, and the release checklist (`.github/RELEASE.md`)",
        "- [ ] Close this issue once triaged (the next weekly run also closes stale drift issues)",
        "",
    ])
    return "\n".join(lines)


def run_once(api_get, issues, since=None, until=None, max_items=20, dry_run=False,
             close_stale=True, token=None, api_base=API_BASE, owner="HuntedRaven7", repo="Fristad"):
    end = until or utcnow()
    start = since or last_success(api_get, owner, repo, token, api_base) or (end - timedelta(days=7))
    if isinstance(start, str):
        start = parse_iso(start)
    if isinstance(end, str):
        end = parse_iso(end)
    changes = collect(api_get, start, end, token, api_base)
    head_sha = changes.get("head_sha")
    open_issues = issues.list_open(LABEL) if close_stale else []
    fingerprint = window_fingerprint(start, end, head_sha)

    if not any(changes.values()):
        for issue in open_issues:
            if not dry_run:
                issues.close(issue["number"], f"No upstream changes in `{iso(start)}` to `{iso(end)}`; closing stale drift issue.")
        return {"action": "none", "since": iso(start), "until": iso(end)}

    body = render(start, end, changes, head_sha, prev_sha=None, limit=max_items)
    title = f"{TITLE_PREFIX} {iso(start)} to {iso(end)}"
    duplicate = next((issue for issue in open_issues if MARKER.format(fingerprint) in (issue.get("body") or "")), None)
    if duplicate:
        return {"action": "deduped", "number": duplicate["number"], "issue_url": duplicate.get("html_url")}

    created = None
    if not dry_run:
        created = issues.create(title, body, [LABEL])
    for issue in open_issues:
        if issue["number"] != (created or {}).get("number") and not dry_run:
            link = (created or {}).get("html_url") or "the new drift issue"
            issues.close(issue["number"], f"Superseded by {link} (window `{iso(start)}` to `{iso(end)}`).")
    return {
        "action": "dry-run" if dry_run else "created",
        "number": (created or {}).get("number"),
        "issue_url": (created or {}).get("html_url"),
        "since": iso(start),
        "until": iso(end),
        "fingerprint": fingerprint,
        "body": body,
    }


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--since", help="Start of the window (ISO 8601); default: last successful run or 7 days ago")
    parser.add_argument("--until", help="End of the window (ISO 8601); default: now")
    parser.add_argument("--max-items", type=int, default=20)
    parser.add_argument("--dry-run", action="store_true", help="Print the report without creating or closing issues")
    parser.add_argument("--no-close-stale", action="store_true")
    parser.add_argument("--api-base", default=API_BASE)
    parser.add_argument("--output", type=Path, help="Write the report to a file as well as the step summary")
    parser.add_argument("--owner", default=os.environ.get("GITHUB_REPOSITORY_OWNER", "HuntedRaven7"))
    parser.add_argument("--repo", default=os.environ.get("GITHUB_REPOSITORY", "HuntedRaven7/Fristad").split("/")[-1])
    args = parser.parse_args(argv)

    token = os.environ.get("GH_TOKEN") or os.environ.get("GITHUB_TOKEN")
    issues = IssueClient(args.owner, args.repo, token, args.api_base)
    result = run_once(api_get, issues, args.since, args.until, args.max_items, args.dry_run,
                      not args.no_close_stale, token, args.api_base, args.owner, args.repo)

    if result.get("body"):
        if args.output:
            args.output.write_text(result["body"], encoding="utf-8")
        summary = os.environ.get("GITHUB_STEP_SUMMARY")
        if summary:
            with open(summary, "a", encoding="utf-8") as fh:
                fh.write(result["body"])
        if args.dry_run:
            print(result["body"])
    print(f"upstream-drift: {result['action']} ({result.get('since')} to {result.get('until')})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
