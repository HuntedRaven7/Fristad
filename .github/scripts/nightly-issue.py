#!/usr/bin/env python3
"""Open, update or close the single failure issue for one scheduled workflow.

A failed or cancelled run opens the issue (or updates it and comments with the
new run, so a run of failures stays in one thread). A successful run closes
it. A skipped run, for example when no VM image is configured, changes nothing.
"""

import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ghissues  # noqa: E402


def marker(workflow):
    return f"<!-- fristad-nightly-failure: {workflow} -->"


def report(workflow, result, run_url, sha, issues):
    mark = marker(workflow)
    if result == "success":
        closed = issues.resolve(mark, f"Nightly `{workflow}` is green again: {run_url}")
        return "closed" if closed else "clean"
    if result not in ("failure", "cancelled", "timed_out"):
        return "ignored"
    body = (f"# Nightly {workflow} failing\n\n"
            f"The scheduled `{workflow}` run on `{sha}` ended with **{result}**.\n\n"
            f"Latest failing run: {run_url}\n\n"
            "This issue is updated on each failing night and closed by the next green run.")
    action, number = issues.upsert(mark, f"Nightly {workflow} failing", body,
                                   comment_on_update=f"Still failing: {run_url} (`{sha[:12]}`)")
    return f"{action} #{number}"


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--workflow", required=True)
    parser.add_argument("--result", required=True, help="needs.<job>.result")
    parser.add_argument("--run-url", required=True)
    parser.add_argument("--sha", required=True)
    args = parser.parse_args(argv)
    print(report(args.workflow, args.result, args.run_url, args.sha, ghissues.Issues()))
    return 0


if __name__ == "__main__":
    sys.exit(main())
