"""Property-based invariants for the bootc evidence tooling.

Uses hypothesis when it is installed; otherwise falls back to seeded
stdlib random generation so the suite runs anywhere with no installs
(the fallback is deterministic: same seed, same cases, every run).
Invariants, not examples: package lists never silently accept a
duplicate, the variant matrix is complete exactly when all six
cells (desktop 2x2 + server pair) are present once, generated CI matrices are order-independent,
and budget comparison is monotone in growth.
"""

import copy
import random
import string
import unittest

from bootc_test_utils import canonical_variants, load_script

vv = load_script("validate-variants.py", "validate_variants_prop")
budgets = load_script("budgets.py", "budgets_prop")

try:
    from hypothesis import given, settings
    from hypothesis import strategies as st

    HAVE_HYPOTHESIS = True
except ImportError:
    HAVE_HYPOTHESIS = False

PACKAGE_ALPHABET = string.ascii_lowercase + string.digits + "-._+"


def random_package(rng):
    first = rng.choice(string.ascii_lowercase + string.digits)
    rest = "".join(rng.choice(PACKAGE_ALPHABET) for _ in range(rng.randrange(8)))
    return first + rest


def check_package_list_invariant(names):
    """A list parses clean iff it has no duplicates; order is preserved."""
    text = "\n".join(names) + "\n"
    packages, errors = vv.parse_package_list(text)
    if len(set(names)) == len(names):
        assert errors == [], (names, errors)
        assert packages == names, (names, packages)
    else:
        assert any("duplicate" in e for e in errors), (names, errors)
        assert len(packages) == len(set(names)), (names, packages)


def check_matrix_invariant(variants):
    """Valid exactly when all six cells are each present once, correctly."""
    errors = vv.validate_variants(vv.parse_variants({"variants": variants}))
    combos = [(v["nvidia"], v["gaming"], v["server"]) for v in variants]
    complete = sorted(combos) == [(False, False, False),
                                   (False, False, True),
                                   (False, True, False),
                                   (True, False, False),
                                   (True, False, True),
                                   (True, True, False)]
    if complete:
        assert errors == [], errors
    else:
        assert errors != [], variants


def check_matrix_generation_order_independent(variants, shuffled):
    assert vv.generate_ci_matrix(variants) == vv.generate_ci_matrix(shuffled)


class PropertyTest(unittest.TestCase):
    def test_package_list_invariant(self):
        if HAVE_HYPOTHESIS:
            @given(st.lists(st.from_regex(r"[a-z0-9][a-z0-9@._+-]{0,12}",
                                          fullmatch=True), max_size=30))
            @settings(max_examples=200, deadline=None)
            def check(names):
                check_package_list_invariant(names)

            check()
        else:
            rng = random.Random(20261229)
            for _ in range(500):
                names = [random_package(rng) for _ in range(rng.randrange(20))]
                if names and rng.random() < 0.5:
                    names.append(rng.choice(names))  # force a duplicate
                check_package_list_invariant(names)

    def test_variant_matrix_completeness_invariant(self):
        rng = random.Random(20261229)
        canonical = canonical_variants()
        for _ in range(300):
            variants = copy.deepcopy(canonical)
            action = rng.randrange(4)
            if action == 0:
                rng.shuffle(variants)  # still complete
            elif action == 1 and variants:
                variants.pop(rng.randrange(len(variants)))  # incomplete
            elif action == 2:
                variants.append(copy.deepcopy(rng.choice(variants)))  # dup cell
            else:
                victim = rng.choice(variants)
                victim["gaming"] = not victim["gaming"]  # breaks a cell/name
            check_matrix_invariant(variants)

    def test_generated_matrix_is_order_independent(self):
        rng = random.Random(20261229)
        variants = vv.parse_variants({"variants": canonical_variants()})
        for _ in range(100):
            shuffled = copy.deepcopy(variants)
            rng.shuffle(shuffled)
            for variant in shuffled:
                rng.shuffle(variant["channels"])
            check_matrix_generation_order_independent(variants, shuffled)
            matrix = vv.generate_ci_matrix(shuffled)
            cells = {(c["variant"], c["channel"]) for c in matrix["include"]}
            self.assertEqual(len(cells), 12)

    def test_budget_comparison_is_monotone(self):
        rng = random.Random(20261229)
        base = {
            "variant": "fristad",
            "digest": "sha256:" + "a" * 64,
            "image_size_bytes": 2_000 * 1024 * 1024,
            "boot_seconds": 20.0,
            "update_delta_bytes": 200 * 1024 * 1024,
        }
        for _ in range(200):
            growth = rng.randrange(0, 400) * 1024 * 1024
            current = dict(base, image_size_bytes=base["image_size_bytes"] + growth)
            within = budgets.compare_measurements(current, base)["within_budgets"]
            bigger = dict(
                current, image_size_bytes=current["image_size_bytes"] + 1024 * 1024
            )
            within_bigger = budgets.compare_measurements(bigger, base)[
                "within_budgets"
            ]
            # Once growth regresses, more growth never un-regresses.
            if not within:
                self.assertFalse(within_bigger)


if __name__ == "__main__":
    unittest.main()
