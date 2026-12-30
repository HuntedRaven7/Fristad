#!/usr/bin/env python3
"""Turn a qmllint JSON report into file:line:col findings, minus allowlisted noise.

Usage: qmllint-filter.py REPORT.json OUT.txt SHELL_DIR [ALLOWLIST.json]

SHELL_DIR is the real shell/ directory; paths in the output are relative to
its parent so they read `shell/...`. The allowlist defaults to
.github/qmllint-allowlist.json.
"""

import json
import os
import re
import sys
from pathlib import Path

DEFAULT_ALLOWLIST = Path(__file__).resolve().parent.parent / "qmllint-allowlist.json"


def load_allowlist(path):
    entries = json.loads(Path(path).read_text(encoding="utf-8")).get("entries", [])
    return [(entry["id"], re.compile(entry["message"])) for entry in entries]


def allowed(allowlist, warning_id, message):
    return any(wid == warning_id and rx.fullmatch(message) for wid, rx in allowlist)


def filter_report(report, root, allowlist):
    lines = []
    for entry in report.get("files", []):
        rel = os.path.relpath(os.path.realpath(entry["filename"]), root)
        for warning in entry.get("warnings", []):
            wid = warning.get("id", "")
            msg = warning.get("message", "")
            if allowed(allowlist, wid, msg):
                continue
            lines.append(f"{rel}:{warning.get('line', 0)}:{warning.get('column', 0)}: [{wid}] {msg}")
    return lines


def main(argv):
    if len(argv) not in (4, 5):
        print(__doc__, file=sys.stderr)
        return 2
    report_path, dst, shell_dir = argv[1:4]
    allowlist = load_allowlist(argv[4] if len(argv) == 5 else DEFAULT_ALLOWLIST)
    if not os.path.isfile(report_path) or os.path.getsize(report_path) == 0:
        print("lint: qmllint produced no JSON report; skipping QML findings", file=sys.stderr)
        return 0
    root = os.path.dirname(os.path.realpath(shell_dir))
    report = json.loads(Path(report_path).read_text(encoding="utf-8"))
    lines = filter_report(report, root, allowlist)
    with open(dst, "a", encoding="utf-8") as fh:
        fh.write("\n".join(lines) + ("\n" if lines else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
