"""The support surface (FIX.792): what a thing laid by the bake stands on. One rule: the drawn land (side_pieces.Ground: height_fine.bin with
its water and cuts), and nothing else.

No floor is a ground of its own. A room's floor number is no ground: a land room has a `floor` in heights.json although the land holds it, and
courses laid at such numbers hung over fallen land (45,000 side pieces on 2,671 sides, storage/rootcause-2026-12-02/findings/floating-TICKET.md).
A built or dug floor (a surface.json plate of kind built, floor) the planes stage holds IN the land over its own outline (surface_plates.plate_sd():
a built footprint wanders in from its rect), so the land is that floor; read as its rect's level it stood pieces under the land past the outline
(21813|119475). A deck or a bridge is drawn as a strip along its way (plate_sd(): BRIDGE_HALF across) and its way keeps every piece off it
(side_pieces.bridges_of(), T9); read as its cell's level it stood 1,052 stones, reeds and thickets up to 5 over the river's banks beside it.
Everything the bake stands on the ground reads of_folder(); a level as a free number is not a ground.

The rule over a bake's files (nothing hangs) is tools/pieces_hang.py's: python3 -m tools.pieces_hang --world=DIR.
"""
from __future__ import annotations

import os


def of_folder(world_dir):
    """The support of a bake folder: its drawn land (world.json, height_fine.bin, cuts.bin, water_sheet.bin)."""
    from bake.side_pieces import side_pieces as sp
    return sp.ground_of(os.path.join(world_dir, "world.json"), os.path.join(world_dir, "height_fine.bin"))


STACK_GAP = 0.15            # a piece stands on the one under it when its base is no more than this over that one's top
SLACK = 0.05                # the most a piece's base stands over what holds it (piece_footing.FLOAT, T1)
