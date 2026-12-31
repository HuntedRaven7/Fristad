"""Launcher index (#88) and timeline/workspaces (#89).

The parsers consume files other tools produce (ujust recipes, a toggles
registry, snapper/bootc JSON, hand-edited workspace documents), so the
contract under test is: good input normalises deterministically, bad
input raises ValueError (CLI exit 2), and restore is a plan, never an
execution.
"""

import importlib.util
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]


def load_script(name, module_name):
    spec = importlib.util.spec_from_file_location(
        module_name, REPO_ROOT / "scripts" / name)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


launcher = load_script("launcher-index.py", "launcher_index")
timeline = load_script("timeline.py", "timeline")

SNAPSHOT_JUST = """\
# Create a bootable pre-update Snapper snapshot
create-snapshot:
  @fristad-snapshot create

# Boot into a specific Snapper snapshot
boot-snapshot number:
  @fristad-snapshot boot "{{number}}"

alias snapshots := list-snapshots
channel := "stable"
"""


class LauncherParseTest(unittest.TestCase):
    def test_recipes_carry_comment_params_and_category(self):
        entries = launcher.parse_ujust_text(SNAPSHOT_JUST, "snapshot.just")
        self.assertEqual([e["name"] for e in entries],
                         ["create-snapshot", "boot-snapshot"])
        self.assertEqual(entries[0]["description"],
                         "Create a bootable pre-update Snapper snapshot")
        self.assertEqual(entries[0]["category"], "snapshot")
        self.assertEqual(entries[0]["command"], "ujust create-snapshot")
        self.assertEqual(entries[1]["params"], "number")

    def test_duplicate_recipe_across_files_fails(self):
        with tempfile.TemporaryDirectory() as tmp:
            Path(tmp, "a.just").write_text("# A\nupdate:\n  @true\n")
            Path(tmp, "b.just").write_text("# B\nupdate:\n  @true\n")
            with self.assertRaises(ValueError):
                launcher.parse_ujust_dir(tmp)

    def test_real_ujust_dir_parses_and_is_searchable(self):
        index = launcher.build_index(
            launcher.parse_ujust_dir(REPO_ROOT / "ujust.d"),
            launcher.discover_toggles(REPO_ROOT / "bin"))
        names = {e["name"] for e in index["entries"]}
        self.assertIn("create-snapshot", names)
        self.assertIn("nightlight", names)  # discovered fristad-toggle-*
        self.assertNotIn("enabled", names)  # query helper, not a setting
        hits = launcher.search(index, "snapshot")
        self.assertTrue(any("snapshot" in h["name"] for h in hits))


class ToggleRegistryTest(unittest.TestCase):
    def test_registry_shapes_and_defaults(self):
        for data in ([{"id": "nightlight"}],
                     {"toggles": [{"name": "nightlight",
                                   "description": "Warm colours at night",
                                   "default": False,
                                   "keywords": ["blue-light"]}]}):
            entries = launcher.parse_toggles_registry(data)
            self.assertEqual(entries[0]["id"], "toggle:nightlight")
            self.assertEqual(entries[0]["command"],
                             "fristad-toggle nightlight")
        entries = launcher.parse_toggles_registry(
            {"toggles": [{"id": "nightlight", "default": False,
                          "keywords": ["blue-light"]}]})
        self.assertIs(entries[0]["default"], False)
        self.assertIn("blue-light", entries[0]["keywords"])

    def test_bad_registry_fails_loudly(self):
        for data in ({"nope": []}, [{"description": "no id"}],
                     [{"id": "Bad Id"}], [{"id": "x"}, {"id": "x"}],
                     [{"id": "x", "default": "yes"}],
                     [{"id": "x", "keywords": "warm"}]):
            with self.assertRaises(ValueError, msg=repr(data)):
                launcher.parse_toggles_registry(data)


