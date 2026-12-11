#!/usr/bin/env python3
from __future__ import annotations

import argparse
import collections
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import key_reach  # noqa: E402


def graph_of(tree, files):
    return {rel: sorted({m.rel for m in (tree.module(n) for n in module.file_imports + [module.parent]) if m is not None and m.rel in files and m.rel != rel})
            for rel, module in files.items()}


def reach_of(graph, start):
    seen = set()
    stack = [start]
    while stack:
        rel = stack.pop()
        if rel not in seen:
            seen.add(rel)
            stack.extend(graph[rel])
    return seen


def main(argv=None):
    parser = argparse.ArgumentParser(description="The files in each bake step's code key today (bake/shared/manifest.py's import graph, read by ast): "
                                     "per row, their union, how many steps hold a file, and the largest ring of files importing each other.")
    parser.add_argument("--root", default=key_reach.PROJECT)
    parser.add_argument("--ring", action="store_true", help="list the ring's files")
    args = parser.parse_args(argv)
    rows = key_reach.rows_of(key_reach.PROJECT)
    tree = key_reach.Tree(args.root)
    groups = collections.OrderedDict()
    for step, row in rows.items():
        groups.setdefault(row, []).append(step)
    held = collections.Counter()
    print("| row (entry) | steps | files |")
    print("|---|---|---|")
    for row, steps in groups.items():
        files = tree.row_files(row)
        for rel in files:
            held[rel] += len(steps)
        print("| %s | %s | %d |" % (", ".join(row[0]), ", ".join(steps), len(files)))
    universe = tree.universe(rows)
    graph = graph_of(tree, universe)
    ring = max(key_reach.components(sorted(graph), graph.__getitem__), key=len)
    print("union: %d files; largest ring: %d files, each reaching %d files" % (len(universe), len(ring), len(reach_of(graph, ring[0]))))
    spread = collections.Counter(held.values())
    print("files by how many of the %d names hold them: %s" % (len(rows), ", ".join("%d: %d" % kv for kv in sorted(spread.items()))))
    if args.ring:
        for rel in sorted(ring):
            print("  %s (imports %d of the ring)" % (rel, sum(1 for other in graph[rel] if other in ring)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
