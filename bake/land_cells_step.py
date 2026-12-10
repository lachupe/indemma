"""The cell facts as pieces (FEAT.586): the land stage's land folder read by bake/land_cells.py, one piece of kind `land_cells` a world
tile keyed `<stage>:tx,ty` (stage `land` or `world`, the release stage of --tile-pieces; one store holds both lands), and land_cells.bin
exported from the stage's pieces. Without a stage (the baseline and quick tiers) the tiles go to the file as they are read.

    run(folder, stage=None, store=None) -> world.json's `land_cells` spec
"""
from __future__ import annotations

from bake import land_cells
from bake.world_io import as_folder

NAME = "land_cells"
KIND = "land_cells"


def run(folder, stage=None, store=None, say=print):
    world = as_folder(folder)
    cells = land_cells.LandCells(world)
    tiles = cells.tiles()
    if stage:
        tiles = put(stage, tiles, store, say)
    return land_cells.write(world, cells.box, tiles)


def put(stage, tiles, store, say):
    from bake.dirty import Dirty
    prefix = stage + ":"
    d = Dirty(NAME, [], store=store)
    try:
        held = {key for key in d.held(KIND) if key.startswith(prefix)}
        for key, data in sorted(tiles.items()):
            d.put(KIND, prefix + key, data)
        for key in sorted(held - {prefix + key for key in tiles}):
            d.remove(KIND, key)
        counts = d.done()
        out = {key[len(prefix):]: data for key, data in d.all_bytes(KIND).items() if key.startswith(prefix)}
    finally:
        d.close()
    say("land_cells (%s): %d tiles, %d changed, %d removed" % (stage, len(out), counts.get("changed", 0), counts.get("removed", 0)))
    return out
