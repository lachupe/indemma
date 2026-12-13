"""Proof of the paths and water layers: lay B6's state out with the port and compare it with the B8 dump, exactly.

    python3 -m bake.layout_py.prove_paths DUMPS_FOLDER [--limit=N]

The fields compared are all of B8's. The ignored ones are caches the Godot run fills as its questions are asked (the overlay's resolved
looks and map facts with their stamp, the catalogue's room words and sky rule, the layout's holes per frame): they hold no layout and
the port asks no cache."""
from __future__ import annotations

import sys
import time

from bake.layout_py import boundary_dump, exact_compare, path_rules, water_flow

CACHES = ("overlay._resolved", "overlay._map_facts", "overlay._map_facts_stamp", "catalogue._derived.room_words", "catalogue._derived.sky",
          "layout.claimed.holes")


def lay(state):
    found = path_rules.find_all(state.layout, state.catalogue, state.overlay)
    made, flows = water_flow.lay_water(state.catalogue, state.overlay, state.layout)
    return found, {"paces": made, "flows": flows}


def main(argv=None):
    import argparse
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("dumps")
    parser.add_argument("--limit", type=int, default=40)
    a = parser.parse_args(argv)
    started = time.time()
    start = boundary_dump.load(boundary_dump.path_of(a.dumps, "B6"))
    goal = boundary_dump.load(boundary_dump.path_of(a.dumps, "B8"))
    print("loaded in %.1f s" % (time.time() - started), flush=True)
    started = time.time()
    found, extra = lay(start)
    print("laid in %.1f s: %d paths" % (time.time() - started, len(found)), flush=True)
    start.parts["extra"] = extra
    started = time.time()
    report = exact_compare.compare("B8", start, goal, ignore=CACHES, limit=a.limit)
    print(report)
    print("compared in %.1f s" % (time.time() - started))
    return 0 if report.same else 1


if __name__ == "__main__":
    sys.exit(main())
