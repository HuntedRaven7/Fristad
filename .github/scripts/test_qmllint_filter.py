#!/usr/bin/env python3
"""Offline tests for the qmllint allowlist filter."""

import importlib.util
import unittest
from pathlib import Path

SCRIPT = Path(__file__).with_name("qmllint-filter.py")
spec = importlib.util.spec_from_file_location("qmllint_filter", SCRIPT)
qf = importlib.util.module_from_spec(spec)
spec.loader.exec_module(qf)


def report(*warnings):
    return {"files": [{"filename": "/repo/shell/shell.qml", "warnings": list(warnings)}]}


class QmllintFilterTest(unittest.TestCase):
    def setUp(self):
        self.allow = qf.load_allowlist(qf.DEFAULT_ALLOWLIST)

    def run_filter(self, *warnings):
        return qf.filter_report(report(*warnings), "/repo", self.allow)

    def test_hyprland_noise_is_dropped(self):
        self.assertEqual(self.run_filter(
            {"id": "import", "line": 5, "column": 1,
             "message": "Failed to import Quickshell.Hyprland. Are your import paths set up properly?"},
            {"id": "import", "line": 5, "column": 1,
             "message": 'Warnings occurred while importing module "Quickshell.Hyprland":'},
        ), [])

    def test_real_findings_survive(self):
        lines = self.run_filter(
            {"id": "unqualified", "line": 9, "column": 3, "message": "Property x was not found"},
            {"id": "import", "line": 2, "column": 1, "message": "Failed to import Quickshell.Io. Are your import paths set up properly?"},
        )
        self.assertEqual(len(lines), 2)
        self.assertTrue(lines[0].startswith("shell/shell.qml:9:3: [unqualified]"))

    def test_id_must_match(self):
        lines = self.run_filter(
            {"id": "unqualified", "line": 1, "column": 1, "message": "PostReloadHook was not found. Did you add all imports and dependencies?"},
        )
        self.assertEqual(len(lines), 1)


if __name__ == "__main__":
    unittest.main()
