"""Shared helpers for bootc evidence tests (not a test module itself)."""

import importlib.util
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO_ROOT = HERE.parents[1]


def load_script(filename, module_name):
    """Import a hyphenated script in this directory as a module."""
    spec = importlib.util.spec_from_file_location(module_name, HERE / filename)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def canonical_variants():
    """The settled matrix: desktop 2x2 plus the #84 server pair."""
    return [
        {
            "name": "fristad",
            "image": "ghcr.io/example/fristad",
            "kernel": "linux",
            "nvidia": False,
            "gaming": False,
            "server": False,
            "channels": ["stable", "testing"],
        },
        {
            "name": "fristad-nvidia",
            "image": "ghcr.io/example/fristad-nvidia",
            "kernel": "linux",
            "nvidia": True,
            "gaming": False,
            "server": False,
            "channels": ["stable", "testing"],
        },
        {
            "name": "fristad-gaming",
            "image": "ghcr.io/example/fristad-gaming",
            "kernel": "linux-cachyos",
            "nvidia": False,
            "gaming": True,
            "server": False,
            "channels": ["stable", "testing"],
        },
        {
            "name": "fristad-nvidia-gaming",
            "image": "ghcr.io/example/fristad-nvidia-gaming",
            "kernel": "linux-cachyos",
            "nvidia": True,
            "gaming": True,
            "server": False,
            "channels": ["stable", "testing"],
        },
        {
            "name": "fristad-server",
            "image": "ghcr.io/example/fristad-server",
            "kernel": "linux",
            "nvidia": False,
            "gaming": False,
            "server": True,
            "channels": ["stable", "testing"],
        },
        {
            "name": "fristad-server-nvidia",
            "image": "ghcr.io/example/fristad-server-nvidia",
            "kernel": "linux",
            "nvidia": True,
            "gaming": False,
            "server": True,
            "channels": ["stable", "testing"],
        },
    ]


def load_repo_json(relative):
    return json.loads((REPO_ROOT / relative).read_text(encoding="utf-8"))
