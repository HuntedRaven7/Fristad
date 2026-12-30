import unittest

from bootc_test_utils import load_repo_json, load_script

cr = load_script("check-ratchets.py", "check_ratchets")


class RatchetsFileTest(unittest.TestCase):
    def test_repo_ratchets_file_is_valid(self):
        data = load_repo_json("images/ratchets.json")
        self.assertEqual(cr.validate_ratchets(data), [])
        self.assertTrue(data["policy"]["blocking_on_increase"])
        self.assertEqual(data["policy"]["direction"], "only_shrink")

    def test_scan_of_this_slice_is_within_budget(self):
        budgets = cr.budgets_of(load_repo_json("images/ratchets.json"))
        counts = cr.scan_counts()
        problems, _warnings, _rows = cr.compare_counts(budgets, counts)
        self.assertEqual(problems, [], counts)


class CompareTest(unittest.TestCase):
    def test_count_over_budget_blocks(self):
        problems, _w, rows = cr.compare_counts({"skipped_tests": 0},
                                               {"skipped_tests": 1})
        self.assertEqual(len(problems), 1)
        self.assertEqual(rows[0]["state"], "over-budget")

    def test_count_at_budget_passes(self):
        problems, warnings, _r = cr.compare_counts({"a": 2}, {"a": 2})
        self.assertEqual(problems, [])
        self.assertEqual(warnings, [])

    def test_count_below_budget_warns_to_tighten(self):
        problems, warnings, _r = cr.compare_counts({"a": 5}, {"a": 3})
        self.assertEqual(problems, [])
        self.assertEqual(len(warnings), 1)
        problems, _w, _r = cr.compare_counts(
            {"a": 5}, {"a": 3}, require_tighten=True
        )
        self.assertEqual(len(problems), 1)

    def test_uncounted_metric_is_not_reported_as_zero(self):
        _p, _w, rows = cr.compare_counts({"a": 0}, {})
        self.assertEqual(rows[0]["state"], "uncounted")
        self.assertIsNone(rows[0]["count"])

    def test_unknown_metric_count_is_a_problem(self):
        problems, _w, _r = cr.compare_counts({"a": 0}, {"nope": 0})
        self.assertEqual(len(problems), 1)

    def test_budget_increase_versus_baseline_blocks(self):
        problems = cr.compare_budgets({"a": 3}, {"a": 2})
        self.assertEqual(len(problems), 1)
        self.assertIn("only shrink", problems[0])

    def test_budget_decrease_and_new_metric_pass(self):
        self.assertEqual(cr.compare_budgets({"a": 1, "b": 0}, {"a": 2}), [])

    def test_removed_metric_blocks(self):
        problems = cr.compare_budgets({}, {"a": 0})
        self.assertEqual(len(problems), 1)

    def test_shellcheck_count_shapes(self):
        self.assertEqual(cr.shellcheck_count([{}, {}]), 2)
        self.assertEqual(cr.shellcheck_count({"comments": [{}]}), 1)
        with self.assertRaises(ValueError):
            cr.shellcheck_count({"nope": True})


if __name__ == "__main__":
    unittest.main()
