import unittest

from bootc_test_utils import load_script

budgets = load_script("budgets.py", "budgets")
MIB = 1024 * 1024


def measurement(**overrides):
    record = {
        "variant": "fristad",
        "digest": "sha256:" + "a" * 64,
        "image_size_bytes": 2_000 * MIB,
        "boot_seconds": 20.0,
        "update_delta_bytes": 200 * MIB,
    }
    record.update(overrides)
    return record


class CompareTest(unittest.TestCase):
    def test_identical_measurements_are_within_budgets(self):
        report = budgets.compare_measurements(measurement(), measurement())
        self.assertTrue(report["within_budgets"], report["problems"])

    def test_improvement_is_within_budgets(self):
        report = budgets.compare_measurements(
            measurement(image_size_bytes=1_900 * MIB, boot_seconds=18.0),
            measurement(),
        )
        self.assertTrue(report["within_budgets"])

    def test_small_growth_inside_allowance_passes(self):
        # +30 MiB on 2000 MiB is inside max(2%, 50 MiB).
        report = budgets.compare_measurements(
            measurement(image_size_bytes=2_030 * MIB), measurement()
        )
        self.assertTrue(report["within_budgets"], report["problems"])

    def test_large_size_growth_regresses(self):
        report = budgets.compare_measurements(
            measurement(image_size_bytes=2_200 * MIB), measurement()
        )
        self.assertFalse(report["within_budgets"])
        self.assertTrue(any("image_size_bytes" in p
                            for p in report["problems"]))

    def test_boot_time_regression(self):
        report = budgets.compare_measurements(
            measurement(boot_seconds=25.0), measurement()
        )
        self.assertFalse(report["within_budgets"])

    def test_delta_regression(self):
        report = budgets.compare_measurements(
            measurement(update_delta_bytes=300 * MIB), measurement()
        )
        self.assertFalse(report["within_budgets"])

    def test_variant_mismatch_is_not_a_comparison(self):
        report = budgets.compare_measurements(
            measurement(variant="fristad-gaming"), measurement()
        )
        self.assertFalse(report["within_budgets"])

    def test_unmeasured_metric_is_an_error_not_a_pass(self):
        record = measurement()
        del record["boot_seconds"]
        errors = budgets.validate_measurement(record)
        self.assertTrue(any("boot_seconds" in e for e in errors))


class ParseTest(unittest.TestCase):
    def test_systemd_analyze_total(self):
        text = ("Startup finished in 3.2s (firmware) + 1.1s (loader) + "
                "2.0s (kernel) + 9.4s (userspace) = 15.7s\n"
                "graphical.target reached after 9.1s in userspace\n")
        self.assertAlmostEqual(budgets.parse_systemd_analyze_time(text), 15.7)

    def test_systemd_analyze_components_and_units(self):
        self.assertAlmostEqual(
            budgets.parse_systemd_analyze_time(
                "Startup finished in 500ms (kernel) + 9.5s (userspace)"
            ),
            10.0,
        )
        with self.assertRaises(ValueError):
            budgets.parse_systemd_analyze_time("no times here")

    def test_inspect_size_shapes(self):
        self.assertEqual(budgets.image_size_from_inspect({"Size": 123}), 123)
        self.assertEqual(budgets.image_size_from_inspect([{"size": 45}]), 45)
        with self.assertRaises(ValueError):
            budgets.image_size_from_inspect({"nope": 1})

    def test_update_delta_counts_only_new_layers(self):
        old = {"layers": [{"digest": "sha256:a", "size": 100},
                          {"digest": "sha256:b", "size": 50}]}
        new = {"layers": [{"digest": "sha256:a", "size": 100},
                          {"digest": "sha256:c", "size": 70}]}
        self.assertEqual(budgets.update_delta_bytes(old, new), 70)
        self.assertEqual(budgets.update_delta_bytes(old, old), 0)
        with self.assertRaises(ValueError):
            budgets.update_delta_bytes(old, {"layers": [{"size": 1}]})


if __name__ == "__main__":
    unittest.main()
