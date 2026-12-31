"""Bootc-only pivot contract (ADR-0008)."""
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
RECIPES = [
    "bootc", "bootupd", "brew-proxy", "chunkah", "disktree-bin",
    "fristad", "fristad-keyring", "fristad-settings", "geode",
    "homebrew", "lib32-vkbasalt", "lima", "paru", "qtengine",
    "tzupdate", "uupd", "vkbasalt", "voxtype", "xpadneo-dkms",
]


def read(path):
    return (ROOT / path).read_text()


class PackagesLayerTest(unittest.TestCase):
    def test_recipes_moved_from_gems(self):

        for name in RECIPES:
            assert (ROOT / "packages" / name / "PKGBUILD").is_file(), name
        # playwright-cli is a brew preinstall, deliberately not copied.
        assert not (ROOT / "packages" / "playwright-cli").exists()


    def test_packages_layer_is_one_scratch_image(self):
        containerfile = read("packages/Containerfile")
        assert "FROM scratch" in containerfile
        assert "COPY --from=build /repo /repo" in containerfile
        build = read("packages/build-packages.sh")
        for name in RECIPES:
            assert name in build, name
        assert "repo-add" in build and "fristad.db.tar.gz" in build


    def test_image_consumes_packages_layer_not_gems(self):
        containerfile = read("images/Containerfile")
        assert "fristad-packages" in containerfile
        assert "COPY --from=packages /repo /tmp/fristad-repo" in containerfile
        setup = read("build_files/scripts/00-setup.sh")
        assert "file:///tmp/fristad-repo" in setup
        assert "edward.tarxz.zip/gems" not in setup
        assert "652ACCB51DC2BF37158B7E350ECBDB17AEE9F8E7" not in setup
        for channel in ("stable", "testing"):
            conf = read(f"default/pacman/pacman-{channel}.conf")
            assert "\n[gems]" not in conf and "\n[fristad]" not in conf
            assert "[core]" in conf and "[extra]" in conf


    def test_bootc_build_falls_back_to_local_packages_layer(self):
        script = read(".github/scripts/bootc-build.sh")
        assert "fristad-packages" in script
        assert "packages/Containerfile" in script
        assert "PACKAGES_IMAGE" in script


    def test_packages_workflow_staged(self):
        workflow = read(".github/workflows-pending/packages-layer.yml")
        assert "fristad-packages" in workflow
        assert "packages/Containerfile" in workflow


    def test_setup_tui_is_bootc_only(self):
        # ADR-0009: proper live-ISO installer, offline embedded image.
        plan = read("setup/internal/steps/plan.go")
        assert "bootc" in plan and "to-filesystem" in plan
        assert "--skip-fetch-check" in plan
        assert "pacman -Syu" not in plan
        assert "InsertGemsRepo" not in plan
        assert "whole disk" in plan
        assert "live ISO" in read("docs/installer.md")


    def test_docs_say_bootc_only(self):
        assert "bootc-only" in read("README.md")
        assert "ADR-0008" in read("docs/bootc.md")
        assert "superseded by ADR-0008" in read(
            "docs/adr/0001-dual-track-mutable-and-bootc.md")


if __name__ == "__main__":
    unittest.main()
