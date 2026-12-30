#!/usr/bin/env python3
"""Offline tests for release automation: CalVer, changelog, checklist, mirror health."""

import importlib.util
import json
import sys
import unittest
from datetime import datetime, timedelta, timezone
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
spec = importlib.util.spec_from_file_location("release", HERE / "release.py")
release = importlib.util.module_from_spec(spec)
spec.loader.exec_module(release)
import ghissues  # noqa: E402


class FakeGh:
    """Records gh calls; serves `issue list` from an in-memory store."""

    def __init__(self, issues=()):
        self.issues = [dict(i) for i in issues]
        self.calls = []

    def __call__(self, cmd):
        self.calls.append(cmd)
        verb = cmd[1:3]
        if verb == ["issue", "list"]:
            return json.dumps([i for i in self.issues if i.get("state", "open") == "open"])
        if verb == ["issue", "create"]:
            number = 100 + len(self.issues)
            self.issues.append({"number": number, "title": cmd[cmd.index("--title") + 1],
                                "body": cmd[cmd.index("--body") + 1]})
            return f"https://github.com/o/r/issues/{number}"
        if verb == ["issue", "edit"]:
            issue = next(i for i in self.issues if i["number"] == int(cmd[3]))
            issue["body"] = cmd[cmd.index("--body") + 1]
            return ""
        if verb == ["issue", "close"]:
            next(i for i in self.issues if i["number"] == int(cmd[3]))["state"] = "closed"
            return ""
        return ""

    def verbs(self):
        return [" ".join(c[1:3]) for c in self.calls]


class CalVerTest(unittest.TestCase):
    def test_lanes(self):
        self.assertEqual(release.parse_version("2027.01")["lane"], "monthly")
        self.assertEqual(release.parse_version("2027.01.2")["lane"], "security")

    def test_rejects_non_calver(self):
        for bad in ("0.2.0", "2027.1", "2027.13", "2027.01.0", "v2027.01", "2027.01-rc1"):
            with self.assertRaises(ValueError, msg=bad):
                release.parse_version(bad)

    def test_lane_must_match_shape(self):
        with self.assertRaises(ValueError):
            release.check_lane("2027.01", "security")
        with self.assertRaises(ValueError):
            release.check_lane("2027.01.1", "monthly")


def commit(subject, body="", sha="a" * 40, author="Ann"):
    return {"sha": sha, "author": author, "subject": subject, "body": body}


class ChangelogTest(unittest.TestCase):
    def test_classify(self):
        self.assertEqual(release.classify(commit("fix: bar crash")), "Fixed")
        self.assertEqual(release.classify(commit("bar: fix crash on hotplug")), "Fixed")
        self.assertEqual(release.classify(commit("feat: add dock")), "Added")
        self.assertEqual(release.classify(commit("update openssl", "Fixes CVE-2027-1234")), "Security")
        self.assertEqual(release.classify(commit("themes: tweak nord")), "Changed")

    def test_trailers_win_highlights(self):
        commits = [commit("feat: add x", "Release-note: You can now pin apps to the dock."),
                   commit("feat: add y")]
        self.assertEqual(release.highlights(commits), ["You can now pin apps to the dock."])

    def test_highlights_fallback_skips_housekeeping(self):
        commits = [commit("feat: add dock"), commit("chore: add lint config")]
        self.assertEqual(release.highlights(commits), ["feat: add dock"])

    def test_render_has_both_audiences_and_provenance(self):
        commits = [commit("feat: add dock", sha="1" * 40, author="Bo"),
                   commit("fix: lock screen", "Cherry-picked from upstream 0123456789ab (drift #77)", sha="2" * 40)]
        text = release.render_changelog("2027.02", "monthly", "f" * 40, "2027.01", commits,
                                        ["migrations/1.sh"], "2027-02-02")
        for part in ("## Highlights", "## All changes", "### Added", "### Fixed",
                     "## Upstream cherry-picks", "drift #77", "upstream `0123456789ab`",
                     "## Migrations and manual actions", "## Contributors", "Ann, Bo"):
            self.assertIn(part, text)

    def test_security_lane_banner(self):
        text = release.render_changelog("2027.02.1", "security", "f" * 40, "2027.02", [], [], "d", "ASA-202702-1")
        self.assertIn("Security release", text)
        self.assertIn("ASA-202702-1", text)


