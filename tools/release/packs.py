#!/usr/bin/env python3
"""Which release pack each shipped file belongs to (FEAT.418), from tools/release/packs.json.

    python3 tools/release/packs.py list            # per pack: tracked files, store packs, raw bytes
    python3 tools/release/packs.py which PATH...   # the pack of each path ("never" when no release ships it)
    python3 tools/release/packs.py check           # the rules; exit 1 with one line per problem

A tracked file goes to: nothing when `never` names it (unless `code_keeps` does); else the one pack whose `owns`
names it (two is an error); else the pack whose store folder holds it; else `code`. A store pack's files go to the
pack that names the store pack. The rules (check): every store pack of data/store.json is named by exactly one pack;
every `owns`/`except` glob matches a tracked file; no non-code pack owns a script; no script preloads a path a
non-code pack owns (the packs load after the code, so a preload of theirs would not resolve at a script's load).
"""
import json
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))  # the project
from bake.shared import paths as store_paths  # noqa: E402

ROOT = store_paths.ROOT
CODE = "code"
NEVER = "never"
SCRIPT_SUFFIXES = (".gd", ".cs")
PRELOAD = re.compile(r'preload\(\s*"res://([^"]+)"\s*\)')


def glob_regex(pattern):
    """A path glob: `**/` any folders (none too), `**` anything, `*` and `?` within one name."""
    out = ""
    i = 0
    while i < len(pattern):
        if pattern.startswith("**/", i):
            out += "(?:.*/)?"
            i += 3
        elif pattern.startswith("**", i):
            out += ".*"
            i += 2
        elif pattern[i] == "*":
            out += "[^/]*"
            i += 1
        elif pattern[i] == "?":
            out += "[^/]"
            i += 1
        else:
            out += re.escape(pattern[i])
            i += 1
    return re.compile(out + r"\Z")


class Globs:
    def __init__(self, patterns):
        self.patterns = list(patterns)
        self.regexes = [glob_regex(p) for p in self.patterns]

    def match(self, path):
        return any(r.match(path) for r in self.regexes)

    def unmatched(self, paths):
        """The patterns that match none of the paths."""
        return [p for p, r in zip(self.patterns, self.regexes) if not any(r.match(x) for x in paths)]


class Packs:
    def __init__(self, definitions, store_packs):
        self.definitions = definitions
        self.store_packs = store_packs
        self.never = Globs(definitions.get("never", []))
        self.code_keeps = Globs(definitions.get("code_keeps", []))
        self.packs = {p["name"]: p for p in definitions["packs"]}
        self.owns = {n: Globs(p.get("owns", [])) for n, p in self.packs.items()}
        self.excepts = {n: Globs(p.get("except", [])) for n, p in self.packs.items()}
        self.store_owner = {}
        for name, pack in self.packs.items():
            for store_name in pack.get("store", []):
                self.store_owner.setdefault(store_name, []).append(name)
        self.folders = sorted(((store_packs[s]["folder"].rstrip("/") + "/", owners[0])
                               for s, owners in self.store_owner.items() if s in store_packs),
                              key=lambda item: -len(item[0]))

    def owners(self, path):
        """Every pack whose own globs name the path (more than one is a definition error)."""
        return [n for n in self.packs if self.owns[n].match(path) and not self.excepts[n].match(path)]

    def which(self, path):
        if self.never.match(path) and not self.code_keeps.match(path):
            return NEVER
        named = self.owners(path)
        if named:
            return named[0]
        for folder, owner in self.folders:
            if path.startswith(folder):
                return owner
        return CODE


def load(root=ROOT):
    with open(os.path.join(root, "tools/release/packs.json")) as handle:
        definitions = json.load(handle)
    with open(os.path.join(root, "data/store.json")) as handle:
        store_packs = json.load(handle)["packs"]
    return Packs(definitions, store_packs)


def tracked(root=ROOT):
    out = subprocess.run(["git", "ls-files", "-z"], cwd=root, check=True, capture_output=True).stdout
    return [p for p in out.decode().split("\0") if p]


