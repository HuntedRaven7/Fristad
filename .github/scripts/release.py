#!/usr/bin/env python3
"""Release automation helpers for Fristad (#49, versioning rules from #42).

Subcommands:

  validate VERSION [--lane monthly|security]
      Check a CalVer version. `YYYY.MM` is the monthly stable release,
      `YYYY.MM.N` is a security fast-lane patch release.

  changelog --version V --until SHA [--since REF] [--lane L] [--output FILE]
      Markdown release notes: user highlights first, then migration and
      upstream cherry-pick notes, the full commit list by category, and
      contributors.

  checklist --version V --sha SHA [--lane L] [--changelog FILE] [--dry-run]
      Create or update the single release issue for VERSION. Automated rows
      are read from the GitHub Actions runs for SHA; manual rows keep their
      ticks across updates.

  mirror-health [--base URL] [--max-age-stable DAYS] [--max-age-testing DAYS]
                [--verify-signature] [--dry-run]
      Check that the Gems channel databases answer and are fresh. A problem
      opens or updates one alert issue; a clean run closes it.

Nothing here tags, signs or promotes packages. Promotion copies signed Gems
artifacts and happens in the Gems repository (#6).
"""

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request
from datetime import datetime, timezone
from email.utils import parsedate_to_datetime
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ghissues  # noqa: E402

CALVER = re.compile(r"^(\d{4})\.(0[1-9]|1[0-2])(?:\.([1-9]\d*))?$")
CALVER_TAG = re.compile(r"^\d{4}\.(0[1-9]|1[0-2])(\.[1-9]\d*)?$")
GEMS_BASE = "https://edward.tarxz.zip/gems/arch"
GEMS_KEY_URL = "https://edward.tarxz.zip/gems/repo.gpg.asc"
GEMS_KEY_FINGERPRINT = "652ACCB51DC2BF37158B7E350ECBDB17AEE9F8E7"
CHANNELS = ("stable", "testing")
MIRROR_MARKER = "<!-- fristad-mirror-health -->"
RELEASE_MARKER = "<!-- fristad-release: {} -->"

ADVISORY_RE = re.compile(r"\b(CVE-\d{4}-\d+|ASA-\d{6}-\d+|GHSA(-[0-9a-z]{4}){3})\b", re.I)
SECURITY_RE = re.compile(r"\b(security|vulnerab\w*)\b", re.I)
FIX_RE = re.compile(r"^(fix(es|ed)?\b|bugfix\b|hotfix\b|revert\b)", re.I)
ADD_RE = re.compile(r"^(feat(ure)?\b|add(s|ed)?\b|new\b|introduce\b)", re.I)
NOISE_RE = re.compile(r"^(chore|docs?|test(s)?|ci|lint|completions|refactor|style|merge|renovate|bump)\b", re.I)
UPSTREAM_SHA_RE = re.compile(r"upstream[^\n]*?\b([0-9a-f]{7,40})\b", re.I)
DRIFT_RE = re.compile(r"drift\s+(?:issue\s+)?#(\d+)", re.I)
TRAILER_RE = re.compile(r"^Release-note:\s*(.+)$", re.I | re.M)


def parse_version(version):
    match = CALVER.match(version)
    if not match:
        raise ValueError(f"{version!r} is not CalVer: use YYYY.MM (monthly) or YYYY.MM.N (security patch)")
    year, month, patch = int(match.group(1)), int(match.group(2)), match.group(3)
    return {"year": year, "month": month, "patch": int(patch) if patch else None,
            "lane": "security" if patch else "monthly"}


def check_lane(version, lane):
    info = parse_version(version)
    if lane and lane != info["lane"]:
        raise ValueError(
            f"{version} is a {info['lane']} version but lane {lane!r} was requested "
            "(monthly releases are YYYY.MM, security patches YYYY.MM.N)")
    return info


# --- git ---------------------------------------------------------------------

def git(*args, cwd=None):
    result = subprocess.run(["git", *args], capture_output=True, text=True, cwd=cwd, check=False)
    if result.returncode != 0:
        raise RuntimeError(result.stderr.strip() or f"git {' '.join(args)} failed")
    return result.stdout


def previous_release(until, cwd=None):
    """Latest CalVer tag reachable from `until`; else the latest tag; else None."""
    tags = git("tag", "--merged", until, "--sort=-creatordate", cwd=cwd).split()
    for tag in tags:
        if CALVER_TAG.match(tag):
            return tag
    return tags[0] if tags else None


