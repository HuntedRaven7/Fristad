import copy
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from bootc_test_utils import HERE, canonical_variants, load_script

vv = load_script("validate-variants.py", "validate_variants")


class ValidateVariantsTest(unittest.TestCase):
    def test_canonical_matrix_is_valid(self):
        variants = vv.parse_variants({"variants": canonical_variants()})
        self.assertEqual(vv.validate_variants(variants), [])

    def test_bare_list_and_channel_object_are_accepted(self):
        raw = canonical_variants()
        raw[0]["channels"] = {"stable": {}, "testing": {}}
        self.assertEqual(vv.validate_variants(vv.parse_variants(raw)), [])

    def test_missing_cell_fails_and_names_it(self):
        raw = canonical_variants()[:3]
        errors = vv.validate_variants(vv.parse_variants({"variants": raw}))
        self.assertTrue(any("fristad-nvidia-gaming" in e for e in errors), errors)

    def test_missing_server_cell_fails_and_names_it(self):
        raw = canonical_variants()[:-1]
        errors = vv.validate_variants(vv.parse_variants({"variants": raw}))
        self.assertTrue(
            any("fristad-server-nvidia" in e for e in errors), errors
        )

    def test_server_variant_must_not_be_gaming_or_cachyos(self):
        raw = canonical_variants()
        raw[4]["gaming"] = True
        errors = vv.validate_variants(vv.parse_variants({"variants": raw}))
        self.assertTrue(any("never gaming" in e for e in errors), errors)
        raw = canonical_variants()
        raw[5]["kernel"] = "linux-cachyos"
        errors = vv.validate_variants(vv.parse_variants({"variants": raw}))
        self.assertTrue(any("stock Arch" in e for e in errors), errors)

    def test_server_flag_must_be_boolean(self):
        raw = canonical_variants()
        del raw[4]["server"]
        errors = vv.validate_variants(vv.parse_variants({"variants": raw}))
        self.assertTrue(any("booleans" in e for e in errors), errors)

    def test_gaming_variant_must_use_cachyos_kernel(self):
        raw = canonical_variants()
        raw[2]["kernel"] = "linux"
        errors = vv.validate_variants(vv.parse_variants({"variants": raw}))
        self.assertTrue(any("CachyOS" in e for e in errors), errors)

    def test_non_gaming_variant_must_not_use_cachyos_kernel(self):
        raw = canonical_variants()
        raw[0]["kernel"] = "linux-cachyos"
        errors = vv.validate_variants(vv.parse_variants({"variants": raw}))
        self.assertTrue(any("stock Arch" in e for e in errors), errors)

    def test_name_must_match_matrix_cell(self):
        raw = canonical_variants()
        raw[1]["name"] = "fristad-gaming"
        errors = vv.validate_variants(vv.parse_variants({"variants": raw}))
        self.assertTrue(any("fristad-nvidia" in e for e in errors), errors)

    def test_channels_must_be_exactly_stable_and_testing(self):
        raw = canonical_variants()
        raw[0]["channels"] = ["testing"]
        errors = vv.validate_variants(vv.parse_variants({"variants": raw}))
        self.assertTrue(any("channels" in e for e in errors), errors)

    def test_image_must_not_carry_tag_or_digest(self):
        raw = canonical_variants()
        raw[0]["image"] = "ghcr.io/example/fristad:stable"
        errors = vv.validate_variants(vv.parse_variants({"variants": raw}))
        self.assertTrue(any("bare repository" in e for e in errors), errors)

    def test_duplicate_cell_fails(self):
        raw = canonical_variants()
        raw[3] = copy.deepcopy(raw[0])
        errors = vv.validate_variants(vv.parse_variants({"variants": raw}))
        self.assertTrue(any("duplicate" in e for e in errors), errors)

    def test_parse_rejects_garbage_shapes(self):
        for bad in (None, 42, "fristad", {"nope": []}, {"variants": "x"},
                    {"variants": [42]}):
            with self.assertRaises(ValueError, msg=repr(bad)):
                vv.parse_variants(bad)

    def test_package_list_parsing(self):
        packages, errors = vv.parse_package_list(
            "# comment\nlinux\n\nbootc # inline\nlinux\nBad Name\n"
        )
        self.assertEqual(packages, ["linux", "bootc"])
        self.assertEqual(len(errors), 2)
        self.assertTrue(any("duplicate" in e for e in errors))
        self.assertTrue(any("invalid" in e for e in errors))

    def test_cli_skips_gracefully_when_matrix_missing(self):
        with tempfile.TemporaryDirectory() as tmp:
            missing = str(Path(tmp) / "variants.json")
            result = subprocess.run(
                [sys.executable, str(HERE / "validate-variants.py"), missing],
                capture_output=True, text=True,
            )
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertIn("SKIP", result.stdout)
            required = subprocess.run(
                [sys.executable, str(HERE / "validate-variants.py"),
                 "--require", missing],
                capture_output=True, text=True,
            )
            self.assertEqual(required.returncode, 1)

    def test_cli_validates_a_real_file_and_emits_matrix(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "variants.json"
            path.write_text(json.dumps({"variants": canonical_variants()}))
            result = subprocess.run(
                [sys.executable, str(HERE / "validate-variants.py"),
                 "--emit-matrix", str(path)],
                capture_output=True, text=True,
            )
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            matrix = json.loads(result.stdout)
            self.assertEqual(len(matrix["include"]), 12)


if __name__ == "__main__":
    unittest.main()
