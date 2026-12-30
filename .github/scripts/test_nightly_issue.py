#!/usr/bin/env python3
"""Offline tests for the nightly failure issue."""

import importlib.util
import sys
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
spec = importlib.util.spec_from_file_location("nightly_issue", HERE / "nightly-issue.py")
nightly = importlib.util.module_from_spec(spec)
spec.loader.exec_module(nightly)
import ghissues  # noqa: E402
from test_release import FakeGh  # noqa: E402


class NightlyIssueTest(unittest.TestCase):
    def test_failures_share_one_issue_and_green_closes_it(self):
        gh = FakeGh()
        issues = ghissues.Issues(run=gh)
        self.assertTrue(nightly.report("Acceptance VM", "failure", "run/1", "a" * 40, issues).startswith("created"))
        self.assertTrue(nightly.report("Acceptance VM", "failure", "run/2", "b" * 40, issues).startswith("updated"))
        self.assertEqual(gh.verbs().count("issue create"), 1)
        self.assertIn("issue comment", gh.verbs())
        self.assertEqual(nightly.report("Acceptance VM", "success", "run/3", "c" * 40, issues), "closed")

    def test_skipped_run_changes_nothing(self):
        gh = FakeGh()
        self.assertEqual(nightly.report("Acceptance VM", "skipped", "r", "a" * 40, ghissues.Issues(run=gh)), "ignored")
        self.assertEqual(gh.calls, [])

    def test_workflows_do_not_share_issues(self):
        gh = FakeGh()
        issues = ghissues.Issues(run=gh)
        nightly.report("Acceptance VM", "failure", "r", "a" * 40, issues)
        nightly.report("VM smoke", "failure", "r", "a" * 40, issues)
        self.assertEqual(gh.verbs().count("issue create"), 2)


if __name__ == "__main__":
    unittest.main()