def collect_commits(since, until, cwd=None):
    rng = f"{since}..{until}" if since else until
    raw = git("log", "--no-merges", "--format=%H%x1f%an%x1f%s%x1f%b%x1e", rng, cwd=cwd)
    commits = []
    for record in raw.split("\x1e"):
        record = record.strip("\n")
        if not record.strip():
            continue
        sha, author, subject, body = (record.split("\x1f") + ["", "", "", ""])[:4]
        commits.append({"sha": sha.strip(), "author": author, "subject": subject.strip(), "body": body.strip()})
    return commits


def added_migrations(since, until, cwd=None):
    rng = f"{since}..{until}" if since else until
    if since:
        out = git("diff", "--name-status", "--diff-filter=A", rng, "--", "migrations", cwd=cwd)
        return [line.split("\t", 1)[1] for line in out.splitlines() if "\t" in line]
    return []


# --- changelog ---------------------------------------------------------------

def classify(commit):
    text = f"{commit['subject']}\n{commit['body']}"
    subject = re.sub(r"^[\w./-]+:\s*", "", commit["subject"])
    # An advisory id always counts; the bare word only outside housekeeping,
    # so "docs: describe the security fast lane" stays out of Security.
    if ADVISORY_RE.search(text) or (SECURITY_RE.search(commit["subject"]) and not is_noise(commit)):
        return "Security"
    if FIX_RE.match(subject) or FIX_RE.match(commit["subject"]):
        return "Fixed"
    if ADD_RE.match(subject) or ADD_RE.match(commit["subject"]):
        return "Added"
    return "Changed"


def is_noise(commit):
    return bool(NOISE_RE.match(commit["subject"]))


def highlights(commits):
    """User-facing summary lines.

    Release-note trailers win and are used verbatim. Security items are always
    included. Without trailers, Added commits that are not housekeeping stand
    in, capped so the list stays readable.
    """
    lines = []
    seen = set()

    def add(text):
        if text not in seen:
            seen.add(text)
            lines.append(text)

    for commit in commits:
        for note in TRAILER_RE.findall(commit["body"]):
            add(note.strip())
    for commit in commits:
        if classify(commit) == "Security":
            add(f"Security: {commit['subject']}")
    if not any(TRAILER_RE.search(c["body"]) for c in commits):
        extra = [c for c in commits if classify(c) == "Added" and not is_noise(c)]
        for commit in extra[:10]:
            add(commit["subject"])
    return lines


def upstream_provenance(commits):
    rows = []
    for commit in commits:
        text = f"{commit['subject']}\n{commit['body']}"
        shas = UPSTREAM_SHA_RE.findall(text)
        drifts = DRIFT_RE.findall(text)
        if shas or drifts:
            ref = ", ".join([f"upstream `{s[:12]}`" for s in shas] + [f"drift #{d}" for d in drifts])
            rows.append(f"- {commit['subject']} ({ref}; `{commit['sha'][:7]}`)")
    return rows


def render_changelog(version, lane, sha, since, commits, migrations, date, advisory=None):
    lines = [f"# Fristad {version}", ""]
    lines.append(f"Commit `{sha[:12]}` · {'security fast-lane patch' if lane == 'security' else 'monthly stable'} · {date}")
    if since:
        lines.append(f"Changes since `{since}`.")
    lines.append("")
    if lane == "security":
        lines += ["> **Security release.** Update with `ujust update`; a pre-update snapshot is taken first.", ""]
        if advisory:
            lines += [f"Advisory: {advisory}", ""]

    notes = highlights(commits)
    lines += ["## Highlights", ""]
    lines += [f"- {n}" for n in notes] if notes else ["- No user-facing highlights recorded; see the full list below."]
    lines.append("")

    if migrations:
        lines += ["## Migrations and manual actions", "",
                  "These migrations run during `ujust update`:", ""]
        lines += [f"- `{m}`" for m in migrations]
        lines.append("")

    provenance = upstream_provenance(commits)
    if provenance:
        lines += ["## Upstream cherry-picks", ""] + provenance + [""]

    lines += ["## All changes", ""]
    for category in ("Security", "Added", "Changed", "Fixed"):
        rows = [c for c in commits if classify(c) == category]
        if not rows:
            continue
        lines += [f"### {category}", ""]
        lines += [f"- {c['subject']} (`{c['sha'][:7]}`)" for c in rows]
        lines.append("")
    if not commits:
        lines += ["No commits in this range.", ""]

    authors = sorted({c["author"] for c in commits if c["author"]}, key=str.lower)
    if authors:
        lines += ["## Contributors", "", ", ".join(authors), ""]
    return "\n".join(lines).rstrip() + "\n"


