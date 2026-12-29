#!/usr/bin/env python3
"""Offline tests for warn-only lint collection and rolling issue dedupe."""

import importlib.util
import json
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).with_name("lint.py")
spec = importlib.util.spec_from_file_location("ci_lint", SCRIPT)
lint = importlib.util.module_from_spec(spec)
spec.loader.exec_module(lint)


class FakeGh:
    def __init__(self, open_issues=None):
        self.open = [dict(issue) for issue in (open_issues or [])]
        self.created = []
        self.edited = []
        self.closed = []
        self.calls = []

    def list_open(self):
        self.calls.append("list")
        return [dict(issue) for issue in self.open]

    def create(self, title, body, labels=()):
        self.calls.append("create")
        issue = {"number": 100 + len(self.created) + 1, "title": title, "body": body}
        self.created.append(issue)
        self.open.append(issue)
        return issue

    def edit(self, number, body):
        self.calls.append(("edit", number))
        self.edited.append((number, body))
        for issue in self.open:
            if issue["number"] == number:
                issue["body"] = body

    def close(self, number, comment):
        self.calls.append(("close", number))
        self.closed.append((number, comment))
        self.open = [issue for issue in self.open if issue["number"] != number]


class LintParsingTests(unittest.TestCase):
    def test_parses_shellcheck_gcc_and_shfmt_diff(self):
        shellcheck = (
            "bin/fristad-example:12:4: warning: Double quote to prevent globbing [SC2086]\n"
            "bin/fristad-example:30:1: style: Commands go after the shebang [SC2148]\n"
        )
        findings = lint.parse_gcc(shellcheck, "shellcheck")
        self.assertEqual(len(findings), 2)
        self.assertEqual(findings[0].path, "bin/fristad-example")
        self.assertEqual(findings[0].line, 12)
        self.assertEqual(findings[0].column, 4)
        self.assertEqual(findings[0].category, "shellcheck")
        self.assertIn("SC2086", findings[0].message)

        diff = (
            "--- bin/fristad-example\n"
            "+++ bin/fristad-example\n"
            "@@ -7,3 +7,3 @@\n"
            " if true; then\n"
            "-    echo one\n"
            "+  echo one\n"
            "@@ -20,2 +20,2 @@\n"
        )
        shfmt = lint.parse_shfmt_diff(diff)
        self.assertEqual([(f.path, f.line, f.category) for f in shfmt],
                         [("bin/fristad-example", 7, "shfmt"), ("bin/fristad-example", 20, "shfmt")])

    def test_load_file_autodetects_json_diff_and_text(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "qmllint.json").write_text(json.dumps([
                {"category": "qmllint", "path": "shell/shell.qml", "line": 9, "column": 2, "message": "bad import"}
            ]), encoding="utf-8")
            (root / "shfmt.diff").write_text(
                "--- bin/fristad-a\n+++ bin/fristad-a\n@@ -3,1 +3,1 @@\n-old\n+new\n", encoding="utf-8")
            (root / "hyprland.txt").write_text("config/hypr/xdph.conf:4: unclosed block\n", encoding="utf-8")

            findings = lint.load_findings([root / "qmllint.json", root / "shfmt.diff",
                                           root / "hyprland.txt"])
            self.assertEqual({f.category for f in findings}, {"qmllint", "shfmt", "hyprland"})
            self.assertEqual(next(f for f in findings if f.category == "hyprland").line, 4)

            # Identical findings reported by two tools are collapsed.
            dup = lint.load_findings([root / "hyprland.txt", root / "hyprland.txt"])
            self.assertEqual(len(dup), 1)
            self.assertEqual(lint.fingerprint(findings), lint.fingerprint(list(reversed(findings))))


class RollingIssueTests(unittest.TestCase):
    def setUp(self):
        self.finding = lint.Finding("shellcheck", "bin/fristad-example", 12, 4, "quote it [SC2086]")
        self.other = lint.Finding("shfmt", "bin/fristad-example", 7, 0, "formatting differs")

    def test_creates_one_issue_and_dedupes_same_findings(self):
        gh = FakeGh()
        first = lint.sync_issue([self.finding], gh)
        self.assertEqual(first["action"], "created")
        self.assertEqual(first["number"], 101)
        self.assertEqual(len(gh.created), 1)
        self.assertIn(lint.MARKER, gh.created[0]["body"])
        self.assertIn("SC2086", gh.created[0]["body"])

        second = lint.sync_issue([self.finding], gh)
        self.assertEqual(second["action"], "deduped")
        self.assertEqual(gh.calls, ["list", "create", "list"])

    def test_updates_existing_issue_when_findings_change(self):
        body = lint.render_body([self.finding], lint.fingerprint([self.finding]), {})
        gh = FakeGh([{"number": 42, "body": body},
                     {"number": 43, "body": "not a lint issue"}])
        result = lint.sync_issue([self.finding, self.other], gh)
        self.assertEqual(result["action"], "updated")
        self.assertEqual(result["number"], 42)
        self.assertEqual(len(gh.edited), 1)
        self.assertEqual(gh.closed, [])
        self.assertIn("shfmt", gh.edited[0][1])

    def test_closes_rolling_issue_when_clean_and_ignores_unrelated(self):
        body = lint.render_body([self.finding], lint.fingerprint([self.finding]), {})
        gh = FakeGh([{"number": 42, "body": body},
                     {"number": 99, "body": "an unrelated issue"}])
        result = lint.sync_issue([], gh, {"run_url": "https://example/run/1"})
        self.assertEqual(result["action"], "closed")
        self.assertEqual([number for number, _ in gh.closed], [42])
        self.assertIn("https://example/run/1", gh.closed[0][1])
        self.assertIn(99, [issue["number"] for issue in gh.open])

    def test_clean_with_no_issue_makes_no_writes(self):
        gh = FakeGh()
        result = lint.sync_issue([], gh)
        self.assertEqual(result["action"], "clean")
        self.assertEqual(gh.calls, ["list"])

    def test_dry_run_does_not_mutate(self):
        gh = FakeGh()
        result = lint.sync_issue([self.finding], gh, dry_run=True)
        self.assertEqual(result["action"], "dry-run-created")
        self.assertEqual(gh.calls, ["list"])

    def test_gh_client_builds_expected_commands(self):
        calls = []

        def fake_run(cmd):
            calls.append(cmd)
            return json.dumps({"number": 7}) if cmd[:3] == ["gh", "issue", "create"] else "[]"

        client = lint.GhClient(fake_run)
        self.assertEqual(client.list_open(), [])
        self.assertEqual(client.create("title", "body", ["lint"]), {"number": 7})
        self.assertEqual(calls[0][:4], ["gh", "issue", "list", "--state"])
        self.assertEqual(calls[1], ["gh", "issue", "create", "--title", "title", "--body", "body",
                                    "--label", "lint"])
        client.edit(7, "new body")
        client.close(7, "clean")
        self.assertEqual(calls[2], ["gh", "issue", "edit", "7", "--body", "new body"])
        self.assertEqual(calls[3], ["gh", "issue", "close", "7", "--comment", "clean"])


if __name__ == "__main__":
    unittest.main()
