from __future__ import annotations

import argparse
import os
import sys

from bake.cave_shell import shell_members
from bake.coarse_plan import coarse_bodies
from bake.edge_land import answered_edges
from bake.land import side_ground
from bake.shared import game_rows, hand_layer_files, paths, world_io
from bake.shared.store import Store
from bake.side_pieces import rock_sides, side_compose, side_pieces
from bake.sockets import gem_fronts

PLANES = ("code", "ctx", "ledge", "order", "plane", "room", "room_planes.solve", "room_planes.solve.code", "tile", "tile_in",
          "join_sheet.code", "join_sheet.sheet", "join_window.code", "join_window.window") + tuple(
    "join.%s%s" % (part, end) for part in ("banks", "decks_banks", "mouths", "ways") for end in ("", ".code"))
RETIRED = ("way_side", "land_snapshot", "ledge_course", "planes.land.join.ways", "planes.land.join.ways.code", "planes.land.order") + tuple("planes.world." + part for part in PLANES) + tuple(
    "%s%s%s" % (kind, stage, end) for kind in ("land_cells", "side_bank") for stage in ("", ".world") for end in ("", ".code"))


def run(map_path, out, say=print):
    store = Store(paths.bake_store())
    try:
        ground, marks = side_ground.read(store.reader())
        table = answered_edges.load_answered()
        gem_fronts.apply(table["edges"], gem_fronts.hand_fronts(map_path))
        reader = store.reader()
        cave = shell_members.record_of(reader)
        facts = {record["id"]: record for record in reader.all("room_fact").values()}
        rock = rock_sides.settle(table, {str(rid) for name in ("rooms", "isles") for rid in cave.get(name) or ()}, side_pieces.told_of(table, facts, cave.get("hewn_kept") or ()))
        marked = coarse_bodies.lay_marks(table["edges"], marks)
        path = os.path.join(out, world_io.EDGES)
        coarse_bodies.write_marked(table, path)
        game_rows.write(path)
        report = side_compose.write_plan(map_path, table, ground, hand_layer_files.OVERLAYS, out)
        with open(path, "rb") as handle:
            world_io.put_files(store, {world_io.EDGES: handle.read()}, "world")
        with store.tx() as tx:
            retired = tx.retire(RETIRED)
    finally:
        store.close()
    say("answered sides: %d edges, %d of them under a coarse body, %d between a cave's rock and a built wall; %s" % (len(table["edges"]), marked, rock, report.splitlines()[2]))
    if retired:
        say("answered sides: %d pieces of kinds no step writes any more taken out of the store" % retired)
    return report


def main(argv=None):
    parser = argparse.ArgumentParser(description="Release step 7: the edge table with the land's answers, and the side plan on it.")
    parser.add_argument("--map", required=True)
    parser.add_argument("--out", required=True)
    args = parser.parse_args(argv)
    run(args.map, args.out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
