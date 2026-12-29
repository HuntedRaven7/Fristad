#!/usr/bin/env python3
"""Offline tests for the blocking asset credits and license gate."""

import importlib.util
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).with_name("credits-gate.py")
spec = importlib.util.spec_from_file_location("credits_gate", SCRIPT)
gate = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gate)


class ScopeTests(unittest.TestCase):
    def test_only_gated_asset_paths_are_checked(self):
        self.assertTrue(gate.is_asset("themes/nord/backgrounds/fristad-waves.png"))
        self.assertTrue(gate.is_asset("assets/fristad-mark.svg"))
        self.assertTrue(gate.is_asset("assets/icons/fristad-64.png"))
        self.assertTrue(gate.is_asset("default/plymouth/logo.png"))
        self.assertTrue(gate.is_asset("icons/arcade/firefox.svg.tpl"))
        self.assertFalse(gate.is_asset("themes/nord/backgrounds/CREDITS.md"))
        self.assertFalse(gate.is_asset("themes/nord/colors.toml"))
        self.assertFalse(gate.is_asset("default/plymouth/fristad.plymouth"))
        self.assertFalse(gate.is_asset("docs/theme-assets-audit.md"))
        self.assertFalse(gate.is_asset("bin/fristad-example"))
        self.assertEqual(gate.find_credit_file(Path("."), "themes/nord/backgrounds/a.png"),
                         "themes/nord/backgrounds/CREDITS.md")


class CreditChecksTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.addCleanup(self.tmp.cleanup)

    def write(self, rel, text=""):
        path = self.root / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")
        return path

    def test_credited_asset_with_allowed_license_passes(self):
        self.write("themes/nord/backgrounds/CREDITS.md",
                   "# nord wallpaper credits\n\n## Original generated art\n"
                   "Generated with scripts/generate-theme-wallpapers.py (MIT, Fristad):\n\n"
                   "- `fristad-waves.png` — procedural waves from this palette\n")
        self.write("themes/nord/backgrounds/fristad-waves.png")
        self.assertIsNone(gate.check_asset(self.root, "themes/nord/backgrounds/fristad-waves.png"))
        self.assertEqual(gate.check_paths(self.root, ["themes/nord/backgrounds/fristad-waves.png"]), [])

    def test_missing_entry_fails_even_when_parent_credits_exist(self):
        self.write("CREDITS.md", "# root credits\n\n## Art\nMIT, Fristad\n- `new.png` — original\n")
        self.write("assets/CREDITS.md", "# asset credits\n\n## Brand\nMIT\n- `fristad-mark.png` — mark\n")
        self.write("assets/new.png")
        violation = gate.check_asset(self.root, "assets/new.png")
        self.assertIsNotNone(violation)
        self.assertEqual(violation.path, "assets/new.png")
        self.assertEqual(violation.credit_path, "assets/CREDITS.md")
        self.assertIn("missing entry", violation.reason)

    def test_missing_credit_file_suggests_creating_one(self):
        self.write("default/plymouth/logo.png")
        violation = gate.check_asset(self.root, "default/plymouth/logo.png")
        self.assertIsNotNone(violation)
        self.assertIn("default/plymouth/CREDITS.md", violation.reason)

    def test_license_allowlist_covers_cc0_cc_by_apache_pd_and_original(self):
        cases = [
            ("CC0 1.0, author: Ewdard", "CC0"),
            ("CC-BY-4.0 with attribution to author", "CC-BY"),
            ("Apache-2.0, Fristad contributors", "Apache-2.0"),
            ("PD (public domain)", "PD"),
            ("Fristad-original artwork by Ewdard", "Fristad-original"),
        ]
        for license_text, expected in cases:
            with self.subTest(license_text=license_text):
                self.write("icons/CREDITS.md",
                           "# icon credits\n\n## Vendored\n"
                           f"- `art.svg.tpl` — {license_text}, source: example\n")
                self.write("icons/arcade/art.svg.tpl")
                self.assertIn(expected, gate.allowed_licenses(license_text))
                self.assertIsNone(gate.check_asset(self.root, "icons/arcade/art.svg.tpl"))

    def test_unlisted_license_and_reserved_rights_fail(self):
        self.write("assets/CREDITS.md", "# credits\n\n## Vendored\n- `unknown.png` — All rights reserved\n")
        self.write("assets/unknown.png")
        violation = gate.check_asset(self.root, "assets/unknown.png")
        self.assertIsNotNone(violation)
        self.assertIn("disallowed", violation.reason)

        self.write("assets/CREDITS.md", "# credits\n\n## Vendored\n- `unknown.png` — custom license from a forum\n")
        violation = gate.check_asset(self.root, "assets/unknown.png")
        self.assertIsNotNone(violation)
        self.assertIn("no allowed license", violation.reason)

    def test_glob_entry_credits_matching_files(self):
        self.write("default/plymouth/CREDITS.md",
                   "# plymouth credits\n\n## Fristad-original\n"
                   "Regenerated from the Fristad mark (Fristad-original, MIT):\n"
                   "- `*.png` — boot and lock images\n")
        self.write("default/plymouth/bullet.png")
        self.assertIsNone(gate.check_asset(self.root, "default/plymouth/bullet.png"))

    def test_non_asset_changes_are_ignored(self):
        self.assertEqual(gate.check_paths(self.root, ["assets/CREDITS.md", "README.md",
                                                      "default/plymouth/fristad.plymouth"]), [])

    def test_cli_checks_changed_paths_in_a_git_repo(self):
        self.write("themes/nord/backgrounds/CREDITS.md",
                   "# credits\n\n## Original\nMIT, Fristad\n- `fristad-grid.png` — procedural grid\n")
        self.write("themes/nord/backgrounds/fristad-grid.png")
        subprocess.run(["git", "init", "-q"], cwd=self.root, check=True)
        subprocess.run(["git", "-c", "user.name=Test", "-c", "user.email=test@example.invalid",
                        "add", "."], cwd=self.root, check=True)
        subprocess.run(["git", "-c", "user.name=Test", "-c", "user.email=test@example.invalid",
                        "commit", "-qm", "base"], cwd=self.root, check=True)
        self.write("assets/uncredited.png")
        subprocess.run(["git", "-c", "user.name=Test", "-c", "user.email=test@example.invalid",
                        "add", "assets/uncredited.png"], cwd=self.root, check=True)
        subprocess.run(["git", "-c", "user.name=Test", "-c", "user.email=test@example.invalid",
                        "commit", "-qm", "add asset"], cwd=self.root, check=True)
        result = subprocess.run(["python3", str(SCRIPT), "--root", str(self.root),
                                 "--base", "HEAD~1", "--head", "HEAD", "--format", "json"],
                                cwd=self.root, capture_output=True, text=True, check=False)
        self.assertEqual(result.returncode, 1)
        import json
        rows = json.loads(result.stdout)
        self.assertEqual([row["path"] for row in rows], ["assets/uncredited.png"])


if __name__ == "__main__":
    unittest.main()
