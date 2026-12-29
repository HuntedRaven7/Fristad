#!/usr/bin/env python3
"""Run Fristad's migration chain against fixture home directories.

Each fixture in test/migrations/manifest.json starts from a checked-in state
under test/migrations/fixtures/<name>/, runs the real fristad-migrate queue with
sandboxed command stubs and fixture-local replacements for absolute system
paths, then asserts the resulting config state, marker files, and stub calls.
Every migration in migrations/ must be named by a fixture's target_migrations,
so adding a migration without fixture coverage fails CI.

    python3 scripts/migration-test.py [--keep-tmp]
"""

import argparse
import difflib
import hashlib
import json
import os
import re
import shutil
import stat
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FIXTURES = ROOT / "test/migrations"

STUBS = {
    "sudo": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
if [[ ${1:-} == "-n" ]]; then exit 0; fi
exec "$@"
""",
    "fristad-i18n": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
printf '%s\\n' "$*"
""",
    "fristad-notification-dismiss": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
""",
    "fristad-pkg-add": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
""",
    "fristad-pkg-missing": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
[[ ${STUB_PKG_MISSING:-0} == 1 ]]
""",
    "fristad-cmd-present": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
[[ ${STUB_CMD_PRESENT:-0} == 1 ]]
""",
    "fristad-hw-match": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
[[ ${STUB_HW_MATCH:-0} == 1 ]]
""",
    "fristad-hw-nvidia-gsp": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
[[ ${STUB_HW_NVIDIA_GSP:-0} == 1 ]]
""",
    "fristad-battery-present": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
[[ ${STUB_BATTERY_PRESENT:-0} == 1 ]]
""",
    "fristad-state": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
""",
    "fristad-restart-tmux": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
""",
    "fristad-theme-set-splash": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
""",
    "fristad-boot-rebuild": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
""",
    "fristad-update-boot-splash": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
""",
    "fristad-boot-cmdline": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
""",
    "fristad-boot-backend": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
printf '%s\\n' "${STUB_BOOT_BACKEND:-none}"
""",
    "fristad-system-login": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
""",
    "lspci": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
printf '%s\\n' "${STUB_LSPCI_OUTPUT:-}"
""",
    "gsettings": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
""",
    "efibootmgr": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
""",
    "systemctl": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
[[ ${1:-} == "is-enabled" ]] && exit 1
exit 0
""",
    "sysctl": """#!/bin/bash
printf '%s %s\\n' "${0##*/}" "$*" >>"$STUB_CALL_LOG"
case "${1:-} ${2:-}" in
  "-n vm.swappiness") printf '%s\\n' "${STUB_SYSCTL_SWAPPINESS:-1}" ;;
  "-n vm.vfs_cache_pressure") printf '%s\\n' "${STUB_SYSCTL_VFS_PRESSURE:-50}" ;;
