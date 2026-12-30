"""Fuzz the parsers: hostile input must fail cleanly, never crash oddly.

Every parser here consumes CI-produced files. The contract is that bad
input raises ValueError (which the CLIs turn into exit 2 with a message),
never an unexpected exception type, a hang, or a silent pass. Generation
is seeded stdlib random: deterministic, no installs, bounded size.
"""

import json
import random
import string
import unittest

from bootc_test_utils import canonical_variants, load_repo_json, load_script

vv = load_script("validate-variants.py", "validate_variants_fuzz")
cg = load_script("check-green.py", "check_green_fuzz")
cr = load_script("check-ratchets.py", "check_ratchets_fuzz")
budgets = load_script("budgets.py", "budgets_fuzz")

SEED = 20261229


def random_json_value(rng, depth=0):
    choices = ["none", "bool", "int", "float", "str"]
    if depth < 3:
        choices += ["list", "dict"]
    kind = rng.choice(choices)
    if kind == "none":
        return None
    if kind == "bool":
        return rng.random() < 0.5
    if kind == "int":
        return rng.randrange(-10**6, 10**6)
    if kind == "float":
        return rng.uniform(-1e6, 1e6)
    if kind == "str":
        alphabet = string.printable
        return "".join(rng.choice(alphabet) for _ in range(rng.randrange(24)))
    if kind == "list":
        return [random_json_value(rng, depth + 1)
                for _ in range(rng.randrange(5))]
    return {
        "".join(rng.choice(string.ascii_letters) for _ in range(rng.randrange(8))):
            random_json_value(rng, depth + 1)
        for _ in range(rng.randrange(5))
    }


def mutate(rng, value):
    """Deep-mutate a JSON value: delete/replace/duplicate pieces of it."""
    text = json.dumps(value)
    if not text:
        return value
    chars = list(text)
    for _ in range(rng.randrange(1, 6)):
        if not chars:
            break
        index = rng.randrange(len(chars))
        action = rng.randrange(3)
        if action == 0:
            del chars[index]
        elif action == 1:
            chars[index] = rng.choice(string.printable)
        else:
            chars.insert(index, rng.choice(string.printable))
    try:
        return json.loads("".join(chars))
    except json.JSONDecodeError:
        return "".join(chars)


class FuzzTest(unittest.TestCase):
    def assert_clean_failure_or_value(self, func, value):
        try:
            return func(value)
        except ValueError:
            return None
        # Any other exception type propagates and fails the test: that is
        # the point of the fuzz contract.

    def test_variant_parser_never_crashes(self):
        rng = random.Random(SEED)
        seeds = [{"variants": canonical_variants()}, canonical_variants()]
        for _ in range(1000):
            value = mutate(rng, rng.choice(seeds)) if rng.random() < 0.7 \
                else random_json_value(rng)
            variants = self.assert_clean_failure_or_value(vv.parse_variants, value)
            if variants is not None:
                errors = vv.validate_variants(variants)
                self.assertIsInstance(errors, list)
                vv.generate_ci_matrix(variants)

    def test_package_list_parser_never_crashes(self):
        rng = random.Random(SEED + 1)
        for _ in range(1000):
            text = "".join(
                rng.choice(string.printable) for _ in range(rng.randrange(200))
            )
            packages, errors = vv.parse_package_list(text)
            self.assertEqual(len(packages), len(set(packages)))
            self.assertIsInstance(errors, list)

    def test_green_evaluator_never_crashes_and_never_false_greens(self):
        rng = random.Random(SEED + 2)
        criteria = load_repo_json("images/green-criteria.json")
        for _ in range(500):
            value = random_json_value(rng)
            if not isinstance(value, dict):
                with self.assertRaises(ValueError):
                    cg.evaluate(criteria, value)
                continue
            report = self.assert_clean_failure_or_value(
                lambda v: cg.evaluate(criteria, v), value
            )
            if report is not None and report["green"]:
                # Random garbage must never evaluate green.
                self.fail("fuzzed evidence evaluated green: %r" % (value,))

    def test_ratchet_and_budget_parsers_never_crash(self):
        rng = random.Random(SEED + 3)
        for _ in range(500):
            value = random_json_value(rng)
            self.assertIsInstance(cr.validate_ratchets(value), list)
            self.assertIsInstance(cg.validate_criteria(value), list)
            self.assertIsInstance(budgets.validate_measurement(value), list)
            self.assert_clean_failure_or_value(budgets.image_size_from_inspect,
                                               value)
            self.assert_clean_failure_or_value(budgets.layers_of, value)
            self.assert_clean_failure_or_value(cr.shellcheck_count, value)

    def test_boot_time_parser_never_crashes(self):
        rng = random.Random(SEED + 4)
        for _ in range(500):
            text = "".join(
                rng.choice(string.printable) for _ in range(rng.randrange(120))
            )
            result = self.assert_clean_failure_or_value(
                budgets.parse_systemd_analyze_time, text
            )
            if result is not None:
                self.assertGreaterEqual(result, 0)


if __name__ == "__main__":
    unittest.main()
