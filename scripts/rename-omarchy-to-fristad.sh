#!/bin/bash
# Replay the Fristad rebrand over an upstream Omarchy checkout or cherry-pick.
#
# Usage: scripts/rename-omarchy-to-fristad.sh [--rename-only] [--dry-run] [TARGET_DIR]
#
# Phases (in order):
#   1. Endpoint sweep: remove/replace upstream omarchy.org services, omacom
#      repositories, Discord/community links and security contacts. Mirror,
#      catalog, ISO and manual endpoints are deleted, never replaced with a
#      Fristad domain; repo/container references point at Fristad's GitHub
#      organisation, and security reports at private GitHub advisories.
#   2. Path rename: case-preserving omarchy -> fristad on all path components.
#   3. Content rename: case-preserving omarchy -> fristad in all text files.
#
# Run this against a staging copy of upstream files before committing a
# cherry-pick (issue #12), so no `omarchy-*` name or upstream endpoint slips
# back into the shipped tree. The script excludes itself and .git directories.
# Binary files keep their bytes; only their file names are renamed.
#
# Some endpoint retirals need code changes that cannot be expressed as a text
# substitution (for example removing a curl upload or a geo-lookup fallback).
# Those are handled once in the Fristad tree; see issue #5. So is the
# mkinitcpio drop-in rename `omarchy_hooks.conf` -> `p-fristad-hooks.conf`:
# the filename's sort position sits between `nvidia.conf` and
# `surface_device_modules.conf`, which the NVIDIA KMS filter depends on.

set -euo pipefail

SELF=$(readlink -f -- "${BASH_SOURCE[0]}")
RENAME_ONLY=0
DRY_RUN=0
TARGET=""

for arg in "$@"; do
  case $arg in
    --rename-only) RENAME_ONLY=1 ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help)
      sed -n '2,20p' "$SELF"
      exit 0
      ;;
    -*)
      echo "Unknown option: $arg" >&2
      exit 1
      ;;
    *)
      if [[ -n $TARGET ]]; then
        echo "Only one TARGET_DIR is accepted" >&2
        exit 1
      fi
      TARGET=$arg
      ;;
  esac
done

if [[ -z $TARGET ]]; then
  TARGET=$(cd -- "$(dirname -- "$SELF")/.." && pwd)
fi
TARGET=$(readlink -f -- "$TARGET")

if [[ ! -d $TARGET || $TARGET == "/" ]]; then
  echo "TARGET_DIR must be an existing directory other than /: $TARGET" >&2
  exit 1
fi

DRY_RUN=$DRY_RUN RENAME_ONLY=$RENAME_ONLY SELF=$SELF TARGET=$TARGET python3 - <<'PY'
import os
import re
import sys

dry = os.environ["DRY_RUN"] == "1"
rename_only = os.environ["RENAME_ONLY"] == "1"
self_path = os.environ["SELF"]
root = os.environ["TARGET"]
src = "omarchy"
dst = "fristad"
GITHUB = "https://github.com/HuntedRaven7/Fristad"
GEMS_URL = "https://github.com/HuntedRaven7/gems"

def map_name(name):
  """Case-preserving omarchy -> fristad for a single path component."""
  if src in name:
    return name.replace(src, dst)
  if src.capitalize() in name:
    return name.replace(src.capitalize(), dst.capitalize())
  if src.upper() in name:
    return name.replace(src.upper(), dst.upper())
  return name

def is_self(path):
  return os.path.abspath(path) == self_path

