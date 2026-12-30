import subprocess
import tempfile
import unittest
from pathlib import Path

from bootc_test_utils import HERE

SCRIPT = HERE / "desktop-contract.sh"

BUILD_ROOT_FILES = [
    "usr/bin/Hyprland",
    "usr/bin/quickshell",
    "usr/lib/xdg-desktop-portal",
    "usr/share/xdg-desktop-portal/portals/hyprland.portal",
    "usr/bin/gnome-keyring-daemon",
    "usr/bin/nautilus",
    "usr/lib/gvfs/gvfsd",
]


def run_contract(*args):
    return subprocess.run(
        ["bash", str(SCRIPT), *args], capture_output=True, text=True
    )


class DesktopContractTest(unittest.TestCase):
    def test_complete_build_root_passes_with_ok_marker(self):
        with tempfile.TemporaryDirectory() as tmp:
            for relative in BUILD_ROOT_FILES:
                path = Path(tmp) / relative
                path.parent.mkdir(parents=True, exist_ok=True)
                path.touch()
            result = run_contract("--build-root", tmp)
            self.assertEqual(result.returncode, 0, result.stdout)
            self.assertIn("FRISTAD_DESKTOP_CONTRACT_OK", result.stdout)
            for name in ("portal", "keyring", "file-manager"):
                self.assertIn(
                    "FRISTAD_DESKTOP_CONTRACT_CHECK %s ok" % name, result.stdout
                )

    def test_missing_keyring_and_portal_fail_by_name(self):
        with tempfile.TemporaryDirectory() as tmp:
            for relative in BUILD_ROOT_FILES:
                if "keyring" in relative or "portal" in relative:
                    continue
                path = Path(tmp) / relative
                path.parent.mkdir(parents=True, exist_ok=True)
                path.touch()
            result = run_contract("--build-root", tmp)
            self.assertEqual(result.returncode, 1)
            self.assertIn("FRISTAD_DESKTOP_CONTRACT_FAIL", result.stdout)
            self.assertIn("keyring", result.stdout)
            self.assertIn("portal", result.stdout)
            self.assertNotIn("FRISTAD_DESKTOP_CONTRACT_OK", result.stdout)

    def test_serial_log_ok_marker_passes(self):
        with tempfile.TemporaryDirectory() as tmp:
            log = Path(tmp) / "serial.log"
            log.write_text("boot noise\nFRISTAD_DESKTOP_CONTRACT_OK\n")
            result = run_contract("--serial-log", str(log))
            self.assertEqual(result.returncode, 0, result.stdout)

    def test_serial_log_without_marker_fails(self):
        with tempfile.TemporaryDirectory() as tmp:
            log = Path(tmp) / "serial.log"
            log.write_text("booted to a login prompt and nothing else\n")
            result = run_contract("--serial-log", str(log))
            self.assertEqual(result.returncode, 1)

    def test_serial_log_last_verdict_wins(self):
        with tempfile.TemporaryDirectory() as tmp:
            log = Path(tmp) / "serial.log"
            log.write_text(
                "FRISTAD_DESKTOP_CONTRACT_FAIL portal\n"
                "FRISTAD_DESKTOP_CONTRACT_OK\n"
            )
            self.assertEqual(run_contract("--serial-log", str(log)).returncode, 0)
            log.write_text(
                "FRISTAD_DESKTOP_CONTRACT_OK\n"
                "FRISTAD_DESKTOP_CONTRACT_FAIL keyring\n"
            )
            self.assertEqual(run_contract("--serial-log", str(log)).returncode, 1)

    def test_missing_serial_log_is_usage_error(self):
        result = run_contract("--serial-log", "/nonexistent/serial.log")
        self.assertEqual(result.returncode, 2)


if __name__ == "__main__":
    unittest.main()
