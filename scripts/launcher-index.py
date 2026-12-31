#!/usr/bin/env python3
"""Index Fristad settings/actions for the launcher and search them (#88).

The launcher should not hard-code a settings catalogue. This script builds
one index from the two sources of truth that already exist:

* ``ujust.d/*.just`` -- every recipe, with the one-line ``#`` comment above
  it as its description (the same convention ``ujust --list`` uses), and
* a toggles registry JSON document describing the ``fristad-toggle-*``
  feature flags (see ``docs/launcher-timeline.md`` for the schema). When no
  registry is supplied, toggles are discovered from ``bin/fristad-toggle-*``
  so the index is still complete on a bare checkout.

Search is a small deterministic fuzzy matcher (exact > prefix > substring >
word-boundary subsequence > subsequence), stdlib only, so the launcher UI
can shell out to it or consume ``--json`` and rank identically.

    python3 scripts/launcher-index.py                  # list everything
    python3 scripts/launcher-index.py snap             # fuzzy search
    python3 scripts/launcher-index.py --json anim      # machine-readable
    python3 scripts/launcher-index.py --toggles toggles.json --kind toggle

Exit status: 0 on success (including "no matches"), 2 on bad input.
"""

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
INDEX_VERSION = 1

_RECIPE_HEAD = re.compile(r"^([a-z0-9][a-z0-9_-]*)((?:\s+[^:=]+)?)$")
_TOGGLE_ID = re.compile(r"^[a-z0-9][a-z0-9_-]*$")


# --------------------------------------------------------------------------
# ujust recipes
# --------------------------------------------------------------------------

def parse_ujust_text(text, source):
    """Parse one .just file's text into recipe entries.

    ``source`` is the file name recorded on each entry; its stem becomes
    the entry category (``snapshot.just`` -> ``snapshot``). Aliases and
    variable assignments are not recipes and are skipped.
    """
    category = Path(source).stem
    entries = []
    comment = ""
    for raw in text.splitlines():
        line = raw.rstrip()
        if not line.strip():
            comment = ""
            continue
        if line.lstrip().startswith("#"):
            text_part = line.lstrip()[1:].strip()
            comment = f"{comment} {text_part}".strip() if comment else text_part
            continue
        if line[0].isspace() or ":" not in line:
            comment = ""
            continue
        head, rest = line.split(":", 1)
        # `alias x := y` and `name := value` are not recipes.
        if rest.startswith("=") or head.strip().startswith("alias "):
            comment = ""
            continue
        match = _RECIPE_HEAD.match(head.strip())
        if match:
            name = match.group(1)
            params = (match.group(2) or "").strip()
            entries.append({
                "id": f"recipe:{name}",
                "kind": "recipe",
                "name": name,
                "title": name.replace("-", " "),
                "description": comment,
                "category": category,
                "command": f"ujust {name}",
                "params": params,
                "source": source,
                "keywords": _keywords(name, category, comment),
            })
        comment = ""
    return entries


def parse_ujust_dir(ujust_dir):
    """Parse every ``*.just`` file in a directory, sorted by file name."""
    ujust_dir = Path(ujust_dir)
    if not ujust_dir.is_dir():
        raise ValueError(f"ujust directory not found: {ujust_dir}")
    entries = []
    seen = {}
    for path in sorted(ujust_dir.glob("*.just")):
        for entry in parse_ujust_text(path.read_text(encoding="utf-8"), path.name):
            if entry["name"] in seen:
                raise ValueError(
                    f"duplicate ujust recipe {entry['name']!r} in "
                    f"{path.name} (already in {seen[entry['name']]})"
                )
            seen[entry["name"]] = path.name
            entries.append(entry)
    return entries


# --------------------------------------------------------------------------
# Toggles registry
# --------------------------------------------------------------------------

def parse_toggles_registry(data):
    """Validate a toggles registry document and return toggle entries.

    Accepted shapes: a bare list, or ``{"toggles": [...]}``. Each toggle
    needs an ``id`` (or ``name``); ``description``, ``category``,
    ``command``, ``default`` and ``keywords`` are optional. Bad input
    raises ValueError naming the offending entry -- never a silent skip,
    because a dropped toggle is a setting the launcher cannot find.
    """
    if isinstance(data, dict):
        data = data.get("toggles")
    if not isinstance(data, list):
        raise ValueError("toggles registry must be a list or {'toggles': [...]}")
    entries = []
    seen = set()
    for index, item in enumerate(data):
        where = f"toggles[{index}]"
        if not isinstance(item, dict):
            raise ValueError(f"{where}: must be an object")
        toggle_id = item.get("id", item.get("name"))
        if not isinstance(toggle_id, str) or not _TOGGLE_ID.match(toggle_id):
            raise ValueError(f"{where}: 'id' must be a slug like 'nightlight'")
        if toggle_id in seen:
            raise ValueError(f"{where}: duplicate toggle id {toggle_id!r}")
        seen.add(toggle_id)
        description = item.get("description", "")
        category = item.get("category", "toggle")
        command = item.get("command", f"fristad-toggle {toggle_id}")
        default = item.get("default")
        keywords = item.get("keywords", [])
        for field, value in (("description", description),
                             ("category", category), ("command", command)):
            if not isinstance(value, str):
                raise ValueError(f"{where}: {field!r} must be a string")
        if default is not None and not isinstance(default, bool):
            raise ValueError(f"{where}: 'default' must be true, false or absent")
        if not isinstance(keywords, list) or not all(
                isinstance(k, str) for k in keywords):
            raise ValueError(f"{where}: 'keywords' must be a list of strings")
        entries.append({
            "id": f"toggle:{toggle_id}",
            "kind": "toggle",
            "name": toggle_id,
            "title": toggle_id.replace("-", " "),
            "description": description,
            "category": category,
            "command": command,
            "params": "",
            "source": "toggles-registry",
            "default": default,
            "keywords": sorted(set(
                _keywords(toggle_id, category, description)
                + [k.lower() for k in keywords])),
        })
    return entries


