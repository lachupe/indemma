"""The cell facts as pieces (FEAT.586): the land stage's land folder read by bake/edge_land/land_cells.py, one piece of kind `land_cells.<stage>` (kind())
a world tile keyed `tx,ty` (stage `land` or `world`, the release stage of --tile-pieces, or `bake` for the tiers with no tile pieces,
bake/shared/tile_keep.py stage_name(): each stage writes its own kind), and land_cells.bin exported from the stage's pieces. The land is the folder's own
rasters (the planes stage's files, read in place); the steps after read the pieces (read_tiles()).

    run(folder, stage, store=None) -> world.json's `land_cells` spec
"""
from __future__ import annotations

from bake.edge_land import land_cells
from bake.shared.world_io import as_folder

KIND = "land_cells"


def kind(stage):
    return "%s.%s" % (KIND, stage)


def run(folder, stage, store=None, say=print):
    world = as_folder(folder)
    cells = land_cells.LandCells(world)
    tiles = put(stage, cells.tiles(), store, say)
    return land_cells.write(world, cells.box, tiles)


def put(stage, tiles, store, say):
    from bake.shared.dirty import Dirty
    d = Dirty(kind(stage), [], store=store)
    try:
        held = set(d.held(kind(stage)))
        for key, data in sorted(tiles.items()):
            d.put(kind(stage), key, data)
        for key in sorted(held - set(tiles)):
            d.remove(kind(stage), key)
        counts = d.done()
        out = dict(d.all_bytes(kind(stage)))
    finally:
        d.close()
    say("land_cells (%s): %d tiles, %d changed, %d removed" % (stage, len(out), counts.get("changed", 0), counts.get("removed", 0)))
    return out


def put_folder(folder, stage, store=None, say=print):
    world = as_folder(folder)
    cells = land_cells.LandCells(world)
    return put(stage, cells.tiles(), store, say)


def read_tiles(stage, pieces):
    """The stage's `land_cells` pieces `pieces` {"tx,ty": bytes} (d.all_bytes(kind(stage))), else NoLand."""
    if not pieces:
        raise land_cells.NoLand("no %s pieces (bake/edge_land/land_cells_step.py puts them)" % kind(stage))
    return dict(pieces)


def main(argv=None):
    import argparse
    parser = argparse.ArgumentParser(prog="python3 -m bake.edge_land.land_cells_step",
                                     description="Put land_cells.<stage> pieces into the store from a land folder (read only).")
    parser.add_argument("--land", required=True)
    parser.add_argument("--stage", required=True)
    parser.add_argument("--store", default=None)
    a = parser.parse_args(argv)
    from bake.shared import paths
    from bake.shared.store import Store
    store = Store(a.store or paths.bake_store())
    try:
        put_folder(a.land, a.stage, store)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
