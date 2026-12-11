#!/usr/bin/env python3
"""ARCH.22: how much of the Godot steps' reach is code only the running game calls.

bake/shared/manifest.py godot_reach() stamps the bake's Godot steps with every .gd file the steps reach, so an edit to a
runtime-only function inside a reached file makes the bake stale. This counts, with no Godot run:

  files  the reached .gd files
  lines  the lines of top-level functions in them that no call chain from the steps' entry scripts names (a lower
         bound: the chain follows name tokens, so a common name such as `clear` links unrelated functions; engine
         callbacks such as _ready and _process count as not called by the bake)

Both are a report, no ceiling (the user, 2026-11-20, removed the file count's ratchet: "WTF is this limit? Remove it"): `--list`
prints the files that cost most (a name-token estimate, so it moves when a caller leaves the reach).
"""
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.shared import manifest  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

ROOT = store_paths.ROOT

ENGINE = {"_ready", "_process", "_physics_process", "_input", "_unhandled_input", "_unhandled_key_input", "_draw",
          "_notification", "_enter_tree", "_exit_tree", "_gui_input", "_shortcut_input"}
_FUNC = re.compile(r"^(\s*)(?:static\s+)?func\s+(\w+)")
_WORD = re.compile(r"\b[A-Za-z_]\w*\b")


def _functions(lines):
    """[[name, first line, end line)] of the top-level functions: a run ends at the next top-level statement."""
    found = []
    cur = None
    for i, line in enumerate(lines):
        m = _FUNC.match(line)
        if m and m.group(1) == "":
            if cur:
                cur[2] = i
            cur = [m.group(2), i, len(lines)]
            found.append(cur)
        elif cur and line and not line[0].isspace() and not line.startswith("#"):
            cur[2] = i
            cur = None
    out = []
    for name, a, b in found:
        while b > a + 1 and not lines[b - 1].strip():
            b -= 1
        out.append((name, a, b, "\n".join(lines[a:b])))
    return out


def census(root=ROOT):
    """(reached .gd files, {file: runtime-only lines}), from manifest.godot_reach() and the entries of GODOT_CODE."""
    reach = sorted(p for p in manifest.godot_reach() if p.endswith(".gd"))
    entries = {rel for scripts in manifest.GODOT_CODE.values() for rel in scripts}
    funcs = {}
    for path in reach:
        with open(os.path.join(root, path), encoding="utf-8", errors="replace") as handle:
            funcs[path] = _functions(handle.read().split("\n"))
    defs = {}
    for path, fs in funcs.items():
        for f in fs:
            defs.setdefault(f[0], []).append((path, f))
    seen = set()
    stack = [(p, f) for p in sorted(entries & set(funcs)) for f in funcs[p]]
    while stack:
        path, f = stack.pop()
        key = (path, f[0], f[1])
        if key in seen:
            continue
        seen.add(key)
        for word in set(_WORD.findall(re.sub(r"#.*", "", f[3]))):
            if word in defs and word not in ENGINE:
                stack += [pf for pf in defs[word] if (pf[0], pf[1][0], pf[1][1]) not in seen]
    only = {}
    for path, fs in funcs.items():
        n = sum(b - a for name, a, b, _ in fs if (path, name, a) not in seen)
        if n:
            only[path] = n
    return reach, only


def numbers():
    reach, only = census()
    # the reach's code (.gd, scenes, project.godot); the data files its scripts name (manifest._GD_DATA, review 2026-11-10 item 2) are
    # inputs held for staleness, no code that could carry runtime-only lines: not counted
    code = [rel for rel in manifest.godot_reach() if not rel.startswith("data/")]
    return {"files": len(code), "runtime_only_lines": sum(only.values())}


def main(argv):
    if "--list" in argv:
        _, only = census()
        for path, n in sorted(only.items(), key=lambda kv: -kv[1])[:40]:
            print(n, path)
    now = numbers()
    print(json.dumps(now))


if __name__ == "__main__":
    main(sys.argv[1:])