# Whole-file replacements, applied before the mechanical rename so they match
# upstream spelling on cherry-picked files.
REPLACEMENTS = [
  # Fristad's own GitHub organisation and package factory.
  (r'ghcr\.io/omacom/fristad-ci-qemu', 'ghcr.io/huntedraven7/fristad-ci-qemu'),
  (r'ghcr\.io/omacom/omarchy-ci-qemu', 'ghcr.io/huntedraven7/fristad-ci-qemu'),
  (r'ghcr\.io/omacom', 'ghcr.io/huntedraven7'),
  (r'https://github\.com/omacom/omarchy-pkgs', GEMS_URL),
  (r'(?<![A-Za-z0-9_/-])omacom/omarchy-pkgs', 'HuntedRaven7/gems'),
  (r'omacom/fristad-pkgs', 'HuntedRaven7/gems'),
  (r'omacom\\\.io', 'archlinux\\.org'),
  (r'https://github\.com/omacom/omarchy(?![A-Za-z0-9_-])', GITHUB),
  (r'(?<![A-Za-z0-9_/-])omacom/omarchy(?![A-Za-z0-9_/-])', 'HuntedRaven7/Fristad'),
  (r'https://github\.com/omacom/(omarchy|fristad)([A-Za-z0-9_-]+)',
   lambda m: f'https://github.com/HuntedRaven7/fristad{m.group(2)}'),
  (r'(?<![A-Za-z0-9_/-])omacom/(omarchy|fristad)([A-Za-z0-9_-]+)',
   lambda m: f'HuntedRaven7/fristad{m.group(2)}'),
  # Security contact: private GitHub advisories, no security@ mailbox.
  (r'security@omarchy\.org', GITHUB + '/security/advisories/new'),
  (r'https://omarchy\.org/teams/#security', GITHUB + '/security/advisories'),
  (r'https://omarchy\.org/security/credits/', GITHUB + '/security/advisories'),
  # Community and site links: Fristad has no website, Discord invite or
  # manual site yet.
  (r'https://omarchy\.org/discord', GITHUB + '/discussions'),
  (r'https://discord\.gg/tXFUdasqhY', GITHUB + '/discussions'),
  (r'https://omarchy\.org/manual/[^)\s"\']*', GITHUB + '#readme'),
  (r'https://([a-z]{2}(?:-[A-Za-z]{2})?\.)?omarchy\.org/?', GITHUB),
  (r'nightly\.omarchy\.org', 'github.com/HuntedRaven7/Fristad'),
  # Cut upstream services (logs / geo / radio); placeholder host keeps code
  # syntactically valid until the calling feature is retired in Fristad.
  (r'logs\.omarchy\.org', 'endpoint-retired.invalid'),
  (r'geo\.omarchy\.org', 'endpoint-retired.invalid'),
  (r'radio\.omarchy\.org', 'endpoint-retired.invalid'),
  (r'ntp\.omarchy\.org', 'time.cloudflare.com'),
  (r'speed\.omarchy\.org', 'speedtest.net'),
  (r'ping\.omacom\.io', 'ping.archlinux.org'),
  # No own Arch mirror: public Arch mirrors for Arch packages, Gems for
  # Fristad packages (wiring left to #6/#7).
  (r'Server = https://pkgs\.omarchy\.org/([a-z]+)/\$arch',
   r'# Server = <gems-repo>/\1/$arch  # TODO(#7): wire Gems package repository'),
  (r'Server = https://pkgs\.omarchy\.cn/([a-z]+)/\$arch',
   r'# Fristad does not operate a China mirror (see #7, #13)'),
  (r'Server = https://(?:arm-)?(?:stable-|rc-)?mirror\.omarchy\.cn/\$arch/\$repo',
   r'# Fristad does not operate a China mirror (see #7, #13)'),
  (r'Server = https://(?:rc-|stable-|arm-)?mirror\.omarchy\.cn/\$repo/os/\$arch',
   r'# Fristad does not operate a China mirror (see #7, #13)'),
  (r'https://(?:stable-|rc-|arm-)?mirror\.omarchy\.org/\\?\$repo/os/\\?\$arch',
   'https://geo.mirror.pkgbuild.com/$repo/os/$arch'),
  (r'https://arm-(?:stable-|rc-)?mirror\.omarchy\.org/\\?\$arch/\\?\$repo',
   'http://mirror.archlinuxarm.org/$arch/$repo'),
  (r'arm-(?:stable-|rc-)?mirror\.omarchy\.org', 'mirror.archlinuxarm.org'),
  (r'(?:stable-|rc-|arm-)?mirror\.omarchy\.org', 'geo.mirror.pkgbuild.com'),
  (r'pkgs\.omarchy\.org', 'gems.invalid'),
  (r'\*@omarchy\.org\\>\|', ''),
  (r'pkgs@omarchy\.org', 'gems@endpoint-retired.invalid'),
  # Bare site mentions, last so subdomain rules above take precedence.
  (r'(?<![A-Za-z0-9_/-])omarchy\.org', GITHUB),
]

