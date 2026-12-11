#!/usr/bin/env python3
"""ARCH.22b: the folder split's checks, read with no Godot run (tests/test_folder_split.py holds them).

The graph is read the way bake/shared/manifest.py godot_reach() reads it (its _gd_classes, _gd_strip, _GD_LOAD, _GD_EXTENDS): a
file's targets are the class names it uses, the res:// paths it preloads or loads, and what it extends.

Tops (the target tree, docs/current/architecture.md): bake/ (the Python bake package and the Godot bake steps in bake/steps/),
src/shared/, src/runtime/, tools/. A src file under neither src/shared/ nor src/runtime/ is `old` (no top; tests/architecture_layers.txt
maps no such folder, so architecture_smoke fails it). Rules (what each top may name):
  bake            bake and src/shared
  src/runtime     src/
  src/shared      src/shared
  any src file    never bake/ or tools/ (the old tools_from_src rule)
`top_edges` counts, per file, the named files in a forbidden top; tests/folder_split_allowlist.json holds {file: {count, reason}}.
The counts only go down: `tools/folder_split_census.py --lower` lowers (drops at 0) the allowlist counts. (The `unsorted` ceiling of
the files left in an old src/<layer>/ folder counted the moves down to 0 and is gone, ARCH.22b S6.)
"""
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package `bake`

from bake.shared import manifest  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

ROOT = store_paths.ROOT
ALLOWLIST = os.path.join(ROOT, "tests", "folder_split_allowlist.json")

NEW_TOPS = ("shared", "runtime")
ALLOWED = {"bake": {"bake", "shared"}, "runtime": {"runtime", "shared", "old"}, "shared": {"shared"}, "old": {"old"}}
ANYWHERE_FORBIDDEN_FROM_SRC = {"bake", "tools"}


def top_of(path):
    """bake, shared, runtime, old (a file directly in an old src/<layer>/ folder), tools, or None (tests, data, scenes ...)."""
    if path.startswith("bake/"):
        return "bake"
    if path.startswith("src/"):
        step = path.split("/")[1]
        return step if step in NEW_TOPS else "old"
    if path.startswith("tools/"):
        return "tools"
    return None


def forbidden(top, target_top):
    """Whether a file of `top` may not name a file of `target_top`."""
    if top in (None, "tools") or target_top is None:
        return False
    if top in ("shared", "runtime", "old") and target_top in ANYWHERE_FORBIDDEN_FROM_SRC:
        return True
    if top == "old":
        return False
    if top == "bake":
        return target_top in ("tools", "runtime")
    return target_top not in ALLOWED[top]


def scripts(root=ROOT):
    """The .gd files whose names are checked: every file under src/ and bake/ (the bake's steps are bake/steps/)."""
    out = []
    for folder in ("src", "bake"):
        for base, dirs, files in os.walk(os.path.join(root, folder)):
            dirs.sort()
            out += [os.path.relpath(os.path.join(base, f), root).replace(os.sep, "/") for f in sorted(files) if f.endswith(".gd")]
    return sorted(set(p for p in out if os.path.isfile(os.path.join(root, p))))


def targets(rel, classes, root=ROOT):
    """The files `rel` names: manifest.gd_files()'s one step (class names outside comments and strings, res:// literals, extends)."""
    with open(os.path.join(root, rel), encoding="utf-8", errors="replace") as handle:
        text = handle.read()
    found = set(manifest._GD_LOAD.findall(manifest._gd_strip(text, True)))
    found |= set(manifest._GD_EXTENDS.findall(manifest._gd_strip(text, True)))
    code = manifest._gd_strip(text, False)
    found |= {classes[w] for w in set(re.findall(r"\b[A-Za-z_]\w+\b", code)) if w in classes}
    found.discard(rel)
    return found


def top_edges(root=ROOT):
    """{file: count of the files it names in a forbidden top}, only the files with a count."""
    classes = manifest._gd_classes(root)
    out = {}
    for rel in scripts(root):
        top = top_of(rel)
        n = sum(1 for t in targets(rel, classes, root) if forbidden(top, top_of(t)))
        if n:
            out[rel] = n
    return out


def runtime_in_reach():
    """The files of godot_reach() under src/runtime/ (the guard: none)."""
    return sorted(p for p in manifest.godot_reach() if p.startswith("src/runtime/"))


def load_allowlist(path=ALLOWLIST):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def edge_problems(allowed, now):
    """Above the allowlist fails; below it fails "lower it"."""
    problems = []
    for path in sorted(set(allowed) | set(now)):
        have, held = now.get(path, 0), allowed.get(path, {}).get("count", 0)
        if have > held:
            problems.append(f"{path}: names {have} files in a forbidden top, allowed {held}: use the right layer, or the allowlist with a reason")
        elif have < held:
            problems.append(f"{path}: names {have}, allowlist {held}: lower it (tools/folder_split_census.py --lower)")
    return problems


def lower(root=ROOT):
    now = top_edges(root)
    allowed = load_allowlist()
    kept = {}
    for path, entry in allowed.items():
        if now.get(path, 0):
            kept[path] = dict(entry, count=min(entry["count"], now[path]))
    with open(ALLOWLIST, "w", encoding="utf-8") as handle:
        json.dump(kept, handle, indent=1, sort_keys=True)
        handle.write("\n")


def main(argv):
    if "--lower" in argv:
        lower()
    print(json.dumps({"top_edges": top_edges(), "runtime_in_reach": len(runtime_in_reach())}))


if __name__ == "__main__":
    main(sys.argv[1:])