class ChecklistTest(unittest.TestCase):
    def test_gate_status_newest_run_wins(self):
        runs = [{"status": "completed", "conclusion": "failure", "createdAt": "2027-01-01T00:00:00Z"},
                {"status": "completed", "conclusion": "success", "createdAt": "2027-01-02T00:00:00Z"}]
        self.assertEqual(release.gate_status(runs)[0], "pass")
        self.assertEqual(release.gate_status([])[0], "missing")
        self.assertEqual(release.gate_status([{"status": "in_progress"}])[0], "pending")

    def statuses(self, lane, overrides=None):
        out = {g[0]: ("pass", {"url": "u"}) for g in release.AUTOMATED if lane in g[3]}
        out.update(overrides or {})
        return out

    def test_ready_only_when_required_gates_green(self):
        _, ready = release.render_checklist("2027.02", "monthly", "s", self.statuses("monthly"))
        self.assertTrue(ready)
        _, ready = release.render_checklist("2027.02", "monthly", "s",
                                            self.statuses("monthly", {"acceptance": ("fail", None)}))
        self.assertFalse(ready)

    def test_security_lane_skips_acceptance_but_keeps_vm_boot(self):
        statuses = self.statuses("security")
        self.assertNotIn("acceptance", statuses)
        body, ready = release.render_checklist("2027.02.1", "security", "s", statuses)
        self.assertTrue(ready)
        self.assertIn("not required in the security lane", body)
        _, ready = release.render_checklist("2027.02.1", "security", "s",
                                            self.statuses("security", {"vm-boot": ("missing", None)}))
        self.assertFalse(ready)

    def test_manual_ticks_survive_updates(self):
        body, _ = release.render_checklist("2027.02", "monthly", "s", {})
        ticked = body.replace("- [ ] Changelog reviewed", "- [x] Changelog reviewed")
        ids = release.ticked_manual_ids(ticked)
        self.assertEqual(ids, {"changelog"})
        again, _ = release.render_checklist("2027.02", "monthly", "s", {}, existing_ticks=ids)
        self.assertIn("- [x] Changelog reviewed", again)

    def test_checklist_upserts_one_issue(self):
        gh = FakeGh()
        issues = ghissues.Issues(run=gh)

        class Args:
            version, sha, lane, changelog, previous, dry_run = "2027.02", "s", None, None, None, False

        fetch = lambda workflow, sha: [{"status": "completed", "conclusion": "success", "createdAt": "x"}]
        release.command_checklist(Args, issues=issues, runs_fetcher=fetch)
        release.command_checklist(Args, issues=issues, runs_fetcher=fetch)
        self.assertEqual(gh.verbs().count("issue create"), 1)
        self.assertEqual(len(gh.issues), 1)


class MirrorTest(unittest.TestCase):
    now = datetime(2027, 2, 1, tzinfo=timezone.utc)
    limits = {"stable": 45, "testing": 14}

    def head(self, ages, status=None):
        def fake(url):
            channel = url.split("/")[-2]
            code = (status or {}).get(url.split("/", 3)[-1], 200)
            return code, self.now - timedelta(days=ages[channel])
        return fake

    def test_fresh_mirror_is_clean(self):
        self.assertEqual(release.check_mirror("https://g/arch", self.limits, self.now,
                                              self.head({"stable": 30, "testing": 2})), [])

    def test_stale_channel_is_reported(self):
        findings = release.check_mirror("https://g/arch", self.limits, self.now,
                                        self.head({"stable": 30, "testing": 20}))
        self.assertEqual(len(findings), 1)
        self.assertIn("`testing`", findings[0])

    def test_unreachable_is_reported(self):
        def head(url):
            return 0, None
        findings = release.check_mirror("https://g/arch", self.limits, self.now, head)
        self.assertEqual(len(findings), 4)

    def test_alert_issue_opens_then_closes(self):
        gh = FakeGh()
        issues = ghissues.Issues(run=gh)

        class Args:
            base, max_age_stable, max_age_testing = "https://g/arch", 45, 14
            verify_signature, dry_run, run_url = False, False, ""

        stale = self.head({"stable": 30, "testing": 20})
        release.command_mirror(Args, issues=issues, head=stale, now=self.now)
        release.command_mirror(Args, issues=issues, head=stale, now=self.now)
        self.assertEqual(gh.verbs().count("issue create"), 1)
        release.command_mirror(Args, issues=issues, head=self.head({"stable": 1, "testing": 1}), now=self.now)
        self.assertIn("issue close", gh.verbs())


if __name__ == "__main__":
    unittest.main()