def problems(packs, files, read=None):
    """Every broken rule, one line each; `read(path)` gives a tracked script's text (the preload rule)."""
    out = []
    for store_name in packs.store_packs:
        owners = packs.store_owner.get(store_name, [])
        if len(owners) != 1:
            out.append(f"store pack {store_name}: named by {len(owners)} packs ({', '.join(owners) or 'none'}), not one")
    for store_name in packs.store_owner:
        if store_name not in packs.store_packs:
            out.append(f"store pack {store_name}: named in packs.json but not in data/store.json")
    if CODE not in packs.packs:
        out.append("no code pack")
    else:
        accepts = packs.packs[CODE].get("accepts", {})
        for must in ("world", "playdata"):
            if must not in accepts:
                out.append(f"code.accepts does not name {must}")
        for name, formats in accepts.items():
            if name not in packs.packs:
                out.append(f"code.accepts names {name}, which is no pack")
            elif packs.packs[name].get("format") not in formats:
                out.append(f"code.accepts {name} {formats} does not hold its format {packs.packs[name].get('format')}")
    for name, pack in packs.packs.items():
        if not isinstance(pack.get("format"), int):
            out.append(f"pack {name}: no integer format")
        owned = [f for f in files if packs.owns[name].match(f)]
        for pattern in packs.owns[name].unmatched(files):
            out.append(f"pack {name}: owns {pattern} matches no tracked file")
        for pattern in packs.excepts[name].unmatched(owned):
            out.append(f"pack {name}: except {pattern} matches none of its files")
    for pattern in packs.code_keeps.unmatched(files):
        out.append(f"code_keeps {pattern} matches no tracked file")
    for path in files:
        named = packs.owners(path)
        if len(named) > 1 and packs.which(path) != NEVER:
            out.append(f"{path}: owned by {', '.join(named)}")
        pack = packs.which(path)
        if pack not in (CODE, NEVER) and path.endswith(SCRIPT_SUFFIXES):
            out.append(f"{path}: a script in pack {pack} (non-code packs hold no scripts)")
        if read is not None and path.endswith(".gd") and packs.which(path) == CODE:
            for target in PRELOAD.findall(read(path)):
                owner = packs.which(target)
                if owner not in (CODE, NEVER):
                    out.append(f"{path}: preloads res://{target} of pack {owner} (load it where it is used)")
    return out


def read_file(path):
    with open(os.path.join(ROOT, path), errors="replace") as handle:
        return handle.read()


def main(argv):
    if not argv or argv[0] not in ("list", "which", "check"):
        print(__doc__.strip())
        return 2
    packs = load()
    files = tracked()
    if argv[0] == "which":
        for path in argv[1:]:
            print(f"{packs.which(path.removeprefix('res://'))}\t{path}")
        return 0
    if argv[0] == "check":
        found = problems(packs, files, read_file)
        for line in found:
            print(line)
        print(f"release packs: {len(found)} problem(s), {len(files)} tracked files, {len(packs.packs)} packs")
        return 1 if found else 0
    count = {}
    size = {}
    for path in files:
        pack = packs.which(path)
        count[pack] = count.get(pack, 0) + 1
        full = os.path.join(ROOT, path)
        size[pack] = size.get(pack, 0) + (os.path.getsize(full) if os.path.isfile(full) else 0)
    print(f"{'pack':18} {'tracked':>8} {'MB':>8}  store packs (raw MB)")
    for name, pack in list(packs.packs.items()) + [(NEVER, {})]:
        stores = ", ".join(f"{s} {packs.store_packs[s]['bytes'] / 1e6:.0f}" for s in pack.get("store", [])
                           if s in packs.store_packs)
        extra = "; extra: " + ", ".join(pack["extra"]) if pack.get("extra") else ""
        print(f"{name:18} {count.get(name, 0):8} {size.get(name, 0) / 1e6:8.1f}  {stores}{extra}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