# In docs and prepend files, lines mentioning deleted upstream catalog / ISO /
# China / key endpoints are dropped entirely (never substituted with a Fristad
# domain). Code files are never line-deleted: the substitution rules above
# keep their syntax intact, and the calling features are retired separately.
DELETE_LINE = re.compile(
  r'(?:iso\.omarchy\.org|plugins\.omarchy\.org|themes\.omarchy\.org|'
  r'omarchy\.org/themes/|omarchy\.cn|pkgs%40omarchy\.org|'
  r'github\.com/omacom-io/omarchy-mirror)',
  re.IGNORECASE,
)
DELETE_LINE_SUFFIXES = ('.md', '.prepend', '.toml')

RULES = [(re.compile(p), r) for p, r in REPLACEMENTS]

def sweep(data, allow_delete=False):
  text = data.decode("utf-8", "surrogateescape")
  out = []
  for line in text.splitlines(keepends=True):
    if allow_delete and DELETE_LINE.search(line):
      continue
    for pattern, replacement in RULES:
      line = pattern.sub(replacement, line)
    out.append(line)
  return "".join(out).encode("utf-8", "surrogateescape")

# Phase 1: endpoint sweep (before rename).
swept = 0
if not rename_only:
  for dirpath, dirnames, filenames in os.walk(root):
    dirnames[:] = [d for d in dirnames if d != ".git"]
    for name in filenames:
      p = os.path.join(dirpath, name)
      if is_self(p) or os.path.islink(p):
        continue
      try:
        with open(p, "rb") as fh:
          data = fh.read()
      except OSError:
        continue
      if b"\0" in data:
        continue
      new = sweep(data, name.endswith(DELETE_LINE_SUFFIXES))
      if new != data:
        swept += 1
        if not dry:
          with open(p, "wb") as fh:
            fh.write(new)

# Phase 2: rename path components, deepest first.
paths = []
for dirpath, dirnames, filenames in os.walk(root):
  dirnames[:] = [d for d in dirnames if d != ".git"]
  for name in dirnames + filenames:
    p = os.path.join(dirpath, name)
    if is_self(p):
      continue
    if map_name(name) != name:
      paths.append(p)
paths.sort(key=lambda p: (p.count(os.sep), len(p)), reverse=True)

for p in paths:
  new = os.path.join(os.path.dirname(p), map_name(os.path.basename(p)))
  if os.path.lexists(new):
    print(f"target exists, refusing to overwrite: {new}", file=sys.stderr)
    sys.exit(1)
  if not dry:
    os.rename(p, new)

# Phase 3: case-preserving content rename.
renamed = 0
for dirpath, dirnames, filenames in os.walk(root):
  dirnames[:] = [d for d in dirnames if d != ".git"]
  for name in filenames:
    p = os.path.join(dirpath, name)
    if is_self(p) or os.path.islink(p):
      continue
    try:
      with open(p, "rb") as fh:
        data = fh.read()
    except OSError:
      continue
    if b"\0" in data:
      continue
    before = data
    data = data.replace(b"OMARCHY", b"FRISTAD")
    data = data.replace(b"Omarchy", b"Fristad")
    data = data.replace(b"omarchy", b"fristad")
    if data != before:
      renamed += 1
      if not dry:
        with open(p, "wb") as fh:
          fh.write(data)

print(f"{swept} files swept, {len(paths)} paths renamed, "
      f"{renamed} files rewritten{dry and ' (dry run)' or ''}")
PY
