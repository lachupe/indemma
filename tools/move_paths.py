#!/usr/bin/env python3
"""ARCH.22b: move files and rewrite every mention of their old path, from a kept map.

    tools/move_paths.py [--map tools/moved_paths.json] [--dry-run] [--root DIR] [--all]

The map is {old path: new path} (project-relative, forward slashes). For each entry the script `git mv`s the .gd and its .gd.uid
together, and rewrites the old path in every tracked text file: `res://` preloads, plain paths, `path::function` entries of
data/art/procedural_standins.json, the allowlists, tests/architecture_layers.txt, python tests and current docs. Not rewritten:
CHANGELOG.md, docs/history/ (dated records), data/world/manifest.json (the restamp writes it), the map itself. A path matches
only as a whole (not inside a longer name). Re-run it on a late branch with the same map to bring that branch along; a mention
already rewritten is not found again. `--dry-run` moves and writes nothing and prints the mentions per file.
It rewrites only the files the branch changed since it left origin/main (committed, modified or new): main's own files keep
the old mentions the split left on purpose (the bake inputs under data/, whose sums would move). `--all` rewrites the
whole tree (the split itself).
"""
import argparse
import json
import os
import re
import subprocess
import sys

SKIP_FILES = {"CHANGELOG.md", "data/world/manifest.json", "tools/moved_paths.json"}
SKIP_PREFIXES = ("docs/history/",)


def tracked(root):
    out = subprocess.run(["git", "-C", root, "ls-files", "-z"], check=True, capture_output=True).stdout
    return [p for p in out.decode("utf-8").split("\0") if p]


def pattern(mapping):
    """One regex over all old paths, longest first; a path is whole when no name character or slash-name continues it."""
    olds = sorted(mapping, key=len, reverse=True)
    return re.compile(r"(?<![\w.-])(?<![\w-]/)(" + "|".join(re.escape(o) for o in olds) + r")(?![\w-])") if olds else None


def flatten(mapping):
    """Every old path mapped to the final path it moved to."""
    flat = {}
    for old in mapping:
        path, seen = mapping[old], {old}
        while path in mapping:
            if path in seen:
                raise ValueError("move path cycle at %s" % old)
            seen.add(path)
            path = mapping[path]
        flat[old] = path
    return flat


def rewrite_text(text, mapping, rx=None):
    """(new text, mentions replaced)."""
    mapping = flatten(mapping)
    rx = rx or pattern(mapping)
    if rx is None:
        return text, 0
    return rx.subn(lambda m: mapping[m.group(1)], text)


def branch_files(root, base="origin/main"):
    """The files this branch changed since it left `base` (committed, modified or new); None without such a base."""
    fork = subprocess.run(["git", "-C", root, "merge-base", base, "HEAD"], capture_output=True, text=True)
    if fork.returncode != 0:
        return None
    names = subprocess.run(["git", "-C", root, "diff", "--name-only", "-z", fork.stdout.strip()],
                           check=True, capture_output=True).stdout
    names += subprocess.run(["git", "-C", root, "ls-files", "--others", "--exclude-standard", "-z"],
                            check=True, capture_output=True).stdout
    return {p for p in names.decode("utf-8").split("\0") if p}


def plan(root, mapping, only=None):
    """({tracked text file: mentions}, [(old, new)] to git mv with the .uid beside each); `only` limits the rewrites."""
    mapping = flatten(mapping)
    rx = pattern(mapping)
    counts = {}
    for rel in tracked(root):
        if only is not None and rel not in only:
            continue
        if rel in SKIP_FILES or rel.startswith(SKIP_PREFIXES) or rx is None:
            continue
        full = os.path.join(root, rel)
        if os.path.islink(full) or not os.path.isfile(full):
            continue
        try:
            with open(full, encoding="utf-8") as handle:
                text = handle.read()
        except (UnicodeDecodeError, OSError):
            continue
        n = len(rx.findall(text))
        if n:
            counts[rel] = n
    moves = []
    for old, new in sorted(mapping.items()):
        if not os.path.exists(os.path.join(root, old)):
            continue
        moves.append((old, new))
        if os.path.exists(os.path.join(root, old + ".uid")):
            moves.append((old + ".uid", new + ".uid"))
    return counts, moves


def apply(root, mapping, only=None):
    mapping = flatten(mapping)
    counts, moves = plan(root, mapping, only)
    rx = pattern(mapping)
    for rel in counts:
        full = os.path.join(root, rel)
        with open(full, encoding="utf-8") as handle:
            text = handle.read()
        with open(full, "w", encoding="utf-8", newline="") as handle:
            handle.write(rewrite_text(text, mapping, rx)[0])
    for old, new in moves:
        os.makedirs(os.path.dirname(os.path.join(root, new)) or root, exist_ok=True)
        subprocess.run(["git", "-C", root, "mv", old, new], check=True)
    return counts, moves


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--map", default=None)
    ap.add_argument("--root", default=os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--all", action="store_true", help="rewrite the whole tree, not only the branch's own files")
    args = ap.parse_args(argv)
    only = None if args.all else branch_files(args.root)
    if only is None and not args.all:
        sys.exit("no origin/main to measure the branch against: fetch it, or pass --all to rewrite the whole tree")
    map_path = args.map or os.path.join(args.root, "tools", "moved_paths.json")
    with open(map_path, encoding="utf-8") as handle:
        mapping = json.load(handle)
    flat = flatten(mapping)
    gone = [(old, new) for old, new in mapping.items()
            if not os.path.exists(os.path.join(args.root, old)) and not os.path.exists(os.path.join(args.root, new))]
    if gone and not args.dry_run:
        old, new = gone[0]
        sys.exit(f"{old}: neither it nor {new} exists")
    for old, new in gone:
        print(f"skip {old}: neither it nor {new} exists")
    counts, moves = (plan if args.dry_run else apply)(args.root, flat, only)
    if not args.dry_run and flat != mapping:
        with open(map_path, "w", encoding="utf-8") as handle:
            handle.write(json.dumps(flat, indent=1) + "\n")
    for rel, n in sorted(counts.items()):
        print(f"{n:5d}  {rel}")
    print(f"{'would move' if args.dry_run else 'moved'} {len(moves)} files; {sum(counts.values())} mentions in {len(counts)} files")


if __name__ == "__main__":
    main(sys.argv[1:])
