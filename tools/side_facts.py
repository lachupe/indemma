#!/usr/bin/env python3
"""Side facts CLI: python3 tools/side_facts.py [--map=MAP] [--readings=DIR] [--out=FILE] [--rooms=ID,ID,...]

The logic is bake/side_plan/side_facts.py (the bake imports that); this file is the command line only."""
import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402
from bake.side_plan.side_facts import facts_for_map  # noqa: E402


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--map", default=store_paths.map_path())
    ap.add_argument("--readings", default=None)
    ap.add_argument("--out", default=None)
    ap.add_argument("--rooms", default="")
    a = ap.parse_args(argv)
    facts, counts = facts_for_map(a.map, a.readings)
    for k, v in sorted(counts.items()):
        print("%-48s %d" % (k, v))
    for rid in [x for x in a.rooms.split(",") if x]:
        for letter, f in sorted(facts.get(rid, {}).items()):
            print("%s %s %s %.1f %d %s/%s (%s): %s" % (rid, letter, f["way"], f["height"], f["angle"], f["source"], f["kind"],
                                                     f["height_why"], f["sentence"][:110]))
        if rid not in facts:
            print("%s: no side fact" % rid)
    if a.out:
        with open(a.out, "w") as fh:
            json.dump({"schema": 1, "generated_by": "tools/side_facts.py", "counts": dict(counts), "rooms": facts}, fh, indent=0,
                      sort_keys=True)
        print("-> " + a.out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