# --- release checklist -------------------------------------------------------

# (id, label, workflow file, required in lane)
AUTOMATED = [
    ("core-ci", "Core CI: CLI, shell shards, grep gates", "test.yml", {"monthly", "security"}),
    ("lint", "Lint and asset credits gate", "lint.yml", {"monthly"}),
    ("previews", "Theme preview drift check", "preview-check.yml", {"monthly"}),
    ("migrations", "Migration fixture harness", "migration-tests.yml", {"monthly"}),
    ("vm-boot", "VM boot smoke (image boots, SSH, CLI metadata)", "vm-smoke.yml", {"monthly", "security"}),
    ("acceptance", "Acceptance VM: install, update, rollback", "acceptance-vm.yml", {"monthly"}),
]

# (id, text, lanes it applies to)
MANUAL = [
    ("freeze", "Release commit SHA, upstream baseline and cherry-picked drift issues recorded", {"monthly"}),
    ("advisory", "Advisory reference (ASA/CVE or GHSA), affected packages and fixed version recorded", {"security"}),
    ("gates-strict", "`python3 .github/scripts/grep-gates.py --mode=strict` clean on the release commit", {"monthly"}),
    ("assets", "Asset/trademark audit done and MIT attribution intact", {"monthly"}),
    ("gems-build", "Gems `testing` build from this exact commit is signed; fingerprint recorded", {"monthly", "security"}),
    ("rollback", "Update and rollback proof attached (full for monthly, minimal for security)", {"monthly", "security"}),
    ("changelog", "Changelog reviewed (highlights read as user language)", {"monthly", "security"}),
    ("promote", "Exact tested artifacts promoted from Gems `testing` to `stable` (no rebuild); checksums match", {"monthly", "security"}),
    ("tag", "Frozen commit tagged and GitHub release published", {"monthly", "security"}),
    ("notify", "Security release reaches users through `ujust update` and a GitHub Security Advisory, if confirmed", {"security"}),
    ("after", "Stale `upstream-drift` issues closed; next drift digest confirmed", {"monthly"}),
]


def gate_status(runs):
    """Reduce workflow runs for one commit to pass, fail, pending or missing.

    The newest run wins; a later green run clears an earlier red one.
    """
    if not runs:
        return "missing", None
    latest = sorted(runs, key=lambda r: r.get("createdAt", ""), reverse=True)[0]
    if latest.get("status") != "completed":
        return "pending", latest
    if latest.get("conclusion") == "success":
        return "pass", latest
    return "fail", latest


def fetch_runs(workflow, sha, run=ghissues.subprocess_gh):
    out = run(["gh", "run", "list", "--workflow", workflow, "--commit", sha, "--limit", "10",
               "--json", "status,conclusion,url,createdAt"])
    return json.loads(out or "[]")


MARK = {"pass": "x", "fail": " ", "pending": " ", "missing": " "}
WORDS = {"pass": "green", "fail": "FAILED", "pending": "running", "missing": "no run on this commit"}


def render_checklist(version, lane, sha, statuses, changelog=None, previous=None, existing_ticks=()):
    """statuses: {gate id: (status, run)}. existing_ticks: manual ids already ticked."""
    required = [g for g in AUTOMATED if lane in g[3]]
    lines = [RELEASE_MARKER.format(version), "",
             f"# Release checklist: Fristad {version}", "",
             f"- Lane: **{'security fast lane' if lane == 'security' else 'monthly stable'}**",
             f"- Commit: `{sha}`"]
    if previous:
        lines.append(f"- Previous release: `{previous}`")
    lines += ["", "Automated gates are read from GitHub Actions runs on this exact commit and refreshed each time the "
              "checklist workflow runs. Manual rows keep their ticks.", "", "## Automated gates", ""]
    all_green = True
    for gate_id, label, workflow, lanes in AUTOMATED:
        if lane not in lanes:
            lines.append(f"- [ ] ~~{label}~~ (`{workflow}`): not required in the {lane} lane")
            continue
        status, run = statuses.get(gate_id, ("missing", None))
        all_green &= status == "pass"
        link = f" [run]({run['url']})" if run and run.get("url") else ""
        lines.append(f"- [{MARK[status]}] {label} (`{workflow}`): {WORDS[status]}{link}")
    lines += ["", "## Manual steps", ""]
    for manual_id, text, lanes in MANUAL:
        if lane not in lanes:
            continue
        tick = "x" if manual_id in existing_ticks else " "
        lines.append(f"- [{tick}] {text} <!-- m:{manual_id} -->")
    lines += ["", "## Verdict", ""]
    if all_green:
        lines.append("All required automated gates are green. Finish the manual steps, then promote in Gems.")
    else:
        lines.append("Not ready: at least one required automated gate is not green.")
    if lane == "security":
        lines += ["", "The security fast lane skips the monthly freeze and the full checklist but keeps the "
                  "core CI and the VM boot test."]
    if changelog:
        lines += ["", "## Changelog draft", "", changelog.strip()]
    return "\n".join(lines).rstrip() + "\n", all_green


