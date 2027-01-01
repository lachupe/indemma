"""The hand's laid ground in the planes stage (FEAT.733): a patch of points whose heights and water a person steers on a trial of
the shipped land (data/overlays/land_hand.json `ground_patches`, hand_readers.read_ground_patches()), held as the canyons' walls are held.

by_cell(patches) is the planes context's `laid_ground` ({cell: its points}: a tile is solved again where a cell within its reach changed).
laid_step(ctx) gives the held points of the window the part abrupt_face.LAID at the patch's heights, over any canyon or crest there; the
stand of a dry room shrinks to the points the patch does not hold, that of a room of water to the points the patch gives its water; a
bridge, a gem's bed and the core of a front stair keep their own plates. The held points then go their way: abrupt_face.hold() in the
tile, abrupt_face.Guard through the join. The patch's water is exact on every point of the patch, held or not (water(), called by
planes_faces.carve_and_fill()): each wet point belongs to its room's reach at that room's level, every other point is dry."""
from __future__ import annotations

import dataclasses

import numpy as np

from bake.planes import abrupt_face, canyon_planes
from bake.shared.grid import FINE
from bake.water import water_verdict

SAME_LEVEL = 0.01


@dataclasses.dataclass
class Window:
    inside: np.ndarray
    held: np.ndarray
    height: np.ndarray
    water: np.ndarray


def by_cell(patches):
    """{(cell x, cell y): [(row in the cell from the north, column from the west, height, held, water room or "")]}, a later patch over an
    earlier one."""
    points = {}
    for patch in patches:
        (cx, cy), (column, row) = patch["at"]["cell"], patch["at"]["point"]
        for n, (heights, held, water) in enumerate(zip(patch["heights"], patch["held"], patch["water"], strict=True)):
            for m, height in enumerate(heights):
                down, over = divmod(row + n, FINE), divmod(column + m, FINE)
                room = "" if water[m] == "." else str(patch["rooms"][int(water[m]) - 1])
                points[(cx + over[0], cy - down[0], down[1], over[1])] = (float(height), held[m] == "1", room)
    out = {}
    for (cx, cy, row, column), rest in sorted(points.items()):
        out.setdefault((cx, cy), []).append((row, column, *rest))
    return out


def window(cells, box, win):
    """The patches' points in the window `win` (j0, j1, i0, i1), None where it has none."""
    j0, j1, i0, i1 = win
    shape = (j1 - j0, i1 - i0)
    out = Window(np.zeros(shape, bool), np.zeros(shape, bool), np.zeros(shape), np.full(shape, "", object))
    for (cx, cy), points in cells.items():
        north, west = (box["north"] - cy) * FINE - j0, (cx - box["west"]) * FINE - i0
        for row, column, height, held, room in points:
            j, i = north + row, west + column
            if 0 <= j < shape[0] and 0 <= i < shape[1]:
                out.inside[j, i], out.held[j, i], out.height[j, i], out.water[j, i] = True, held, height, room
    return out if out.inside.any() else None


def laid_step(ctx):
    ctx.laid = window(getattr(ctx.pc, "laid_ground", None) or {}, ctx.box, (ctx.j0, ctx.j1, ctx.i0, ctx.i1))
    ctx.laid_held = np.zeros((ctx.H, ctx.W), bool)
    if ctx.laid is None:
        return
    laid, index = ctx.laid, ctx.C.plate_index
    levels = np.full(laid.water.shape, np.nan)
    for room in {r for r in laid.water[laid.inside] if r in ctx.planes}:
        levels[laid.water == room] = ctx.planes[room][0]
    whole = set(getattr(ctx.C, "beds", None) or ()) | set(getattr(ctx, "stair_cores", None) or ())
    rooms = {i: index[i] for i in ctx.win_ids if i in index and i in ctx.planes and i not in whole}
    narrowed = []
    for i, k in rooms.items():
        off = (ctx.owner == k) & laid.held & ~ctx.is_bridge
        if ctx.klass.get(i) == "water":
            with np.errstate(invalid="ignore"):
                off = (ctx.owner == k) & laid.inside & ~(np.abs(levels - ctx.planes[i][0]) < SAME_LEVEL)
        if off.any():
            ctx.owner[off] = -1
            ctx.core_all[off] = False
            if ctx.core_room.get(i) is not None:
                ctx.core_room[i][off] = False
            narrowed.append(i)
    canyon_planes.shrink_cores(ctx, narrowed)
    held = laid.held & ~ctx.is_bridge & ((ctx.owner < 0) | np.isin(ctx.owner, list(rooms.values())))
    ctx.canyon_part[held], ctx.canyon_v[held], ctx.canyon_deck[held] = abrupt_face.LAID, laid.height[held], False
    ctx.band_w[held] = 0.0
    ctx.top_w[held] = 0.0
    ctx.laid_held = held


def water(laid, levels, reach_of, drawn):
    """The patches' water over a window's as the river's carve drew it, `drawn` (wet, channel, channel_key, lev, out: carve_and_fill()'s):
    the new (wet, channel); the keys, the levels and the bed of a point the patch does not hold are written in place. `levels` {room of
    water: level}, `reach_of(room)` its reach's first room. A wet point whose room is not in the window is another window's to decide."""
    wet, channel, channel_key, lev, out = drawn
    run = laid.inside & np.isin(laid.water.astype(str), list(levels))
    decided = laid.inside & (run | (laid.water == ""))
    for j, i in zip(*np.nonzero(run), strict=True):
        lev[j, i] = levels[laid.water[j, i]]
        channel_key[(j, i)] = ("room", reach_of(laid.water[j, i]))
        if not laid.held[j, i]:
            out[j, i] = min(out[j, i], lev[j, i] - water_verdict.SHEET_BED)
    return np.where(decided, run, wet), np.where(decided, run, channel)
