#!/usr/bin/env python3
"""Offline tests for the weekly upstream drift digest and issue dedupe."""

import importlib.util
import unittest
from datetime import datetime, timedelta, timezone
from pathlib import Path

SCRIPT = Path(__file__).with_name("upstream-drift.py")
spec = importlib.util.spec_from_file_location("upstream_drift", SCRIPT)
drift = importlib.util.module_from_spec(spec)
spec.loader.exec_module(drift)

WINDOW_START = "2026-12-21T00:00:00Z"
WINDOW_END = "2026-12-28T00:00:00Z"


class FakeIssues:
    def __init__(self, open_issues=None):
        self.open = list(open_issues or [])
        self.created = []
        self.closed = []

    def list_open(self, label):
        return [issue for issue in self.open if label in issue.get("labels", [])]

    def create(self, title, body, labels):
        issue = {"number": 100 + len(self.created) + 1, "title": title, "body": body,
                 "labels": labels, "html_url": f"https://github.com/example/repo/issues/{100 + len(self.created) + 1}"}
        self.created.append(issue)
        self.open.append(issue)
        return issue

    def close(self, number, comment=None):
        self.closed.append((number, comment))
        self.open = [issue for issue in self.open if issue["number"] != number]


def fake_api(url, *args):
    if "/releases" in url:
        return [{"tag_name": "v4.6.4", "published_at": "2026-12-25T12:00:00Z",
                 "prerelease": False, "html_url": "https://github.com/omacom/omarchy/releases/tag/v4.6.4"}]
    if "/commits" in url:
        return [{"sha": "abc123456789", "html_url": "https://github.com/omacom/omarchy/commit/abc123456789",
                 "commit": {"message": "fix(security): tighten polkit rule",
                            "committer": {"date": "2026-12-26T10:00:00Z"}}}]
    if "/pulls" in url:
        return [
            {"number": 9001, "title": "fix: regression in Hyprland monitor scaling",
             "merged_at": "2026-12-26T09:00:00Z", "labels": [{"name": "bug"}],
             "html_url": "https://github.com/omacom/omarchy/pull/9001"},
            {"number": 9002, "title": "docs: typo in README",
             "merged_at": "2026-12-26T08:00:00Z", "labels": [],
             "html_url": "https://github.com/omacom/omarchy/pull/9002"},
            {"number": 9003, "title": "bump dependency version",
             "merged_at": "2026-12-25T08:00:00Z", "labels": [{"name": "chore"}],
             "html_url": "https://github.com/omacom/omarchy/pull/9003"},
        ]
    raise AssertionError(f"unexpected API call: {url}")


def empty_api(url, *args):
    if any(kind in url for kind in ("/releases", "/commits", "/pulls")):
        return []
    raise AssertionError(f"unexpected API call: {url}")


class DriftTests(unittest.TestCase):
    def test_digest_filters_noise_and_includes_provenance_and_cherry_pick_guidance(self):
        issues = FakeIssues()
        result = drift.run_once(fake_api, issues, WINDOW_START, WINDOW_END, close_stale=False)
        self.assertEqual(result["action"], "created")
        body = result["body"]
        self.assertIn(drift.BASELINE, body)
        self.assertIn("s/omarchy/fristad/", body)
        self.assertIn("[#9001 fix: regression in Hyprland monitor scaling]", body)
        self.assertIn("v4.6.4", body)
        self.assertNotIn("#9002", body)
        self.assertNotIn("#9003", body)
        self.assertIn("fix(security): tighten polkit rule", body)

    def test_creates_one_issue_and_closes_stale_drift_issues(self):
        stale = {"number": 42, "title": "Upstream drift: old", "body": "old window",
                 "labels": [drift.LABEL], "html_url": "https://github.com/example/repo/issues/42"}
        issues = FakeIssues([stale])
        result = drift.run_once(fake_api, issues, WINDOW_START, WINDOW_END)
        self.assertEqual(result["action"], "created")
        self.assertEqual(len(issues.created), 1)
        self.assertEqual(issues.closed, [(42, "Superseded by https://github.com/example/repo/issues/101"
                                              " (window `2026-12-21T00:00:00Z` to `2026-12-28T00:00:00Z`).")])

        again = drift.run_once(fake_api, issues, WINDOW_START, WINDOW_END)
        self.assertEqual(again["action"], "deduped")
        self.assertEqual(len(issues.created), 1)

    def test_empty_window_closes_stale_issue_without_opening_one(self):
        stale = {"number": 7, "title": "Upstream drift: old", "body": "old window",
                 "labels": [drift.LABEL], "html_url": "https://github.com/example/repo/issues/7"}
        issues = FakeIssues([stale])
        result = drift.run_once(empty_api, issues, WINDOW_START, WINDOW_END)
        self.assertEqual(result["action"], "none")
        self.assertEqual(issues.created, [])
        self.assertEqual(len(issues.closed), 1)
        self.assertEqual(issues.closed[0][0], 7)

    def test_dry_run_does_not_mutate_issues(self):
        stale = {"number": 9, "title": "Upstream drift: old", "body": "old window",
                 "labels": [drift.LABEL], "html_url": "https://github.com/example/repo/issues/9"}
        issues = FakeIssues([stale])
        result = drift.run_once(fake_api, issues, WINDOW_START, WINDOW_END, dry_run=True)
        self.assertEqual(result["action"], "dry-run")
        self.assertEqual(issues.created, [])
        self.assertEqual(issues.closed, [])


if __name__ == "__main__":
    unittest.main()