def ticked_manual_ids(body):
    return set(re.findall(r"- \[[xX]\] .*<!-- m:([a-z-]+) -->", body or ""))


def command_checklist(args, issues=None, runs_fetcher=fetch_runs):
    info = check_lane(args.version, args.lane)
    lane = info["lane"]
    statuses = {}
    for gate_id, _label, workflow, lanes in AUTOMATED:
        if lane in lanes:
            statuses[gate_id] = gate_status(runs_fetcher(workflow, args.sha))
    changelog = Path(args.changelog).read_text(encoding="utf-8") if args.changelog else None
    marker = RELEASE_MARKER.format(args.version)
    issues = issues or ghissues.Issues()
    existing = [] if args.dry_run else issues.find_open(marker)
    ticks = ticked_manual_ids(existing[0].get("body")) if existing else set()
    body, ready = render_checklist(args.version, lane, args.sha, statuses, changelog, args.previous, ticks)
    title = f"Release checklist: Fristad {args.version}"
    if args.dry_run:
        print(body)
        return 0
    action, number = issues.upsert(marker, title, body)
    print(f"release checklist #{number}: {action}; ready={'yes' if ready else 'no'}")
    return 0


def command_changelog(args):
    info = check_lane(args.version, args.lane)
    since = args.since or previous_release(args.until)
    commits = collect_commits(since, args.until)
    migrations = added_migrations(since, args.until)
    sha = git("rev-parse", args.until).strip()
    date = args.date or datetime.now(timezone.utc).strftime("%Y-%m-%d")
    text = render_changelog(args.version, info["lane"], sha, since, commits, migrations, date, args.advisory)
    if args.output:
        Path(args.output).write_text(text, encoding="utf-8")
    else:
        sys.stdout.write(text)
    return 0


# --- Gems mirror health ------------------------------------------------------

def fetch(url, dest, timeout=30):
    req = urllib.request.Request(url, headers={"User-Agent": "fristad-mirror-health/1.0"})
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        Path(dest).write_bytes(resp.read())


def http_head(url, timeout=20, retries=3):
    """(status, last_modified or None). status 0 means the host never answered."""
    last = (0, None)
    for _ in range(retries):
        req = urllib.request.Request(url, method="HEAD", headers={"User-Agent": "fristad-mirror-health/1.0"})
        try:
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                stamp = resp.headers.get("Last-Modified")
                return resp.status, parsedate_to_datetime(stamp).astimezone(timezone.utc) if stamp else None
        except urllib.error.HTTPError as exc:
            last = (exc.code, None)
        except (urllib.error.URLError, TimeoutError, OSError):
            last = (0, None)
    return last


def check_mirror(base, max_age_days, now, head=http_head):
    """Findings for each channel's signed database. Empty list means healthy."""
    findings = []
    for channel in CHANNELS:
        for name in ("gems.db", "gems.db.sig"):
            url = f"{base}/{channel}/{name}"
            status, modified = head(url)
            if status != 200:
                findings.append(f"`{channel}`: {url} answered {status or 'nothing'} (expected 200)")
                continue
            if name == "gems.db":
                if modified is None:
                    findings.append(f"`{channel}`: {url} sends no Last-Modified, so freshness cannot be checked")
                else:
                    age = (now - modified).total_seconds() / 86400
                    if age > max_age_days[channel]:
                        findings.append(
                            f"`{channel}`: database last changed {age:.1f} days ago "
                            f"(limit {max_age_days[channel]} days)")
    return findings


