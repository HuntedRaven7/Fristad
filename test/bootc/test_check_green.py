import copy
import unittest
from datetime import datetime, timedelta, timezone

from bootc_test_utils import load_repo_json, load_script

cg = load_script("check-green.py", "check_green")

DIGEST = "sha256:" + "a" * 64
OTHER_DIGEST = "sha256:" + "b" * 64
NOW = datetime(2026, 12, 29, 12, 0, tzinfo=timezone.utc)


def criteria():
    return load_repo_json("images/green-criteria.json")


def green_evidence(channel="testing", finished=None, first_seen=None):
    finished = finished or (NOW - timedelta(hours=1))
    evidence = {
        "variant": "fristad",
        "channel": channel,
        "digest": DIGEST,
        "digest_first_seen_at": (first_seen or (NOW - timedelta(days=8)))
        .strftime("%Y-%m-%dT%H:%M:%SZ"),
        "results": [
            {
                "criterion": c["id"],
                "status": "pass",
                "digest": DIGEST,
                "finished_at": finished.strftime("%Y-%m-%dT%H:%M:%SZ"),
                "run_url": "https://example.invalid/runs/1",
            }
            for c in criteria()["criteria"]
        ],
    }
    return evidence


class CriteriaFileTest(unittest.TestCase):
    def test_repo_criteria_file_is_valid_and_complete(self):
        data = criteria()
        self.assertEqual(cg.validate_criteria(data), [])
        ids = {c["id"] for c in data["criteria"]}
        self.assertTrue(
            {"boot", "desktop-contract", "install", "upgrade", "rollback",
             "rebase", "vuln-scan", "budgets"} <= ids
        )
        self.assertEqual(
            set(data["variants"]),
            {"fristad", "fristad-nvidia", "fristad-gaming",
             "fristad-nvidia-gaming"},
        )
        self.assertFalse(data["policy"]["skipped_counts_as_green"])
        self.assertTrue(data["policy"]["digest_bound"])


class EvaluateTest(unittest.TestCase):
    def evaluate(self, evidence, channel=None):
        return cg.evaluate(criteria(), evidence, channel=channel, now=NOW)

    def test_all_pass_fresh_same_digest_is_green(self):
        report = self.evaluate(green_evidence())
        self.assertTrue(report["green"], report["problems"])

    def test_skipped_is_not_green(self):
        evidence = green_evidence()
        evidence["results"][0]["status"] = "skipped"
        report = self.evaluate(evidence)
        self.assertFalse(report["green"])
        self.assertTrue(any("skipped is not green" in p
                            for p in report["problems"]))

    def test_missing_is_not_green(self):
        evidence = green_evidence()
        evidence["results"] = evidence["results"][1:]
        self.assertFalse(self.evaluate(evidence)["green"])

    def test_failed_is_not_green(self):
        evidence = green_evidence()
        evidence["results"][1]["status"] = "fail"
        self.assertFalse(self.evaluate(evidence)["green"])

    def test_digest_mismatch_is_not_green(self):
        evidence = green_evidence()
        evidence["results"][0]["digest"] = OTHER_DIGEST
        report = self.evaluate(evidence)
        self.assertFalse(report["green"])
        self.assertTrue(any("does not match" in p for p in report["problems"]))

    def test_stale_evidence_is_not_green(self):
        # Vuln scan SLA is 48h; evidence from 3 days ago is stale for it
        # even though the lifecycle criteria would still be fresh.
        evidence = green_evidence(finished=NOW - timedelta(days=3))
        report = self.evaluate(evidence)
        self.assertFalse(report["green"])
        self.assertTrue(any("vuln-scan" in p and "stale" in p
                            for p in report["problems"]), report["problems"])

    def test_future_evidence_is_not_green(self):
        evidence = green_evidence(finished=NOW + timedelta(hours=2))
        self.assertFalse(self.evaluate(evidence)["green"])

    def test_duplicate_result_cannot_override_first_failure(self):
        evidence = green_evidence()
        evidence["results"][0]["status"] = "fail"
        evidence["results"].append(copy.deepcopy(evidence["results"][1]))
        evidence["results"][-1]["criterion"] = evidence["results"][0]["criterion"]
        evidence["results"][-1]["status"] = "pass"
        self.assertFalse(self.evaluate(evidence)["green"])

    def test_results_as_object_is_accepted(self):
        evidence = green_evidence()
        evidence["results"] = {r["criterion"]: r for r in evidence["results"]}
        self.assertTrue(self.evaluate(evidence)["green"])

    def test_stable_needs_soak(self):
        evidence = green_evidence(
            channel="stable", first_seen=NOW - timedelta(days=2)
        )
        report = self.evaluate(evidence)
        self.assertFalse(report["green"])
        self.assertEqual(report["soak"]["state"], "soaking")

    def test_stable_after_soak_is_green(self):
        evidence = green_evidence(
            channel="stable", first_seen=NOW - timedelta(days=7, hours=1)
        )
        report = self.evaluate(evidence)
        self.assertTrue(report["green"], report["problems"])
        self.assertEqual(report["soak"]["state"], "soaked")

    def test_manual_override_waives_soak_only(self):
        evidence = green_evidence(
            channel="stable", first_seen=NOW - timedelta(days=1)
        )
        evidence["manual_override"] = {
            "approved_by": "edward",
            "reason": "security fix",
            "workflow_run_url": "https://example.invalid/runs/2",
        }
        self.assertTrue(self.evaluate(evidence)["green"])
        # The same override must not rescue a skipped criterion.
        evidence["results"][0]["status"] = "skipped"
        self.assertFalse(self.evaluate(evidence)["green"])

    def test_incomplete_override_does_not_waive_soak(self):
        evidence = green_evidence(
            channel="stable", first_seen=NOW - timedelta(days=1)
        )
        evidence["manual_override"] = {"approved_by": "edward"}
        self.assertFalse(self.evaluate(evidence)["green"])

    def test_unknown_variant_and_bad_digest_are_not_green(self):
        evidence = green_evidence()
        evidence["variant"] = "fristad-unknown"
        evidence["digest"] = "latest"
        self.assertFalse(self.evaluate(evidence)["green"])


if __name__ == "__main__":
    unittest.main()
