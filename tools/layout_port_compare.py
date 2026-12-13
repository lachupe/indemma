"""The layout port's proof (FEAT.599): lay out the map in Python up to a boundary and compare the state with that boundary's dump
(FEAT.599, made by the Godot layout before 3l left it) field by field, exactly. Prints the report and the port's time; exit 0 where nothing differs."""
from __future__ import annotations

import argparse
import os
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.layout_py import boundary_dump, exact_compare, land_input, layout_load
from bake.layout_py.godot_values import read_json

NOT_LAYOUT = ("catalogue.source_path", "catalogue.bake_folder", "catalogue.load_ms", "rules.elapsed_ms", "overlay._resolved_for",
              "overlay._map_facts_stamp")
CACHES = ("catalogue.place_floors", "catalogue._derived", "overlay._resolved", "overlay._map_facts")


def props_of(store_file):
    from bake.props import pieces
    return pieces.load(store_file)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--map", required=True, help="the map seed folder")
    parser.add_argument("--people", required=True, help="the people step's record, as 3l reads it")
    parser.add_argument("--dump", required=True, help="the B3 dump")
    parser.add_argument("--props", default="", help="a piece store whose props pieces are the props layer")
    parser.add_argument("--props-path", default="", help="the props layer's name among the overlay's sources, as the dump's run named it")
    parser.add_argument("--mode", default="", help="a land step's mode (6e, 6w, 8s, 8): lay the map out on its land, as land_input reads it")
    parser.add_argument("--land", default="", help="the land step's in/ folder (MUME_WORLD_FINE of the dump's run)")
    parser.add_argument("--edges", default="", help="the edge table, where the run named one (--edges=)")
    parser.add_argument("--part", action="append", default=None)
    parser.add_argument("--ignore", action="append", default=[])
    parser.add_argument("--limit", type=int, default=40)
    a = parser.parse_args(argv)
    props = props_of(a.props) if a.props else None
    started = time.time()
    land = land_input.of_step(a.mode, a.land, a.edges or None) if a.mode else None
    state = layout_load.load(a.map, ROOT, read_json(a.people), props, a.props_path, land=land)
    took = time.time() - started
    dump = boundary_dump.load(a.dump)
    report = exact_compare.compare(dump.name, state, dump, NOT_LAYOUT + CACHES + tuple(a.ignore), a.part, a.limit)
    print(report)
    print("port: %.1f s" % took)
    return 0 if report.same else 1


if __name__ == "__main__":
    sys.exit(main())
