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


def of_folder(world_dir):
    """The support of a bake folder (a path or a WorldFolder): its drawn land (world.json, height_fine.bin, cuts.bin, water_sheet.bin)."""
    from bake.side_pieces import side_pieces as sp
    return sp.ground_of(world_dir)


STACK_GAP = 0.15
SLACK = 0.05


def lower(floor, support):
    """What a storey-0 room off its land (spaces.off_storeys(), FIX.957) stands its pieces on: at each point of its floor's ground `floor`
    (side_frames.flat_ground()) the lower of that floor and the `support` (of_folder()), so a room drawn over its land stands on the land and one
    sunk under it keeps its floor (side_kits.seat()'s rule: a base never over the support). A quad the support's cuts split where the support is
    the lower is cut. A side_pieces.Ground on the floor's grid."""
    import numpy as np
    from bake.side_pieces import side_pieces as sp
    rows, cols = floor.fine.shape
    east = floor.west - 0.5 + (np.arange(cols) + 0.5) / floor.per
    north = floor.north + 0.5 - (np.arange(rows) + 0.5) / floor.per
    land = np.asarray(support.at(*np.meshgrid(east * sp.CELL, north * sp.CELL)), np.float32)
    ground = sp.Ground(np.fmin(floor.fine, land), floor.west, floor.north, floor.wide, floor.deep, floor.per)
    if support.cuts is not None:
        mid_x, mid_y = np.meshgrid((east[:-1] + 0.5 / floor.per) * sp.CELL, (north[:-1] - 0.5 / floor.per) * sp.CELL)
        below = np.minimum.reduce([land[:-1, :-1], land[:-1, 1:], land[1:, :-1], land[1:, 1:]]) < np.minimum.reduce(
            [floor.fine[:-1, :-1], floor.fine[:-1, 1:], floor.fine[1:, :-1], floor.fine[1:, 1:]])
        cuts = np.zeros(floor.fine.shape, np.uint8)
        cuts[:-1, :-1] = np.where(below & support.cut_at(mid_x, mid_y), 3, 0)
        ground.cuts = cuts
    ground.closed = floor.closed
    return ground


def carried(ground, floor, spans):
    import copy

    import numpy as np
    rows, cols = ground.fine.shape
    east, north = np.meshgrid(ground.west + (np.arange(cols) + 0.5) / ground.per, ground.north + 1.0 - (np.arange(rows) + 0.5) / ground.per)
    on_wall = np.zeros((rows, cols), bool)
    for axis, lo, hi in spans:
        along = east if axis == "x" else north
        on_wall |= (along >= lo - 1.0 / ground.per) & (along <= hi + 1.0 / ground.per)
    out = copy.copy(ground)
    out.fine = np.where(on_wall, floor.fine, ground.fine)
    if ground.cuts is not None:
        out.cuts = np.where(on_wall, 0, ground.cuts).astype(np.uint8)
    return out
