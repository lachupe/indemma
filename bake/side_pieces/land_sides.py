"""What the land takes from step 5's own side plan (side_land.taken_of()), asked in a process of its own (step_record.asked()): a change of the side
plan's code that leaves the answer as it was leaves the land asleep (BAKE.170). The plan is composed on the edge table the land is laid by, with
the ground and the coarse marks of the store (bake/land/side_ground.py), which the land step puts before it asks."""
from __future__ import annotations

import argparse
import sys

from bake.coarse_plan import coarse_bodies
from bake.edges import edge_pieces
from bake.land import side_ground
from bake.shared import hand_layer_files, paths
from bake.shared.store import Store
from bake.side_pieces import side_compose, side_land
from bake.sockets import gem_fronts


def answer(map_path, ground, marks, path):
    table = edge_pieces.load_table()
    table = dict(table, edges=gem_fronts.own(table["edges"]))
    gem_fronts.apply(table["edges"], gem_fronts.hand_fronts(map_path))
    coarse_bodies.lay_marks(table["edges"], marks)
    result = side_compose.planned(map_path, table, ground, hand_layer_files.OVERLAYS)
    side_land.write_taken(path, result["sides"])
    return side_compose.report_text(result, table["edges"])


def run(path, map_path, say=print):
    store = Store(paths.bake_store())
    try:
        ground, marks = side_ground.read(store.reader())
    finally:
        store.close()
    report = answer(map_path, ground, marks, path)
    say("  side compose: %s" % report.splitlines()[2])
    return report


def main(argv=None):
    parser = argparse.ArgumentParser(description="What the land takes from its side plan (release step 5's question).")
    parser.add_argument("answer")
    parser.add_argument("map")
    args = parser.parse_args(argv)
    run(args.answer, args.map)
    return 0


if __name__ == "__main__":
    sys.exit(main())
