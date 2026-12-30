#!/usr/bin/env python3
import pathlib, subprocess, sys
root = pathlib.Path(__file__).resolve().parent
cmd = sys.argv[1] if len(sys.argv) > 1 else ""
scripts = {"launcher": "launcher-index.py", "timeline": "timeline.py", "scoreboard": "scoreboard.py", "receipt": "receipt.py"}
if cmd not in scripts:
    print("Usage: evidence.py <launcher|timeline|scoreboard|receipt> [args...]", file=sys.stderr); raise SystemExit(2)
raise SystemExit(subprocess.call([sys.executable, str(root / scripts[cmd])] + sys.argv[2:]))