esac
""",
}


def say(ok, description, detail=""):
    if detail:
        print(detail, file=sys.stderr)
    print(f"{'ok' if ok else 'not ok'} - {description}")
    return ok


def read_bytes(path):
    return path.read_bytes() if path.is_file() else None


def tree_digest(root, skip):
    digest = hashlib.sha256()
    for path in sorted(root.rglob("*")):
        if not path.is_file():
            continue
        rel = path.relative_to(root).as_posix()
        if rel in skip or any(rel.startswith(s + "/") for s in skip):
            continue
        digest.update(rel.encode() + b"\0" + path.read_bytes() + b"\0")
    return digest.hexdigest()


def state_diff(expected, actual):
    lines = []
    for rel, want in sorted(expected.items()):
        have = read_bytes(actual / rel)
        if have is None:
            lines.append(f"  missing: {rel}")
            continue
        if have.decode("utf-8", "replace") != want:
            lines.append(f"  changed: {rel}")
            lines.extend(difflib.unified_diff(
                want.splitlines(keepends=True),
                have.decode("utf-8", "replace").splitlines(keepends=True),
                fromfile=f"expected/{rel}", tofile=f"actual/{rel}",
            ))
    return "\n".join(lines)


def write_stubs(bin_dir):
    bin_dir.mkdir(parents=True, exist_ok=True)
    for name, body in STUBS.items():
        path = bin_dir / name
        path.write_text(body, encoding="utf-8")
        path.chmod(path.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)


def rewrite_file(source, target, rewrites, fixture_root):
    text = source.read_text(encoding="utf-8")
    for old, new in rewrites:
        text = text.replace(old, new.replace("{ROOT}", str(fixture_root)))
    target.write_text(text, encoding="utf-8")


def seed_baseline(fixture_root):
    """Machine-wide files the current release already ships, so every fixture
    can run the entire chain without a deferred migration stopping the queue."""
    defaults = {
        "usr/lib/systemd/zram-generator.conf.d/90-fristad.conf":
            "[zram0]\ncompression-algorithm = lzo-rle\n",
        "etc/initcpio/install/fristad-splash":
            "# Stand-in for the packaged boot splash hook in the fixture root.\n",
        "var/lib/fristad/migrations/1795834060": "",
    }
    for rel, content in defaults.items():
        path = fixture_root / rel
        if not path.exists():
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(content, encoding="utf-8")


def prepare_runner(fixture_root):
    runner_dir = fixture_root / "runner"
    runner_dir.mkdir(exist_ok=True)
    runner = runner_dir / "fristad-migrate"
    source = (ROOT / "bin/fristad-migrate").read_text(encoding="utf-8")
    source = source.replace("lock_file=/var/lib/pacman/db.lck",
                            f"lock_file={fixture_root}/var/lib/pacman/db.lck")
    runner.write_text(source, encoding="utf-8")
    runner.chmod(0o755)
    return runner


def check_gate(manifest, migrations):
    covered = set()
    problems = []
    for fixture in manifest["fixtures"]:
        for name in fixture["target_migrations"]:
            if name not in migrations:
                problems.append(f"{fixture['name']} names unknown migration {name}")
            covered.add(name)
    uncovered = migrations - covered
    if uncovered:
        problems.append("migrations without a fixture assertion: " + ", ".join(sorted(uncovered)))
    return problems


def run_fixture(spec, manifest, migrations_dir, keep_tmp):
    name = spec["name"]
    tmp = Path(tempfile.mkdtemp(prefix=f"fristad-migration-{name}-"))
    fixture_root = tmp / "root"
    try:
        source = FIXTURES / "fixtures" / name
        if not source.is_dir():
            return say(False, f"{name}: fixture directory exists", f"missing {source}")
        shutil.copytree(source, fixture_root)
        seed_baseline(fixture_root)

        write_stubs(fixture_root / "bin")
        runner = prepare_runner(fixture_root)
        rewrites = manifest.get("path_rewrites", {})
        migration_dir = fixture_root / "fristad/migrations"
        migration_dir.mkdir(parents=True, exist_ok=True)
        for filename in sorted(p.name for p in migrations_dir.iterdir() if p.suffix == ".sh"):
            rewrite_file(ROOT / "migrations" / filename,
                         migration_dir / filename, rewrites.get(filename, []), fixture_root)

        call_log = fixture_root / "calls.log"
        call_log.touch()
        env = dict(os.environ)
        env.update({
            "HOME": str(fixture_root / "home"),
            "XDG_CONFIG_HOME": str(fixture_root / "home/.config"),
            "XDG_DATA_HOME": str(fixture_root / "home/.local/share"),
            "XDG_STATE_HOME": str(fixture_root / "home/.local/state"),
            "XDG_CACHE_HOME": str(fixture_root / "home/.cache"),
            "FRISTAD_PATH": str(fixture_root / "fristad"),
            "FRISTAD_MIGRATION_STATE": str(fixture_root / "home/.local/state/fristad/migrations"),
            "FRISTAD_MKINITCPIO_HOOKS_CONF": str(fixture_root / "etc/mkinitcpio.conf.d/fristad_hooks.conf"),
            "FRISTAD_VCONSOLE_CONF": str(fixture_root / "etc/vconsole.conf"),
            "FRISTAD_BOOT_MKINITCPIO": str(fixture_root / "usr/bin/mkinitcpio"),
            "FRISTAD_VCONSOLE_REBUILD_PENDING":
                str(fixture_root / "var/lib/fristad/migrations/1784476564.rebuild-pending"),
            "FRISTAD_BRCMFMAC_DMI_VENDOR": str(fixture_root / "etc/sys_vendor"),
            "FRISTAD_BRCMFMAC_CONF": str(fixture_root / "etc/modprobe.d/brcmfmac.conf"),
            "FRISTAD_MKINITCPIO_CONF": str(fixture_root / "etc/mkinitcpio.conf"),
            "FRISTAD_MKINITCPIO_CONF_DIR": str(fixture_root / "etc/mkinitcpio.conf.d"),
            "FRISTAD_PLYMOUTH_INSTALL_HOOK": str(fixture_root / "usr/lib/initcpio/install/plymouth"),
            "FRISTAD_VCONSOLE_REBUILD_MARKER":
                str(fixture_root / "var/lib/fristad/migrations/1791621765"),
            "STUB_BOOT_BACKEND": "none",
            "STUB_PKG_MISSING": "0",
            "STUB_CMD_PRESENT": "0",
            "STUB_HW_MATCH": "0",
            "STUB_SYSCTL_SWAPPINESS": "1",
            "STUB_SYSCTL_VFS_PRESSURE": "50",
            "STUB_LSPCI_OUTPUT": "",
            "STUB_CALL_LOG": str(call_log),
            "PATH": f"{fixture_root / 'bin'}:{ROOT / 'bin'}:{env.get('PATH', '')}",
        })
        env.update({key: str(value).replace("{ROOT}", str(fixture_root))
                    for key, value in spec.get("env", {}).items()})

        def run(*args):
            return subprocess.run([str(runner), *args], env=env, capture_output=True, text=True)

        result = run()
        if result.returncode != 0:
            return say(False, f"{name}: migration chain succeeds",
                       result.stdout + result.stderr + f"\ncalls:\n{call_log.read_text()}")

        expected = dict(manifest.get("global", {}).get("expect", {}))
        expected.update(spec.get("expect", {}))
        diff = state_diff(expected, fixture_root)
        if diff:
            return say(False, f"{name}: config state matches expected state",
                       f"config state diff:\n{diff}\nactual tree:\n" +
                       "\n".join(p.relative_to(fixture_root).as_posix()
                                 for p in sorted(fixture_root.rglob("*")) if p.is_file()))

        absent = list(manifest.get("global", {}).get("expect_absent", [])) + list(spec.get("expect_absent", []))
        present = [rel for rel in absent if (fixture_root / rel).exists()]
        if present:
            return say(False, f"{name}: absent paths stay absent", "unexpected files: " + ", ".join(present))

        calls = call_log.read_text(encoding="utf-8")
        want_calls = list(manifest.get("global", {}).get("expect_log", [])) + list(spec.get("expect_log", []))
        missing_calls = [entry for entry in want_calls if entry not in calls]
        if missing_calls:
            return say(False, f"{name}: migration chain invokes expected helpers",
                       f"missing calls: {missing_calls}\ncalls:\n{calls}")

        state_dir = Path(env["FRISTAD_MIGRATION_STATE"])
        markers = sorted(p.name for p in state_dir.glob("*.sh"))
        want_markers = sorted(manifest["global"]["expect_markers"])
        if markers != want_markers:
            return say(False, f"{name}: all migration markers are recorded",
                       f"expected: {want_markers}\nactual:   {markers}")

        if run("--pending").returncode == 0:
            return say(False, f"{name}: --pending reports no work after the chain")

        skip = {"calls.log", "runner/fristad-migrate"}
        before = tree_digest(fixture_root, skip)
        second = run()
        if second.returncode != 0 or tree_digest(fixture_root, skip) != before:
            return say(False, f"{name}: marker-aware second run changes nothing",
                       second.stdout + second.stderr)
        if calls.count("fristad-pkg-add gliff") != 1:
            return say(False, f"{name}: marker-aware second run replays no migration", calls)

        # Re-run migration scripts with their markers removed: their own state
        # changes must be idempotent, not only the runner's marker bookkeeping.
        for marker in state_dir.glob("*.sh"):
            marker.unlink()
        call_log.write_text("", encoding="utf-8")
        third = run()
        if third.returncode != 0:
            return say(False, f"{name}: idempotent migration replay succeeds",
                       third.stdout + third.stderr)
        replay_diff = state_diff(expected, fixture_root)
        if replay_diff or tree_digest(fixture_root, skip) != before:
            return say(False, f"{name}: second migration execution leaves state unchanged",
                       replay_diff or "fixture tree changed on replay")

        return say(True, f"{name}: fixture state, markers, and idempotency pass")
    finally:
        if keep_tmp:
            print(f"  kept fixture root: {tmp}", file=sys.stderr)
        else:
            shutil.rmtree(tmp, ignore_errors=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--keep-tmp", action="store_true", help="Keep temporary fixture directories")
    args = parser.parse_args()

    manifest = json.loads((FIXTURES / "manifest.json").read_text(encoding="utf-8"))
    migrations_dir = ROOT / "migrations"
    migrations = {p.name for p in migrations_dir.glob("*.sh")}

    gate_problems = check_gate(manifest, migrations)
    if gate_problems:
        for problem in gate_problems:
            say(False, "migration fixture coverage gate", problem)
        return 1
    say(True, f"every migration has a fixture assertion ({len(migrations)} migrations)")

    ok = True
    for spec in manifest["fixtures"]:
        if not run_fixture(spec, manifest, migrations_dir, args.keep_tmp):
            ok = False
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
