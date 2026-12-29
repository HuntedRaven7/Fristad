#!/usr/bin/env python3
"""Unit tests for the source-tree gate scanner (no network, fixture-only)."""

import contextlib
import importlib.util
import io
import shutil
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).with_name("grep-gates.py")
spec = importlib.util.spec_from_file_location("grep_gates", SCRIPT)
gates = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gates)

REAL_GATE_DIR = SCRIPT.parent.parent / "grep-gates"


class GateTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        shutil.copytree(REAL_GATE_DIR, self.root / ".github/grep-gates")
        (self.root / "src").mkdir()

    def tearDown(self):
        self.tmp.cleanup()

    def test_strict_catches_forbidden_lines_and_honors_explicit_allowances(self):
        (self.root / "src/clean.sh").write_text(
            "#!/bin/bash\necho hello\n"
            "# fristad:allow=fristad-commands-paths attribution to upstream v4.6.3: fristad-theme-set\n",
            encoding="utf-8",
        )
        (self.root / ".github/scripts").mkdir(parents=True)
        (self.root / ".github/scripts/upstream-drift.py").write_text(
            "# nominative repository: fristad-pkgs\n",
            encoding="utf-8",
        )
        config, allowlist = gates.load_config(self.root)
        violations, allowed = gates.scan(self.root, config, allowlist)
        self.assertEqual(violations, [])
        self.assertEqual(allowed, 2)

        (self.root / "src/bad.sh").write_text("exec /usr/bin/fristad-theme-set\n", encoding="utf-8")
        violations, _ = gates.scan(self.root, config, allowlist)
        self.assertEqual(len(violations), 1)
        self.assertEqual(violations[0].gate, "fristad-commands-paths")
        self.assertEqual(violations[0].path, "src/bad.sh")
        self.assertEqual(violations[0].line, 1)
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(gates.main(["--root", str(self.root), "--mode", "strict"]), 1)
            self.assertEqual(gates.main(["--root", str(self.root), "--mode", "report"]), 0)

    def test_allowlist_requires_a_reason(self):
        (self.root / ".github/grep-gates/allowlist.txt").write_text(
            "fristad-commands-paths | src/bad.sh | .* | \n", encoding="utf-8"
        )
        with self.assertRaises(ValueError):
            gates.load_config(self.root)

    def test_subtree_scope_and_self_exclusion(self):
        (self.root / "src/bad.conf").write_text(
            "Server = https://pkgs.fristad.org/stable/$arch\n", encoding="utf-8"
        )
        (self.root / ".github/grep-gates/example.txt").write_text(
            "https://nightly.fristad.org\n", encoding="utf-8"
        )
        config, allowlist = gates.load_config(self.root)
        violations, _ = gates.scan(self.root, config, allowlist, subtree="src")
        self.assertEqual({v.gate for v in violations}, {"fristad-org-endpoints"})
        self.assertEqual(len(violations), 1)


if __name__ == "__main__":
    unittest.main()
