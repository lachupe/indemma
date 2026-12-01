#!/usr/bin/env python3
"""Assets whose import is stale: the source file and its .import are there, but a file the .import names under
dest_files is missing from .godot/imported.

That happens when a landing changes an asset's import settings (2026-11-25: the meshy icons' pictures turned to VRAM
compression, a new .s3tc.ctex) and nothing imports the checkout again: the game, which does not import, then cannot
load the asset ("Failed loading resource: res://assets/props/meshy-icons/Fornost_Citadel.glb", the user's play of
2026-11-28). run.sh asks this before it starts Godot and imports once where it answers stale.

    tools/stale_imports.py [--root=DIR] [--quiet]     exit 1 and the stale assets listed (--quiet: none), 0 when current
"""
from __future__ import annotations

import os
import re
import sys

DEST = re.compile(r'^dest_files=\[(.*)\]', re.M)
RES = re.compile(r'"res://([^"]+)"')
SKIP = {".godot", ".git", "storage", "node_modules"}


def stale(root: str) -> list[str]:
    """The res:// paths of the sources whose import is stale, sorted."""
    found: list[str] = []
    for top, folders, files in os.walk(root):
        # Godot's importer skips a folder holding .gdignore or another project's project.godot (godot-cpp's test project).
        folders[:] = [name for name in folders if name not in SKIP
                      and not os.path.exists(os.path.join(top, name, ".gdignore"))
                      and not os.path.exists(os.path.join(top, name, "project.godot"))]
        for name in files:
            if not name.endswith(".import"):
                continue
            path = os.path.join(top, name)
            source = path[: -len(".import")]
            if not os.path.exists(source):
                continue
            try:
                with open(path, encoding="utf-8", errors="replace") as handle:
                    text = handle.read()
            except OSError:
                continue
            match = DEST.search(text)
            if match is None:
                continue
            for dest in RES.findall(match.group(1)):
                if not os.path.exists(os.path.join(root, dest)):
                    found.append(os.path.relpath(source, root))
                    break
    return sorted(found)


def main(argv: list[str]) -> int:
    root = "."
    quiet = False
    for word in argv:
        if word.startswith("--root="):
            root = word.split("=", 1)[1]
        elif word == "--quiet":
            quiet = True
        else:
            print(__doc__, file=sys.stderr)
            return 5
    found = stale(root)
    if found and not quiet:
        print(f"{len(found)} assets with a stale import:")
        for path in found[:20]:
            print(f"  res://{path}")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