def verify_signatures(base, run=subprocess.run):
    """Download each database and check its detached signature against the Gems key."""
    findings = []
    with tempfile.TemporaryDirectory() as tmp:
        home = Path(tmp) / "gnupg"
        home.mkdir(mode=0o700)
        key = Path(tmp) / "repo.gpg.asc"
        try:
            fetch(GEMS_KEY_URL, key)
        except (urllib.error.URLError, OSError) as exc:
            return [f"could not download the Gems public key: {exc}"]
        imported = run(["gpg", "--homedir", str(home), "--batch", "--with-colons", "--import-options",
                        "show-only", "--import", str(key)], capture_output=True, text=True)
        if GEMS_KEY_FINGERPRINT not in imported.stdout:
            findings.append(f"the key at {GEMS_KEY_URL} does not carry fingerprint {GEMS_KEY_FINGERPRINT}")
            return findings
        run(["gpg", "--homedir", str(home), "--batch", "--import", str(key)], capture_output=True, text=True)
        for channel in CHANNELS:
            db = Path(tmp) / f"{channel}.db"
            sig = Path(tmp) / f"{channel}.db.sig"
            try:
                fetch(f"{base}/{channel}/gems.db", db)
                fetch(f"{base}/{channel}/gems.db.sig", sig)
            except (urllib.error.URLError, OSError) as exc:
                findings.append(f"`{channel}`: could not download database or signature: {exc}")
                continue
            check = run(["gpg", "--homedir", str(home), "--batch", "--status-fd", "1", "--verify",
                         str(sig), str(db)], capture_output=True, text=True)
            if "[GNUPG:] VALIDSIG" not in check.stdout or GEMS_KEY_FINGERPRINT not in check.stdout:
                findings.append(f"`{channel}`: gems.db.sig does not verify against the Gems signing key")
    return findings


def render_mirror_alert(findings, base, max_age_days, run_url):
    lines = [MIRROR_MARKER, "", "# Gems mirror health alert", "",
             f"The scheduled check of `{base}` found problems. Fristad packages cannot be installed or updated "
             "from a stale or unreachable Gems channel; Arch packages are unaffected.", ""]
    lines += [f"- {f}" for f in findings]
    lines += ["", f"Limits: stable {max_age_days['stable']} days, testing {max_age_days['testing']} days.",
              "This issue is updated while the problem lasts and closes itself when the next check is clean."]
    if run_url:
        lines += ["", f"Run: {run_url}"]
    return "\n".join(lines) + "\n"


def command_mirror(args, issues=None, head=http_head, signatures=verify_signatures, now=None):
    now = now or datetime.now(timezone.utc)
    limits = {"stable": args.max_age_stable, "testing": args.max_age_testing}
    findings = check_mirror(args.base, limits, now, head)
    if args.verify_signature:
        findings += signatures(args.base)
    for finding in findings:
        print(f"::warning title=Gems mirror::{finding}")
    if not findings:
        print("Gems mirror healthy: both channels answer, are fresh and verify.")
    if args.dry_run:
        return 0
    issues = issues or ghissues.Issues()
    if findings:
        body = render_mirror_alert(findings, args.base, limits, args.run_url)
        action, number = issues.upsert(MIRROR_MARKER, "Gems mirror is stale or unreachable", body)
        print(f"alert issue #{number}: {action}")
    else:
        closed = issues.resolve(MIRROR_MARKER, "The scheduled Gems mirror check is clean again; closing.")
        if closed:
            print(f"closed alert issue(s): {closed}")
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)

    p = sub.add_parser("validate")
    p.add_argument("version")
    p.add_argument("--lane", choices=["monthly", "security"])

    p = sub.add_parser("changelog")
    p.add_argument("--version", required=True)
    p.add_argument("--until", required=True)
    p.add_argument("--since")
    p.add_argument("--lane", choices=["monthly", "security"])
    p.add_argument("--advisory")
    p.add_argument("--date")
    p.add_argument("--output")

    p = sub.add_parser("checklist")
    p.add_argument("--version", required=True)
    p.add_argument("--sha", required=True)
    p.add_argument("--lane", choices=["monthly", "security"])
    p.add_argument("--changelog")
    p.add_argument("--previous")
    p.add_argument("--dry-run", action="store_true")

    p = sub.add_parser("mirror-health")
    p.add_argument("--base", default=GEMS_BASE)
    p.add_argument("--max-age-stable", type=float, default=45.0)
    p.add_argument("--max-age-testing", type=float, default=14.0)
    p.add_argument("--verify-signature", action="store_true")
    p.add_argument("--run-url", default=os.environ.get("RUN_URL", ""))
    p.add_argument("--dry-run", action="store_true")

    args = parser.parse_args(argv)
    try:
        if args.command == "validate":
            info = check_lane(args.version, args.lane)
            print(f"{args.version}: {info['lane']}")
            return 0
        if args.command == "changelog":
            return command_changelog(args)
        if args.command == "checklist":
            return command_checklist(args)
        return command_mirror(args)
    except (ValueError, RuntimeError) as exc:
        print(f"release.py: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
