#!/usr/bin/env python3
"""Weekly freshness drift report for Fristad.

Settled policy (FRESHNESS-DECISIONS.md): full drift tracking of
Omarchy, Hyprland, Quickshell, Arch news and the CachyOS kernel, with
ranked cherry-pick candidates; docs drift warns. This complements
upstream-drift.yml (deep Omarchy commit/PR triage) with the wider,
shallower sweep: latest releases + Arch news in the window, one
deduplicated issue.

Sources (all overridable by env, so a renamed upstream is a vars
change, not a code change):
  FRESHNESS_OMARCHY_REPO     default omacom/fristad (upstream baseline repo)
  FRESHNESS_HYPRLAND_REPO    default hyprwm/Hyprland
  FRESHNESS_QUICKSHELL_REPO  default quickshell-mirror/quickshell
  FRESHNESS_CACHYOS_REPO     default CachyOS/linux-cachyos
  FRESHNESS_ARCH_NEWS_URL    default https://archlinux.org/feeds/news/
  FRESHNESS_WINDOW_DAYS      default 7
  FRESHNESS_DOCS_STALE_DAYS  default 180

A source that fails to fetch is reported as a warning line in the
report, never a hard failure: one upstream being down must not silence
the rest. The issue is created/updated via gh only when there is
something to report; an all-clear week writes only the step summary.
"""

import argparse
import json
import os
import subprocess
import sys
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET
from datetime import datetime, timedelta, timezone
from pathlib import Path

TITLE = "Freshness drift: weekly report"
LABEL = "freshness"
SECURITY_SIGNALS = ("security", "cve", "vulnerab", "regression", "crash", "fix")
# Rank: security-relevant first, then manual-intervention Arch news,
# then plain releases. Lower sorts earlier.
RANK_SECURITY, RANK_ARCH_NEWS, RANK_RELEASE, RANK_DOCS = 0, 1, 2, 3


def fetch(url):
    headers = {"User-Agent": "fristad-freshness", "Accept": "application/json"}
    token = os.environ.get("GH_TOKEN") or os.environ.get("GITHUB_TOKEN")
    if token and "api.github.com" in url:
        headers["Authorization"] = f"Bearer {token}"
    request = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(request, timeout=30) as response:
        return response.read()


def parse_date(value):
    try:
        return datetime.fromisoformat(value.replace("Z", "+00:00"))
    except (ValueError, AttributeError):
        return None


def github_releases(label, repo, since, items, warnings):
    try:
        data = json.loads(fetch(f"https://api.github.com/repos/{repo}/releases?per_page=10"))
    except (urllib.error.URLError, json.JSONDecodeError) as exc:
        warnings.append(f"{label} ({repo}): release fetch failed: {exc}")
        return
    for release in data:
        published = parse_date(release.get("published_at") or "")
        if not published or published < since:
            continue
        name = release.get("name") or release.get("tag_name") or "(untitled)"
        text = f"{name} {release.get('body') or ''}".lower()
        rank = RANK_SECURITY if any(s in text for s in SECURITY_SIGNALS) else RANK_RELEASE
        items.append((rank, label, f"[{name}]({release.get('html_url', '')})"
                                   f" — {published:%Y-%m-%d}"))


def arch_news(url, since, items, warnings):
    try:
        root = ET.fromstring(fetch(url))
    except (urllib.error.URLError, ET.ParseError) as exc:
        warnings.append(f"Arch news ({url}): fetch/parse failed: {exc}")
        return
    for item in root.iter("item"):
        title = (item.findtext("title") or "").strip()
        link = (item.findtext("link") or "").strip()
        pub = item.findtext("pubDate") or ""
        try:
            published = datetime.strptime(pub, "%a, %d %b %Y %H:%M:%S %z")
        except ValueError:
            continue
        if published < since:
            continue
        # Arch news is where manual-intervention upgrades are announced;
        # rank it just below security items.
        items.append((RANK_ARCH_NEWS, "Arch news",
                      f"[{title}]({link}) — {published:%Y-%m-%d}"))


