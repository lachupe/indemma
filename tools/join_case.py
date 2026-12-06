#!/usr/bin/env python3
"""The planes join run on a join case, and the proof that two runs of it give the same bytes.

    python3 tools/join_case.py CASE OUT             # the join on a copy of CASE in the new folder OUT
    python3 tools/join_case.py CASE OUT --twice     # two runs, each in its own process, into OUT/1 and OUT/2; exit 1 when a file differs

A join case is a world folder as the join finds it (tools/join_crop.py cuts one to a block) and, when there, `join_args.pkl`: a dict
of join_tiles()'s arguments that live in the stage's memory (waded, descs, rooms_seen, reaches_before, door_list, inputs, falls,
held_faces, map_path). Without that file the join runs on the folder alone: the doors world.json lists, every reach an old one, no
surface inputs (the closed sides' banks, the falls' cliffs and the doorways' walks are then skipped by join_tiles() itself), no
held faces, no room words. No store: every object of every pass is computed."""
from __future__ import annotations

import argparse
import hashlib
import os
import pickle
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(HERE), HERE]

ARGS_FILE = "join_args.pkl"


def arguments(case, folder):
    """join_tiles()'s arguments of a case: its join_args.pkl, else the folder's own (module doc)."""
    path = os.path.join(case, ARGS_FILE)
    if os.path.exists(path):
        with open(path, "rb") as handle:
            return pickle.load(handle)
    water = folder.load("water.json")
    return {"waded": set(water.get("waded") or ()), "descs": {}, "rooms_seen": {}, "reaches_before": len(water["reaches"]),
            "door_list": list((folder.load("world.json").get("doors") or {}).get("list") or ()), "inputs": None, "falls": (),
            "held_faces": (), "map_path": None}


def run(case, out):
    """The join on a copy of `case` in the new folder `out`; returns {file: sha256} of what the folder holds after it."""
    if os.path.exists(out):
        raise ValueError("%s exists" % out)
    shutil.copytree(case, out, ignore=shutil.ignore_patterns(ARGS_FILE))
    scratch = out + ".scratch"
    os.makedirs(scratch)
    os.environ["PF_OUT"] = scratch
    try:
        import planes_join
        from bake import planes_faces as pf, surface_bake as sb
        from bake.world_io import WorldFolder
        folder = WorldFolder(out, held=True)
        a = arguments(case, folder)
        planes_join.join_tiles(pf, sb, folder, a["waded"], a["descs"], a["rooms_seen"], a["reaches_before"], a["door_list"], a["inputs"],
                               falls=a["falls"], map_path=a["map_path"], held_faces=a["held_faces"])
        folder.flush()
    finally:
        shutil.rmtree(scratch, ignore_errors=True)
    return sums(out)


def sums(folder):
    out = {}
    for name in sorted(os.listdir(folder)):
        with open(os.path.join(folder, name), "rb") as handle:
            out[name] = hashlib.sha256(handle.read()).hexdigest()
    return out


def twice(case, out):
    """Two runs of the join on `case`, each in a process of its own, into out/1 and out/2: the names of the files that differ."""
    os.makedirs(out)
    for n in ("1", "2"):
        subprocess.run([sys.executable, os.path.abspath(__file__), case, os.path.join(out, n)], check=True)
    first, second = sums(os.path.join(out, "1")), sums(os.path.join(out, "2"))
    return sorted(name for name in set(first) | set(second) if first.get(name) != second.get(name)), first


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("case")
    parser.add_argument("out")
    parser.add_argument("--twice", action="store_true")
    args = parser.parse_args(argv)
    if not args.twice:
        run(args.case, args.out)
        return 0
    differ, first = twice(args.case, args.out)
    print("join case: two runs, %d files, %s" % (len(first), "byte-equal" if not differ else "DIFFER: " + ", ".join(differ)))
    return 1 if differ else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