def discover_toggles(bin_dir):
    """Fallback registry: one toggle per ``fristad-toggle-<name>`` in bin/."""
    bin_dir = Path(bin_dir)
    if not bin_dir.is_dir():
        return []
    names = sorted(
        path.name.removeprefix("fristad-toggle-")
        for path in bin_dir.glob("fristad-toggle-*")
        if _TOGGLE_ID.match(path.name.removeprefix("fristad-toggle-"))
        # enabled/disabled are query helpers, not settings of their own.
        and path.name not in ("fristad-toggle-enabled",
                              "fristad-toggle-disabled")
    )
    return parse_toggles_registry([{"id": name} for name in names])


def _keywords(*parts):
    words = set()
    for part in parts:
        for word in re.split(r"[^a-z0-9]+", part.lower()):
            if word:
                words.add(word)
    return sorted(words)


# --------------------------------------------------------------------------
# Index + fuzzy search
# --------------------------------------------------------------------------

def build_index(recipes, toggles):
    """Merge recipe and toggle entries into one versioned index document."""
    entries = sorted(recipes + toggles,
                     key=lambda e: (e["kind"], e["category"], e["name"]))
    return {"version": INDEX_VERSION, "entries": entries}


def _subsequence_score(query, text):
    """Score query as a subsequence of text, or None if it does not match.

    Consecutive runs and matches at word boundaries score higher, so
    ``csnap`` prefers ``create-snapshot`` over a scattered match.
    """
    score = 0
    pos = 0
    previous = -2
    for char in query:
        found = text.find(char, pos)
        if found == -1:
            return None
        score += 1
        if found == previous + 1:
            score += 2  # consecutive run
        if found == 0 or text[found - 1] in "-_ ":
            score += 3  # word boundary
        previous = found
        pos = found + 1
    return score


def fuzzy_score(query, entry):
    """Rank one entry against a query; None means no match.

    Tiers, best first: exact name, name prefix, name substring, keyword
    hit, then subsequence over name/description. Ties are broken by the
    caller on (kind, category, name) so results are deterministic.
    """
    query = query.strip().lower()
    if not query:
        return 0
    name = entry["name"].lower()
    if query == name:
        return 1000
    if name.startswith(query):
        return 800 - len(name)
    if query in name:
        return 600 - name.index(query)
    if query in entry.get("keywords", []):
        return 500
    best = None
    for text, weight in ((name, 10), (entry["title"].lower(), 8),
                         (entry["description"].lower(), 4),
                         (entry["category"].lower(), 6)):
        score = _subsequence_score(query, text)
        if score is not None:
            weighted = score * weight
            if best is None or weighted > best:
                best = weighted
    return best


def search(index, query, limit=20, kind=None):
    """Return matching entries, best first, each with a ``score`` field."""
    if limit < 1:
        raise ValueError("limit must be at least 1")
    scored = []
    for entry in index["entries"]:
        if kind is not None and entry["kind"] != kind:
            continue
        score = fuzzy_score(query, entry)
        if score is not None:
            scored.append((score, entry))
    scored.sort(key=lambda pair: (-pair[0], pair[1]["kind"],
                                  pair[1]["category"], pair[1]["name"]))
    return [dict(entry, score=score) for score, entry in scored[:limit]]


# --------------------------------------------------------------------------
# CLI
# --------------------------------------------------------------------------

def main(argv=None):
    parser = argparse.ArgumentParser(
        description="Index and fuzzy-search Fristad recipes and toggles.")
    parser.add_argument("query", nargs="*", help="search terms (default: list all)")
    parser.add_argument("--ujust-dir", default=str(ROOT / "ujust.d"))
    parser.add_argument("--toggles", help="toggles registry JSON file")
    parser.add_argument("--bin-dir", default=str(ROOT / "bin"),
                        help="used to discover toggles when --toggles is absent")
    parser.add_argument("--kind", choices=("recipe", "toggle"))
    parser.add_argument("--limit", type=int, default=20)
    parser.add_argument("--json", action="store_true", help="emit JSON")
    args = parser.parse_args(argv)

    try:
        recipes = parse_ujust_dir(args.ujust_dir)
        if args.toggles:
            try:
                registry = json.loads(
                    Path(args.toggles).read_text(encoding="utf-8"))
            except (OSError, json.JSONDecodeError) as exc:
                raise ValueError(f"cannot read toggles registry: {exc}") from exc
            toggles = parse_toggles_registry(registry)
        else:
            toggles = discover_toggles(args.bin_dir)
        index = build_index(recipes, toggles)
        query = " ".join(args.query)
        results = (search(index, query, limit=args.limit, kind=args.kind)
                   if query else
                   [e for e in index["entries"]
                    if args.kind is None or e["kind"] == args.kind])
    except ValueError as exc:
        print(f"launcher-index: {exc}", file=sys.stderr)
        return 2

    if args.json:
        print(json.dumps({"version": INDEX_VERSION, "query": query,
                          "results": results}, indent=2, sort_keys=True))
    else:
        for entry in results:
            line = f"{entry['command']:<40} {entry['description']}".rstrip()
            print(line)
        if not results:
            print(f"no matches for {query!r}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