def docs_drift(stale_days, items, warnings):
    """Warn on docs untouched for a long time while code moved.

    TODO: replace this age heuristic with a generated-from-source check
    once the docs generation mapping exists (freshness decision 5).
    """
    docs = sorted(Path("docs").glob("*.md"))
    if not docs:
        return
    cutoff = datetime.now(timezone.utc) - timedelta(days=stale_days)
    stale = []
    for doc in docs:
        try:
            out = subprocess.run(
                ["git", "log", "-1", "--format=%cI", "--", str(doc)],
                capture_output=True, text=True, timeout=30, check=True,
            ).stdout.strip()
        except (subprocess.SubprocessError, OSError) as exc:
            warnings.append(f"docs drift: git log failed for {doc}: {exc}")
            return
        touched = parse_date(out)
        if touched and touched < cutoff:
            stale.append(f"`{doc}` (last touched {touched:%Y-%m-%d})")
    if stale:
        items.append((RANK_DOCS, "Docs drift (warn)",
                      f"{len(stale)} doc(s) untouched for >{stale_days}d: "
                      + ", ".join(stale[:10])
                      + (" …" if len(stale) > 10 else "")))


def render(items, warnings, since):
    lines = [f"Freshness sweep since {since:%Y-%m-%d}. Ranked: security-relevant"
             " first, then Arch news (manual-intervention risk), then releases,"
             " then docs drift. Cherry-pick deliberately; nothing auto-syncs.", ""]
    current = None
    for rank, label, text in sorted(items):
        if label != current:
            lines += [f"## {label}", ""]
            current = label
        lines.append(f"- {text}")
    if warnings:
        lines += ["", "## Source warnings", ""]
        lines += [f"- {w}" for w in warnings]
    lines += ["", f"<!-- freshness-window: {since:%Y-%m-%d} -->"]
    return "\n".join(lines) + "\n"


def upsert_issue(body):
    """Create or update the single open freshness issue via gh."""
    found = subprocess.run(
        ["gh", "issue", "list", "--state", "open", "--limit", "100",
         "--search", f"in:title {TITLE}", "--json", "number,title"],
        capture_output=True, text=True, timeout=60,
    )
    number = None
    if found.returncode == 0:
        for issue in json.loads(found.stdout or "[]"):
            if issue.get("title") == TITLE:
                number = issue["number"]
                break
    Path("/tmp/freshness-body.md").write_text(body, encoding="utf-8")
    if number:
        subprocess.run(["gh", "issue", "edit", str(number),
                        "--body-file", "/tmp/freshness-body.md"], check=True)
        print(f"Updated freshness issue #{number}")
    else:
        created = subprocess.run(
            ["gh", "issue", "create", "--title", TITLE,
             "--body-file", "/tmp/freshness-body.md", "--label", LABEL],
            capture_output=True, text=True,
        )
        if created.returncode != 0:  # label may not exist yet
            subprocess.run(["gh", "issue", "create", "--title", TITLE,
                            "--body-file", "/tmp/freshness-body.md"], check=True)
        print("Created freshness issue")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dry-run", action="store_true",
                        help="print the report without touching issues")
    args = parser.parse_args()

    window = int(os.environ.get("FRESHNESS_WINDOW_DAYS", "7"))
    since = datetime.now(timezone.utc) - timedelta(days=window)
    items, warnings = [], []
    github_releases("Omarchy", os.environ.get("FRESHNESS_OMARCHY_REPO", "omacom/fristad"),
                    since, items, warnings)
    github_releases("Hyprland", os.environ.get("FRESHNESS_HYPRLAND_REPO", "hyprwm/Hyprland"),
                    since, items, warnings)
    github_releases("Quickshell",
                    os.environ.get("FRESHNESS_QUICKSHELL_REPO", "quickshell-mirror/quickshell"),
                    since, items, warnings)
    github_releases("CachyOS kernel",
                    os.environ.get("FRESHNESS_CACHYOS_REPO", "CachyOS/linux-cachyos"),
                    since, items, warnings)
    arch_news(os.environ.get("FRESHNESS_ARCH_NEWS_URL", "https://archlinux.org/feeds/news/"),
              since, items, warnings)
    docs_drift(int(os.environ.get("FRESHNESS_DOCS_STALE_DAYS", "180")), items, warnings)

    for warning in warnings:
        print(f"::warning title=Freshness source::{warning}")
    if not items:
        print("Freshness: nothing new in the window; no issue filed.")
        return
    body = render(items, warnings, since)
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a", encoding="utf-8") as fh:
            fh.write(body)
    if args.dry_run:
        print(body)
    else:
        upsert_issue(body)


if __name__ == "__main__":
    sys.exit(main())
