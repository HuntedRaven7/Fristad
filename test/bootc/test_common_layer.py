"""Common-layer consumption contract (#58).

Every desktop variant must consume ghcr.io/huntedraven7/common,
channel-matched, as a build-time scratch layer. These tests pin the
wiring so a Containerfile refactor cannot silently drop the config
tree (or pin every channel to one common tag) while CI stays green.
The image build itself is blocking (a failed build is a red job,
publish gate or not); this static contract pins the wiring the
build consumes.
"""

import json
import os
import subprocess
import tempfile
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

    def test_build_step_is_not_masked(self):
        # Regression: continue-on-error on the build step reported
        # green for images that never built. The staged replacement
        # workflow wins while it exists; after it is moved into
        # .github/workflows/, the active file is checked instead.
        pending = REPO_ROOT / ".github/workflows-pending/bootc-build.yml"
        active = REPO_ROOT / ".github/workflows/bootc-build.yml"
        workflow = (pending if pending.exists() else active).read_text(
            encoding="utf-8"
        )
        build_step = workflow.split(
            "- name: Build image and bootc container lint", 1
        )[1].split("\n      - name:", 1)[0]
        build_step = "\n".join(
            line
            for line in build_step.splitlines()
            if not line.lstrip().startswith("#")
        )
        self.assertNotIn("continue-on-error", build_step)

    def test_missing_containerfile_fails_the_build(self):
        # Nothing built must be a failure, not a green skip.
        with tempfile.TemporaryDirectory() as tmp:
            result = subprocess.run(
                ["bash", str(REPO_ROOT / ".github/scripts/bootc-build.sh")],
                cwd=tmp,
                env={
                    **os.environ,
                    "VARIANT": "fristad",
                    "CHANNEL": "testing",
                    "IMAGE": "fristad",
                    "CONTAINERFILE": "no-such-Containerfile",
                    "GITHUB_OUTPUT": "",
                },
                capture_output=True,
                text=True,
                check=False,
            )
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("built=false", result.stdout)


if __name__ == "__main__":
    unittest.main()
