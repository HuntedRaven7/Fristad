"""Golden test for generated config.

The CI matrix is generated from the variant matrix; this pins its exact
shape so a generator change is a reviewed diff to the golden file, not a
surprise in CI. To update deliberately: regenerate with
validate-variants.py --emit-matrix on the canonical matrix and replace
golden/ci-matrix.json in the same change, explaining why in the PR body.
"""

import json
import unittest
from pathlib import Path

from bootc_test_utils import HERE, canonical_variants, load_script

vv = load_script("validate-variants.py", "validate_variants_golden")


class GoldenTest(unittest.TestCase):
    def test_generated_ci_matrix_matches_golden(self):
        variants = vv.parse_variants({"variants": canonical_variants()})
        generated = vv.generate_ci_matrix(variants)
        golden = json.loads(
            (HERE / "golden" / "ci-matrix.json").read_text(encoding="utf-8")
        )
        self.assertEqual(generated, golden)

    def test_golden_covers_every_variant_and_channel_once(self):
        golden = json.loads(
            Path(HERE, "golden", "ci-matrix.json").read_text(encoding="utf-8")
        )
        cells = [(c["variant"], c["channel"]) for c in golden["include"]]
        self.assertEqual(len(cells), len(set(cells)))
        self.assertEqual(len(cells), 12)


if __name__ == "__main__":
    unittest.main()
