"""Tests for scripts/scoreboard.py (#86) and scripts/receipt.py (#87).

Both tools are stdlib-only and offline; these tests drive the library
functions and the CLIs against temporary manifests/config trees.
"""

import importlib.util
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]


def load_script(filename, module_name):
    spec = importlib.util.spec_from_file_location(
        module_name, REPO_ROOT / "scripts" / filename)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


scoreboard = load_script("scoreboard.py", "fristad_scoreboard")
receipt = load_script("receipt.py", "fristad_receipt")

DIGEST_A = "sha256:" + "a" * 64
DIGEST_B = "sha256:" + "b" * 64


def manifest(packages, generated_at=None, name=None):
    data = {"packages": packages}
    if generated_at:
        data["generated_at"] = generated_at
    if name:
        data["name"] = name
    return scoreboard.parse_manifest(data)


class ParityTest(unittest.TestCase):
    def test_identical_manifests_are_full_parity(self):
        ref = manifest({"hyprland": "0.52.0", "quickshell": "0.2.0"})
        report = scoreboard.parity(ref, manifest(
            {"quickshell": "0.2.0", "hyprland": "0.52.0"}))
        self.assertEqual(report["parity_percent"], 100.0)
        self.assertEqual(report["coverage_percent"], 100.0)
        self.assertEqual(report["missing"], [])
        self.assertEqual(report["extra"], [])

    def test_missing_mismatch_and_extra_are_named(self):
        ref = manifest({"a": "1", "b": "2", "c": "3", "d": "4"})
        cand = manifest({"a": "1", "b": "9", "c": "3", "z": "1"})
        report = scoreboard.parity(ref, cand)
        # 2 of 4 at reference version; 3 of 4 present at any version.
        self.assertEqual(report["parity_percent"], 50.0)
        self.assertEqual(report["coverage_percent"], 75.0)
        self.assertEqual([r["name"] for r in report["missing"]], ["d"])
        self.assertEqual(report["version_mismatched"], [{
            "name": "b", "reference_version": "2", "candidate_version": "9"}])
        self.assertEqual([r["name"] for r in report["extra"]], ["z"])

    def test_empty_reference(self):
        self.assertEqual(
            scoreboard.parity(manifest({}), manifest({}))["parity_percent"],
            100.0)
        self.assertEqual(
            scoreboard.parity(manifest({}), manifest({"a": "1"}))
            ["parity_percent"], 0.0)

    def test_manifest_shapes(self):
        bare = scoreboard.parse_manifest({"a": "1", "generated_at":
                                          "2026-12-30T00:00:00Z"})
        self.assertEqual(bare["entries"]["a"]["version"], "1")
        listed = scoreboard.parse_manifest(
            [{"name": "a", "version": "1",
              "released_at": "2026-12-20T00:00:00Z"}])
        self.assertIn("date", listed["entries"]["a"])
        text = scoreboard.parse_text_manifest("# comment\na 1\nb=2\n")
        self.assertEqual(sorted(text["entries"]), ["a", "b"])

    def test_duplicate_and_versionless_entries_are_bad_input(self):
        with self.assertRaises(scoreboard.ManifestError):
            scoreboard.parse_manifest([{"name": "a", "version": "1"},
                                       {"name": "a", "version": "2"}])
        with self.assertRaises(scoreboard.ManifestError):
            scoreboard.parse_text_manifest("lonely\n")
        with self.assertRaises(scoreboard.ManifestError):
            scoreboard.parse_manifest({"packages": {"a": ""}})


class FreshnessTest(unittest.TestCase):
    def test_manifest_days_behind_and_age(self):
        ref = manifest({"a": "2"}, generated_at="2026-12-30T00:00:00Z")
        cand = manifest({"a": "1"}, generated_at="2026-12-23T12:00:00Z")
        report = scoreboard.freshness(ref, cand, now="2026-12-31T00:00:00Z")
        self.assertEqual(report["manifest_days_behind"], 6.5)
        self.assertEqual(report["days_behind"], 6.5)
        self.assertEqual(report["candidate_age_days"], 7.5)

    def test_entry_dates_can_show_lag_a_fresh_manifest_hides(self):
        ref = manifest([{"name": "a", "version": "2",
                         "released_at": "2026-12-29T00:00:00Z"}],
                       generated_at="2026-12-30T00:00:00Z")
        cand = manifest([{"name": "a", "version": "1",
                          "released_at": "2026-12-19T00:00:00Z"}],
                        generated_at="2026-12-30T00:00:00Z")
        report = scoreboard.freshness(ref, cand)
        self.assertEqual(report["manifest_days_behind"], 0.0)
        self.assertEqual(report["days_behind"], 10.0)
        self.assertEqual(report["stale_entries"][0]["name"], "a")

    def test_newer_candidate_is_zero_not_negative_and_unknown_is_none(self):
        ref = manifest({}, generated_at="2026-12-20T00:00:00Z")
        cand = manifest({}, generated_at="2026-12-30T00:00:00Z")
        self.assertEqual(scoreboard.freshness(ref, cand)["days_behind"], 0.0)
        self.assertIsNone(
            scoreboard.freshness(manifest({}), manifest({}))["days_behind"])


