"""The cell facts as pieces (FEAT.586): the land stage's land folder read by bake/edge_land/land_cells.py, one piece of kind `land_cells` a world
tile keyed `<stage>:tx,ty` (stage `land` or `world`, the release stage of --tile-pieces, or `bake` for the tiers with no tile pieces,
bake/shared/tile_keep.py stage_name(); one store holds them all), and land_cells.bin exported from the stage's pieces. The land is the folder's own
rasters (the planes stage's files, read in place); the steps after read the pieces (tiles_of()).

    run(folder, stage, store=None) -> world.json's `land_cells` spec
"""
from __future__ import annotations

from bake.edge_land import land_cells
from bake.shared.world_io import as_folder

NAME = "land_cells"
KIND = "land_cells"


def run(folder, stage, store=None, say=print):
    world = as_folder(folder)
    cells = land_cells.LandCells(world)
    tiles = put(stage, cells.tiles(), store, say)
    return land_cells.write(world, cells.box, tiles)


def put(stage, tiles, store, say):
    from bake.shared.dirty import Dirty
    prefix = stage + ":"
    d = Dirty(NAME, [], store=store)
    try:
        held = {key for key in d.held(KIND) if key.startswith(prefix)}
        for key, data in sorted(tiles.items()):
            d.put(KIND, prefix + key, data)
        for key in sorted(held - {prefix + key for key in tiles}):
            d.remove(KIND, key)
        counts = d.done()
        out = tiles_of(stage, d.all_bytes(KIND))
    finally:
        d.close()
    say("land_cells (%s): %d tiles, %d changed, %d removed" % (stage, len(out), counts.get("changed", 0), counts.get("removed", 0)))
    return out


def tiles_of(stage, pieces):
    """{"tx,ty": bytes} of the stage's `land_cells` pieces `pieces` {key: bytes}."""
    prefix = stage + ":"
    return {key[len(prefix):]: data for key, data in pieces.items() if key.startswith(prefix)}


def read_tiles(stage, pieces):
    """tiles_of() of a stage that holds some, else NoLand."""
    found = tiles_of(stage, pieces)
    if not found:
        raise land_cells.NoLand("no %s pieces of stage %s (bake/edge_land/land_cells_step.py puts them)" % (KIND, stage))
    return found
