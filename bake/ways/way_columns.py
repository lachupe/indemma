"""Which ends of a way stand in one column (WayRules.stacked, between, column_under, support_under, under) and which side of a room
a far room lies on (toward_side, front_side), over the land layout (bake/layout/land_layout.py LandLayout)."""
from __future__ import annotations

import math

from bake.layout import land_layout
from bake.shared import grid
from bake.ways import deck_ends
from bake.shared.way_shape import F, snapped

OFFSETS = land_layout.OFFSETS


def stacked(laid, rid, far, direction, kind):
    if laid is None or not far or far == rid or laid.frame_of(far) != laid.frame_of(rid) or deck_ends.bridged(laid, rid, far):
        return False
    rise = 1 if direction == "up" else -1
    mine, theirs = laid.cell_of(rid), laid.cell_of(far)
    offset = (theirs[0] - mine[0], theirs[1] - mine[1], theirs[2] - mine[2])
    if offset == (0, 0, rise):
        return True
    if offset == (0, 0, 2 * rise) and kind == "ladder":
        rect = laid.rect_of(rid)
        return rect == laid.rect_of(far) and not laid.taken_by(rect, laid.frame_of(rid), mine[2] + rise)
    if offset[2] != 0:
        return False
    own, other = laid.rect_of(rid), laid.rect_of(far)
    if not land_layout.rects_overlap(own, other):
        return False
    gap = float(rise) * laid.floor_gap(far, rid)
    if gap >= grid.LEVEL_HEIGHT * 0.5:
        return True
    if own != other or gap <= 0.0:
        return False
    scale = laid.scale_of(rid)
    return 0.0 < scale < 1.0 and scale == laid.scale_of(far) and gap >= grid.LEVEL_HEIGHT * scale * 0.5


def toward_side(laid, rid, far):
    if laid is None or not far or far == rid or laid.frame_of(far) != laid.frame_of(rid):
        return -1
    mine, theirs = laid.cell_of(rid), laid.cell_of(far)
    across, along = abs(theirs[0] - mine[0]), abs(theirs[1] - mine[1])
    if across == along or max(across, along) > 3:
        return -1
    if across > along:
        return 2 if theirs[0] > mine[0] else 0
    return 1 if theirs[1] > mine[1] else 3


def front_side(laid, rid, far):
    if laid is None or not far or far not in laid.rooms or rid not in laid.rooms or laid.frame_of(far) == laid.frame_of(rid):
        return -1
    own = {land_layout.WORLD, laid.frame_of(rid)}
    space = laid.space_of(rid)
    while space not in own:
        own.add(space)
        space = laid.parent_of(space)
    holding = []
    frame = laid.frame_of(far)
    while frame not in own and frame not in holding:
        holding.append(frame)
        frame = laid.parent_of(frame)
    claims = laid.claimed_cells(laid.frame_of(rid))
    x, y, z = laid.cell_of(rid)
    for side in range(4):
        claim = claims.get((x + OFFSETS[side][0], y + OFFSETS[side][1], z))
        if claim is not None and str(claim) in holding:
            return side
    return -1


def shares_frame(laid, rid, far):
    return laid is not None and far in laid.rooms and laid.frame_of(far) == laid.frame_of(rid)


def _placed(laid, rid, origin):
    x, y, z = laid.cell_of(rid)
    dims = laid.dims_of(rid)
    relief = F(laid.relief_scale(rid))
    scale = (F(dims[0]) * relief, F(dims[1]) * relief)
    cx, cy = laid.centre_of(rid)
    offset = ((F(cx) - F(x)) * F(grid.CELL_UNITS), -(F(cy) - F(y)) * F(grid.CELL_UNITS))
    at = (F((x - origin[0]) * grid.CELL_UNITS) + offset[0],
          F((z - origin[2]) * grid.LEVEL_HEIGHT + laid.room_floor(rid)),
          F(-(y - origin[1]) * grid.CELL_UNITS) + offset[1])
    return scale, at


def between(laid, rid, far):
    origin = laid.cell_of(rid)
    (sx, sz), (ox, oy, oz) = _placed(laid, rid, origin)
    (tx, tz), (px, py, pz) = _placed(laid, far, origin)
    return (tx / sx, tz / sz), ((px - ox) / sx, py - oy, (pz - oz) / sz)


def carry(transform, x, z):
    (sx, sz), (ox, _, oz) = transform
    return F(x) * sx + ox, F(z) * sz + oz


def carried_at(transform, at):
    x, z = carry(transform, float(at[0]), -float(at[1]))
    return [snapped(x, 0.01), snapped(-z, 0.01)]


def column_under(laid, rid, far, joined):
    if not shares_frame(laid, rid, far):
        return joined
    joined["at"] = carried_at(between(laid, rid, far), joined["at"])
    joined["column"] = far
    return joined


def support_under(laid, rid, far, support, theirs, mine):
    if not shares_frame(laid, rid, far) or "at" not in support or "at" not in theirs or "at" not in mine:
        return support
    (sx, sz), _ = between(laid, rid, far)
    off = (F(float(support["at"][0]) - float(theirs["at"][0])) * sx, F(float(support["at"][1]) - float(theirs["at"][1])) * sz)
    carried = dict(support)
    carried["at"] = [snapped(float(mine["at"][0]) + float(off[0]), 0.01), snapped(float(mine["at"][1]) + float(off[1]), 0.01)]
    normal = support.get("normal")
    if isinstance(normal, (list, tuple)) and len(normal) >= 2:
        nx, nz = F(float(normal[0])), F(-float(normal[1]))
        size = F(math.sqrt(F(nx * nx + nz * nz)))
        if size != 0.0:
            nx, nz = nx / size, nz / size
        carried["normal"] = [snapped(nx, 0.001), snapped(-nz, 0.001)]
    return carried


def under(laid, rid, far, above):
    if not shares_frame(laid, rid, far) or rid not in laid.rooms:
        return above
    transform = between(laid, rid, far)
    half = grid.CELL_UNITS / 2.0
    ax, az = carry(transform, -half + above[0], half - above[3])
    bx, bz = carry(transform, half - above[2], above[1] - half)
    return [float(min(ax, bx)) + half, half - float(max(-az, -bz)), half - float(max(ax, bx)), float(min(-az, -bz)) + half]
