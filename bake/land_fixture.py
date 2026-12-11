"""A land folder made up for a test or a smoke (FEAT.586): the rasters a land stage writes, and its land_cells.bin and side_banks.json
written by the steps themselves (bake/edge_land/land_cells_step.py, bake/edge_land/side_banks.py).

    python3 -c "from bake import land_fixture; land_fixture.main([CELLS_JSON, FOLDER])"
"""
from __future__ import annotations

import json
import os
import tempfile
import zlib

import numpy as np

from bake.shared.fineio import write_fine
from bake.shared.grid import FINE as PER

TEXELS = 2


STAGE = "fixture"


def quiet(*_):
    return None


def write_land(folder, box, heights=None, water=None, banks=None, beside=None, store=None, stage=STAGE):
    """A land folder over `box` (west, east, south, north): `heights` {(x, y): fine height of the whole cell}, `water` {(x, y): the
    blue of each of its texels, a list of TEXELS * TEXELS or one value}, `banks` surface.json's borders.banks; its land_cells.bin
    and side_banks.json (with `beside` {room: [rooms beside each side]}) written by bake/edge_land/land_cells_step.py and bake/edge_land/side_banks.py, as
    the planes stage writes them; their pieces of `stage` are put in `store` (a throwaway store without one)."""
    from bake.edge_land import land_cells_step, side_banks
    from bake.shared.dirty import Dirty
    from bake.shared.store import Store
    from bake.shared.world_io import as_folder
    west, east, south, north = box
    wide, deep = east - west + 1, north - south + 1
    os.makedirs(folder, exist_ok=True)
    fine = np.zeros((deep * PER, wide * PER), np.float32)
    classes = np.zeros((deep * TEXELS, wide * TEXELS, 4), np.uint8)
    for (x, y), h in (heights or {}).items():
        fine[(north - y) * PER:(north - y + 1) * PER, (x - west) * PER:(x - west + 1) * PER] = h
    for (x, y), blue in (water or {}).items():
        blues = blue if isinstance(blue, (list, tuple)) else [blue] * (TEXELS * TEXELS)
        for n, b in enumerate(blues):
            classes[(north - y) * TEXELS + n // TEXELS, (x - west) * TEXELS + n % TEXELS, 2] = b
    codec, _, _ = write_fine(os.path.join(folder, "height_fine.bin"), fine, level=3)
    with open(os.path.join(folder, "classes.bin"), "wb") as handle:
        handle.write(zlib.compress(classes.tobytes()))
    with open(os.path.join(folder, "surface.json"), "w") as handle:
        json.dump({"borders": {"banks": banks or {}}}, handle)
    meta = {"schema": 1, "box": {"west": west, "east": east, "south": south, "north": north},
            "height_fine": {"file": "height_fine.bin", "width": wide * PER, "height": deep * PER, "codec": codec, "points_per_cell": PER},
            "classes": {"file": "classes.bin", "width": wide * TEXELS, "height": deep * TEXELS},
            "surface": {"document": "surface.json"}}
    with open(os.path.join(folder, "world.json"), "w") as handle:
        json.dump(meta, handle)
    with tempfile.TemporaryDirectory() as scratch:
        held = store if store is not None else Store(os.path.join(scratch, "pieces.sqlite"))
        try:
            meta["land_cells"] = land_cells_step.run(folder, stage, held, say=quiet)
            with open(os.path.join(folder, "world.json"), "w") as handle:
                json.dump(meta, handle)
            d = Dirty(side_banks.NAME, side_banks.INPUTS, store=held)
            side_banks.write(as_folder(folder), side_banks.put(stage, side_banks.table(banks or {}, beside or {}), d, quiet))
        finally:
            if store is None:
                held.close()
    return folder


def main(argv):
    """`cells.json` {"box": [west, east, south, north], "rows": [[height of each cell, west to east], north to south], "sea": [[x, y]]} as
    a land folder `folder` with its land_cells.bin (bake/edge_land/land_cells_step.py): a smoke's sampled land given the game's cell facts."""
    source, folder = argv
    with open(source) as handle:
        given = json.load(handle)
    west, east, south, north = given["box"]
    heights = {(west + i, north - j): float(h) for j, row in enumerate(given["rows"]) for i, h in enumerate(row)}
    write_land(folder, (west, east, south, north), heights=heights, water={(int(x), int(y)): 255 for x, y in given.get("sea", [])})
    return 0
