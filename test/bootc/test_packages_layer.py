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
        # Utah pattern: bind-mount the repo, never COPY it (a COPY
        # layer ships in every image even after rm — whiteout bloat).
        assert "--mount=type=bind,from=packages,source=/repo,target=/tmp/fristad-repo,ro" in containerfile
        assert "COPY --from=packages" not in containerfile
        # base -> server/fristad matrix: base target + final FROM base.
        assert "AS base" in containerfile and "AS final" in containerfile
        assert "FROM ${BASE_IMAGE}" in containerfile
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
        # Staged in-run: a local packages build must build the
        # builder locally first and pass it explicitly, never pull
        # the unpublished fristad-builder GHCR tag (first-publish
        # 403, 2026-12-31).
        assert "builder/Containerfile" in script
        assert "localhost/fristad-builder" in script
        assert 'BUILDER_IMAGE=${builder_image}' in script


    def test_packages_workflow_staged(self):
        # One DAG workflow: builder -> packages -> base -> finals.
        workflow = read(".github/workflows-pending/bootc-build.yml")
        for needle in ("builder/Containerfile", "packages/Containerfile",
                       "fristad-packages", "fristad-builder", "fristad-base"):
            assert needle in workflow, needle
        # Old standalone packages workflow is a superseded stub.
        assert "superseded" in read(
            ".github/workflows-pending/packages-layer.yml").lower()

    def test_builder_and_two_layer_packages(self):
        builder = read("builder/Containerfile")
        assert "base-devel" in builder and "builder" in builder
        assert "fristad-builder" in read("builder/image-pin")
        pkg = read("packages/Containerfile")
        assert "BUILDER_IMAGE" in pkg
        # Metadata layer (db+manifest) before full repo layer.
        assert pkg.index("fristad.db.tar.gz") < pkg.index("COPY --from=build /repo /repo")
        assert "manifest.json" in read("packages/build-packages.sh")
        # No plugin system: voxtype must not stage an omarchy plugin.
        assert "omarchy" + "-plugin" not in read("packages/voxtype/PKGBUILD")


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
