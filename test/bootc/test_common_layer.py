"""Common-layer consumption contract (#58).

Every desktop variant must consume ghcr.io/huntedraven7/common,
channel-matched, as a build-time scratch layer. These tests pin the
wiring so a Containerfile refactor cannot silently drop the config
tree (or pin every channel to one common tag) while CI stays green:
the image build itself is warn-only until publishing is switched on,
so this static contract is the blocking gate.
"""

import json
import unittest

from bootc_test_utils import REPO_ROOT


def read(relative):
    return (REPO_ROOT / relative).read_text(encoding="utf-8")


class CommonLayerTest(unittest.TestCase):
    def test_variants_declare_common_channels(self):
        data = json.loads(read("images/variants.json"))
        common = data["common"]
        self.assertEqual(common["image"], "ghcr.io/huntedraven7/common")
        self.assertEqual(sorted(common["channels"]), ["stable", "testing"])

    def test_containerfile_consumes_common_channel_matched(self):
        containerfile = read("images/Containerfile")
        # Channel-matched default: the tag follows CHANNEL, never a
        # hardcoded stable/testing for every build.
        self.assertIn(
            "ARG COMMON_IMAGE=ghcr.io/huntedraven7/common:${CHANNEL}",
            containerfile,
        )
        self.assertIn("FROM ${COMMON_IMAGE} AS common", containerfile)
        self.assertIn("COPY --from=common / /", containerfile)

    def test_common_copied_after_packages(self):
        containerfile = read("images/Containerfile")
        install = containerfile.index("10-install-packages.sh")
        copy_common = containerfile.index("COPY --from=common / /")
        layout = containerfile.index("20-bootc-layout.sh")
        # After pacman so Fristad config wins over package defaults and
        # unowned files cannot cause pacman file conflicts; before the
        # bootc layout/lint step so the final tree is what gets linted.
        self.assertLess(install, copy_common)
        self.assertLess(copy_common, layout)

    def test_setup_stage_trusts_gems_key_before_first_sync(self):
        # Regression: syncing the signed Gems database before importing
        # its key fails the build with "key ... is unknown" plus an
        # unanswerable import prompt. Stage 00 must run first and pin
        # the fingerprint it trusts.
        containerfile = read("images/Containerfile")
        self.assertLess(
            containerfile.index("00-setup.sh"),
            containerfile.index("pacman -Syu"),
        )
        setup = read("build_files/scripts/00-setup.sh")
        self.assertIn(
            "652ACCB51DC2BF37158B7E350ECBDB17AEE9F8E7", setup
        )
        self.assertIn("pacman-key --lsign-key", setup)
        self.assertIn("/usr/lib/sysimage/pacman", setup)

    def test_build_script_fallback_is_same_commit_not_other_channel(self):
        script = "\n".join(
            line
            for line in read(".github/scripts/bootc-build.sh").splitlines()
            if not line.lstrip().startswith("#")
        )
        self.assertIn('common:${CHANNEL}', script)
        self.assertIn("common/Containerfile", script)
        self.assertIn('COMMON_IMAGE=${common_image}', script)
        # The fallback must never pull the opposite channel's layer.
        self.assertNotIn("common:testing", script)
        self.assertNotIn("common:stable", script)


if __name__ == "__main__":
    unittest.main()