class ReceiptTest(unittest.TestCase):
    def build(self, **overrides):
        kwargs = dict(variant="fristad", channel="stable",
                      digest_before=DIGEST_A, digest_after=DIGEST_B,
                      snapshot="42", started_at="2026-12-30T00:00:00Z",
                      finished_at="2026-12-30T00:10:00Z",
                      now="2026-12-30T00:10:05Z")
        kwargs.update(overrides)
        return receipt.build_receipt(**kwargs)

    def test_receipt_fields_and_duration(self):
        built = self.build()
        self.assertEqual(receipt.validate_receipt(built), [])
        self.assertEqual(built["duration_seconds"], 600.0)
        self.assertEqual(built["kind"], "fristad-update-receipt")
        # Same run, same id: content-derived, not random.
        self.assertEqual(built["id"], self.build()["id"])

    def test_bad_digest_result_and_timing_are_refused(self):
        with self.assertRaises(receipt.ReceiptError):
            self.build(digest_after="sha256:nope")
        with self.assertRaises(receipt.ReceiptError):
            self.build(result="exploded")
        with self.assertRaises(receipt.ReceiptError):
            self.build(finished_at="2026-12-29T00:00:00Z")

    def test_package_changes_from_manifests(self):
        with tempfile.TemporaryDirectory() as tmp:
            before = Path(tmp) / "before.json"
            after = Path(tmp) / "after.json"
            before.write_text(json.dumps(
                {"packages": {"a": "1", "b": "2", "c": "3"}}))
            after.write_text("a 1\nb 9\nd 4\n")
            built = self.build(packages_before=str(before),
                               packages_after=str(after))
        packages = built["packages"]
        self.assertEqual([r["name"] for r in packages["added"]], ["d"])
        self.assertEqual([r["name"] for r in packages["removed"]], ["c"])
        self.assertEqual(packages["changed"],
                         [{"name": "b", "from": "2", "to": "9"}])
        self.assertEqual(packages["unchanged_count"], 1)

    def test_write_refuses_overwrite_and_round_trips(self):
        with tempfile.TemporaryDirectory() as tmp:
            output = Path(tmp) / "receipts" / "latest.json"
            receipt.write_receipt(self.build(), output)
            self.assertEqual(receipt.load_receipt(output)["variant"],
                             "fristad")
            with self.assertRaises(receipt.ReceiptError):
                receipt.write_receipt(self.build(), output)
            receipt.write_receipt(self.build(result="failure"), output,
                                  force=True)
            self.assertEqual(receipt.load_receipt(output)["result"],
                             "failure")


class DriftTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        root = Path(self.tmp.name)
        self.defaults = root / "defaults"
        self.config = root / "config"
        (self.defaults / "hypr").mkdir(parents=True)
        (self.config / "hypr").mkdir(parents=True)
        (self.defaults / "hypr" / "hyprland.lua").write_text("default\n")
        (self.defaults / "foot.ini").write_text("font=default\n")
        (self.defaults / "missing.toml").write_text("shipped\n")
        (self.config / "hypr" / "hyprland.lua").write_text("mine\n")
        (self.config / "foot.ini").write_text("font=default\n")
        (self.config / "mine.txt").write_text("extra\n")

    def tearDown(self):
        self.tmp.cleanup()

    def test_scan_classifies_every_file(self):
        report = receipt.scan_drift(self.defaults, self.config)
        self.assertTrue(report["has_drift"])
        self.assertEqual(report["drift_count"], 2)
        self.assertEqual([r["path"] for r in report["modified"]],
                         ["hypr/hyprland.lua"])
        self.assertEqual(report["missing"], ["missing.toml"])
        self.assertEqual(report["unchanged"], ["foot.ini"])
        self.assertEqual(report["extra"], ["mine.txt"])

    def test_revert_is_dry_run_by_default(self):
        result = receipt.revert_drift(self.defaults, self.config)
        self.assertTrue(result["dry_run"])
        self.assertEqual(len(result["actions"]), 2)
        self.assertEqual(
            (self.config / "hypr" / "hyprland.lua").read_text(), "mine\n")
        self.assertFalse((self.config / "missing.toml").exists())

    def test_apply_restores_backs_up_and_keeps_extra(self):
        backup = Path(self.tmp.name) / "backup"
        result = receipt.revert_drift(self.defaults, self.config, apply=True,
                                      backup_dir=backup)
        self.assertFalse(result["dry_run"])
        self.assertEqual(sorted(result["restored"]),
                         ["hypr/hyprland.lua", "missing.toml"])
        self.assertEqual(
            (self.config / "hypr" / "hyprland.lua").read_text(), "default\n")
        self.assertEqual((self.config / "missing.toml").read_text(),
                         "shipped\n")
        self.assertEqual((backup / "hypr" / "hyprland.lua").read_text(),
                         "mine\n")
        self.assertEqual((self.config / "mine.txt").read_text(), "extra\n")
        self.assertFalse(
            receipt.scan_drift(self.defaults, self.config)["has_drift"])

    def test_subset_and_path_escape_rules(self):
        result = receipt.revert_drift(self.defaults, self.config,
                                      paths=["missing.toml"], apply=True,
                                      backup_dir=Path(self.tmp.name) / "b")
        self.assertEqual(result["restored"], ["missing.toml"])
        self.assertEqual(
            (self.config / "hypr" / "hyprland.lua").read_text(), "mine\n")
        for bad in ("../outside", "/etc/passwd", "foot.ini"):
            with self.assertRaises(receipt.ReceiptError, msg=bad):
                receipt.revert_drift(self.defaults, self.config, paths=[bad])

    def test_symlink_destination_is_refused_not_followed(self):
        target = Path(self.tmp.name) / "elsewhere.lua"
        target.write_text("elsewhere\n")
        dest = self.config / "hypr" / "hyprland.lua"
        dest.unlink()
        dest.symlink_to(target)
        with self.assertRaises(receipt.ReceiptError):
            receipt.revert_drift(self.defaults, self.config, apply=True)
        self.assertEqual(target.read_text(), "elsewhere\n")


class CliTest(unittest.TestCase):
    def run_cli(self, script, *args):
        return subprocess.run(
            [sys.executable, str(REPO_ROOT / "scripts" / script), *args],
            capture_output=True, text=True)

    def test_scoreboard_json_and_threshold_exit_codes(self):
        with tempfile.TemporaryDirectory() as tmp:
            ref = Path(tmp) / "ref.json"
            cand = Path(tmp) / "cand.json"
            ref.write_text(json.dumps({
                "generated_at": "2026-12-30T00:00:00Z",
                "packages": {"a": "1", "b": "2"}}))
            cand.write_text(json.dumps({
                "generated_at": "2026-12-20T00:00:00Z",
                "packages": {"a": "1"}}))
            ok = self.run_cli("scoreboard.py", str(ref), str(cand), "--json",
                              "--now", "2026-12-30T00:00:00Z")
            self.assertEqual(ok.returncode, 0, ok.stderr)
            report = json.loads(ok.stdout)
            self.assertEqual(report["parity"]["parity_percent"], 50.0)
            self.assertEqual(report["freshness"]["days_behind"], 10.0)
            breached = self.run_cli("scoreboard.py", "parity", str(ref),
                                    str(cand), "--min-parity", "95")
            self.assertEqual(breached.returncode, 1)
            bad = self.run_cli("scoreboard.py", str(ref),
                               str(Path(tmp) / "nope.json"))
            self.assertEqual(bad.returncode, 2)

    def test_receipt_create_show_and_drift_exit_codes(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            output = root / "receipt.json"
            created = self.run_cli(
                "receipt.py", "create", "--output", str(output),
                "--variant", "fristad", "--channel", "stable", "--json",
                "--now", "2026-12-30T00:00:00Z")
            self.assertEqual(created.returncode, 0, created.stderr)
            self.assertEqual(json.loads(created.stdout)["variant"], "fristad")
            shown = self.run_cli("receipt.py", "show", str(output))
            self.assertEqual(shown.returncode, 0, shown.stderr)
            self.assertIn("fristad", shown.stdout)

            defaults, config = root / "defaults", root / "config"
            defaults.mkdir()
            config.mkdir()
            (defaults / "a.conf").write_text("default\n")
            (config / "a.conf").write_text("mine\n")
            scan = self.run_cli("receipt.py", "drift-scan",
                                "--defaults", str(defaults),
                                "--config", str(config), "--json")
            self.assertEqual(scan.returncode, 1)  # drift is a finding
            self.assertTrue(json.loads(scan.stdout)["has_drift"])
            dry = self.run_cli("receipt.py", "drift-revert",
                               "--defaults", str(defaults),
                               "--config", str(config))
            self.assertEqual(dry.returncode, 0, dry.stderr)
            self.assertIn("dry run", dry.stdout)
            self.assertEqual((config / "a.conf").read_text(), "mine\n")


if __name__ == "__main__":
    unittest.main()