class FuzzySearchTest(unittest.TestCase):
    def setUp(self):
        self.index = launcher.build_index(
            launcher.parse_ujust_text(SNAPSHOT_JUST, "snapshot.just"),
            launcher.parse_toggles_registry([
                {"id": "animations", "description": "Window animations"},
                {"id": "nightlight", "description": "Warm colours"},
            ]))

    def test_exact_beats_prefix_beats_subsequence(self):
        hits = launcher.search(self.index, "create-snapshot")
        self.assertEqual(hits[0]["name"], "create-snapshot")
        hits = launcher.search(self.index, "anim")
        self.assertEqual(hits[0]["name"], "animations")
        hits = launcher.search(self.index, "csnap")  # subsequence
        self.assertEqual(hits[0]["name"], "create-snapshot")

    def test_kind_filter_limit_and_no_match(self):
        hits = launcher.search(self.index, "a", kind="toggle", limit=1)
        self.assertEqual(len(hits), 1)
        self.assertEqual(hits[0]["kind"], "toggle")
        self.assertEqual(launcher.search(self.index, "zzzzqq"), [])
        with self.assertRaises(ValueError):
            launcher.search(self.index, "a", limit=0)

    def test_cli_json_and_bad_toggles_exit_2(self):
        with tempfile.TemporaryDirectory() as tmp:
            ujust = Path(tmp, "ujust.d")
            ujust.mkdir()
            (ujust / "snapshot.just").write_text(SNAPSHOT_JUST)
            result = subprocess.run(
                [sys.executable, str(REPO_ROOT / "scripts/launcher-index.py"),
                 "--ujust-dir", str(ujust), "--bin-dir", tmp,
                 "--json", "snap"],
                capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertTrue(json.loads(result.stdout)["results"])
            bad = Path(tmp, "bad.json")
            bad.write_text("{not json")
            result = subprocess.run(
                [sys.executable, str(REPO_ROOT / "scripts/launcher-index.py"),
                 "--ujust-dir", str(ujust), "--toggles", str(bad)],
                capture_output=True, text=True)
            self.assertEqual(result.returncode, 2)


SNAPPER = {"root": [
    {"number": 0, "date": "2026-12-29 09:00:00", "description": "current"},
    {"number": 3, "date": "2026-12-28 09:00:00",
     "description": "pre-update", "cleanup": "number"},
    {"number": 4, "date": "2026-12-29 08:00:00", "description": "pre-update"},
]}

BOOTC = {"status": {
    "booted": {"image": {"image": "ghcr.io/example/fristad:stable",
                         "digest": "sha256:aaa"}},
    "rollback": {"image": {"image": "ghcr.io/example/fristad:stable",
                           "digest": "sha256:bbb"}},
    "staged": None,
}}


class TimelineTest(unittest.TestCase):
    def test_snapper_skips_live_root_and_normalises_dates(self):
        entries = timeline.parse_snapper(SNAPPER)
        self.assertEqual([e["metadata"]["number"] for e in entries], [3, 4])
        self.assertEqual(entries[0]["timestamp"], "2026-12-28T09:00:00Z")
        self.assertTrue(all(e["rollback"] for e in entries))
        # Bare-list and {"snapshots": ...} shapes agree.
        self.assertEqual(
            timeline.parse_snapper(SNAPPER["root"]),
            timeline.parse_snapper({"snapshots": SNAPPER["root"]}))

    def test_bootc_roles(self):
        entries = timeline.parse_bootc(BOOTC)
        self.assertEqual([e["metadata"]["role"] for e in entries],
                         ["booted", "rollback"])
        self.assertTrue(entries[0]["current"])
        self.assertTrue(entries[1]["rollback"])
        listed = timeline.parse_bootc(
            [{"image": "img:a"}, {"image": "img:b"}])
        self.assertEqual([e["metadata"]["role"] for e in listed],
                         ["booted", "rollback"])

    def test_unify_sorts_newest_first_undated_last_and_dedupes(self):
        document = timeline.unify(timeline.parse_snapper(SNAPPER),
                                  timeline.parse_bootc(BOOTC),
                                  timeline.parse_snapper(SNAPPER))
        ids = [e["id"] for e in document["entries"]]
        self.assertEqual(len(ids), len(set(ids)))
        self.assertEqual(ids[0], "snapper:root:4")
        self.assertEqual(ids[1], "snapper:root:3")
        # Undated bootc deployments follow, current before rollback.
        self.assertTrue(ids[2].startswith("bootc:booted:"))
        self.assertTrue(ids[3].startswith("bootc:rollback:"))

    def test_bad_inputs_raise_value_error(self):
        for func, data in ((timeline.parse_snapper, {"root": [{"number": "x"}]}),
                           (timeline.parse_snapper, 42),
                           (timeline.parse_bootc, {"status": {"booted": 3}}),
                           (timeline.parse_bootc, "nope"),
                           (timeline.parse_timestamp, "yesterday-ish")):
            with self.assertRaises(ValueError, msg=repr(data)):
                func(data)

    def test_cli_timeline_json(self):
        with tempfile.TemporaryDirectory() as tmp:
            snapper = Path(tmp, "snapper.json")
            snapper.write_text(json.dumps(SNAPPER))
            bootc = Path(tmp, "bootc.json")
            bootc.write_text(json.dumps(BOOTC))
            result = subprocess.run(
                [sys.executable, str(REPO_ROOT / "scripts/timeline.py"),
                 "timeline", "--snapper", str(snapper),
                 "--bootc", str(bootc), "--json"],
                capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(len(json.loads(result.stdout)["entries"]), 4)
            result = subprocess.run(
                [sys.executable, str(REPO_ROOT / "scripts/timeline.py"),
                 "timeline"], capture_output=True, text=True)
            self.assertEqual(result.returncode, 2)


WORKSPACE = {
    "version": 1,
    "project": {
        "name": "fristad-dev",
        "root": "/home/user/Fristad",
        "workspaces": [
            {"id": 1, "name": "code", "layout": "dwindle", "windows": [
                {"app": "foot", "args": ["-e", "nvim"]},
                {"command": "firefox", "title": "docs"},
            ]},
            {"id": 2, "windows": [{"app": "btop"}]},
        ],
    },
}


class WorkspaceTest(unittest.TestCase):
    def test_validate_normalises_and_defaults_cwd_to_root(self):
        document = timeline.validate_workspace(WORKSPACE)
        window = document["project"]["workspaces"][0]["windows"][0]
        self.assertEqual(window["command"], "foot")
        self.assertEqual(window["cwd"], "/home/user/Fristad")
        # Flat shape (no "project" wrapper) is accepted too.
        flat = dict(WORKSPACE["project"], version=1)
        self.assertEqual(timeline.validate_workspace(flat), document)

    def test_all_problems_reported_at_once(self):
        bad = {"version": 99, "bogus": True, "project": {
            "name": "Not A Slug", "workspaces": [
                {"id": 1, "windows": [{"args": "oops"}, {"typo": 1}]},
                {"id": 1, "windows": []},
            ]}}
        with self.assertRaises(ValueError) as caught:
            timeline.validate_workspace(bad)
        message = str(caught.exception)
        for fragment in ("version", "bogus", "slug", "args",
                         "duplicate", "'app' or 'command'"):
            self.assertIn(fragment, message)

    def test_save_load_roundtrip_and_restore_plan(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp, "nested/project.json")
            timeline.save_workspace(WORKSPACE, path)
            self.assertEqual(timeline.load_workspace(path),
                             timeline.validate_workspace(WORKSPACE))
            # Atomic save leaves no temp file behind.
            self.assertEqual([p.name for p in path.parent.iterdir()],
                             ["project.json"])
            plan = timeline.restore_plan(timeline.load_workspace(path))
            self.assertEqual(plan["project"], "fristad-dev")
            self.assertEqual([s["argv"] for s in plan["steps"]],
                             [["foot", "-e", "nvim"], ["firefox"], ["btop"]])
            self.assertEqual([s["workspace"] for s in plan["steps"]],
                             [1, 1, 2])

    def test_cli_validate_save_restore(self):
        with tempfile.TemporaryDirectory() as tmp:
            draft = Path(tmp, "draft.json")
            draft.write_text(json.dumps(WORKSPACE))
            saved = Path(tmp, "project.json")
            script = str(REPO_ROOT / "scripts/timeline.py")
            for argv in (["workspace", "validate", str(draft)],
                         ["workspace", "save", "--input", str(draft),
                          "--output", str(saved)],
                         ["workspace", "restore", str(saved), "--json"]):
                result = subprocess.run([sys.executable, script, *argv],
                                        capture_output=True, text=True)
                self.assertEqual(result.returncode, 0,
                                 f"{argv}: {result.stderr}")
            self.assertIn("foot", result.stdout)
            draft.write_text('{"project": {"name": "x", "workspaces": []}}')
            result = subprocess.run(
                [sys.executable, script, "workspace", "validate", str(draft)],
                capture_output=True, text=True)
            self.assertEqual(result.returncode, 2)


if __name__ == "__main__":
    unittest.main()
