from __future__ import annotations

import numpy as np

from bake.planes import abrupt_face
from bake.planes import planes_faces as pf
from bake.shared.grid import fine_points
from bake.side_plan import side_hand
from bake.surface import surface_plates

BEYOND = (1, 2)


def rows_of(block, letter):
    i0, i1, j0, j1 = block
    across, along = (i1 - i0, np.arange(j0, j1)) if letter in "we" else (j1 - j0, np.arange(i0, i1))
    out = np.arange(max(BEYOND) + 1)
    inner = np.arange(across // 2)
    edge, step = {"w": (i0, 1), "e": (i1 - 1, -1), "n": (j0, 1), "s": (j1 - 1, -1)}[letter]

    def points(offsets):
        line, at = np.meshgrid(along, offsets, indexing="ij")
        return (line, at) if letter in "we" else (at, line)
    return points(edge + step * inner), points(edge - step * (out + 1))


def within(points, shape):
    rows, columns = points
    return ((rows >= 0) & (rows < shape[0]) & (columns >= 0) & (columns < shape[1])).all(axis=1)


def held(sides, blocks, plane, base, takes, beyond, points=None):
    mask = np.zeros(base.shape, bool)
    value = np.zeros(base.shape)
    stamped = np.full(base.shape, "", object)
    for rid, (i0, i1, j0, j1) in blocks.items():
        stamped[max(j0, 0):max(j1, 0), max(i0, 0):max(i1, 0)] = rid
    for rid, letters in sorted(sides.items()):
        if rid not in blocks:
            continue
        for letter in letters:
            inner, outer = rows_of(blocks[rid], letter)
            fit = within(inner, base.shape) & within(outer, base.shape)
            if not fit.any() or not inner[0].size:
                continue
            inner, outer = (inner[0][fit], inner[1][fit]), (outer[0][fit], outer[1][fit])
            floor = plane(rid, *inner)
            across = base[outer].astype(np.float64)
            owner = stamped[outer]
            for other in set(owner.ravel()) - {""}:
                there = owner == other
                across[there] = plane(other, outer[0][there], outer[1][there])
            edge = floor[:, 0]
            if float(np.median(edge - across.min(axis=1))) < side_hand.RIM_FALL:
                continue
            take = takes(rid)[inner]
            at = inner[0][take], inner[1][take]
            mask[at], value[at] = True, floor[take]
            own = [at]
            for k in BEYOND:
                at = outer[0][:, k], outer[1][:, k]
                low = beyond[at] & (owner[:, k] == "") & (base[at] <= edge - side_hand.RIM_FALL)
                at = at[0][low], at[1][low]
                mask[at], value[at] = True, base[at]
                own.append(at)
            if points is not None:
                points["%s %s" % (rid, letter)] = tuple(np.concatenate(axis) for axis in zip(*own, strict=True))
    return mask, value


def record(points, value, core, origin):
    a, b, c, d = core
    out = {}
    for side, (rows, columns) in sorted(points.items()):
        own = (rows >= a) & (rows < b) & (columns >= c) & (columns < d)
        if own.any():
            rows, columns = rows[own], columns[own]
            out[side] = [[int(j) + origin[0], int(i) + origin[1], round(float(v), 3)] for j, i, v in zip(rows, columns, value[rows, columns], strict=True)]
    return out


def gather(records):
    out = {}
    for one in records:
        if one is None:
            return None
        for side, rows in one.items():
            out.setdefault(side, []).extend(rows)
    return out


def judge(held_points, fine, wet):
    moved, pits = [], []
    for side, rows in sorted(held_points.items()):
        at = np.asarray(rows, np.float64).reshape(-1, 3)
        j, i, value = at[:, 0].astype(int), at[:, 1].astype(int), at[:, 2]
        here = fine[j, i].astype(np.float64)
        off = np.abs(here - value) > side_hand.RIM_FALL
        if off.any():
            moved.append((side, int(off.sum())))
        over = here + side_hand.RIM_FALL
        north, south = fine[np.maximum(j - 1, 0), i], fine[np.minimum(j + 1, fine.shape[0] - 1), i]
        west, east = fine[j, np.maximum(i - 1, 0)], fine[j, np.minimum(i + 1, fine.shape[1] - 1)]
        pit = (value - here > side_hand.RIM_FALL) & (((north > over) & (south > over)) | ((west > over) & (east > over)))
        if wet is not None:
            pit &= ~wet[j, i]
        if pit.any():
            pits.append((side, int(pit.sum())))
    return moved, pits


def of_tile(ctx, free, points=None):
    C, i0, j0, klass = ctx.C, ctx.i0, ctx.j0, ctx.klass
    blocks = {}
    for i in ctx.win_ids:
        if i in C.plate_index and ctx.rooms[i].get("rect") is not None:
            a0, a1, b0, b1 = fine_points(ctx.rooms[i]["rect"], ctx.box)
            blocks[i] = (a0 - i0, a1 - i0, b0 - j0, b1 - j0)
    sides = {i: s for i, s in ctx.pc.rim_sides.items() if klass.get(i) in ("natural", "cultivated") and i not in ctx.rock_feet}

    def plane(i, rows, columns):
        p = ctx.plates[i]
        return surface_plates.plate_plane(p, (columns + i0 - p["ci"]) * pf.UNIT, -(rows + j0 - p["cj"]) * pf.UNIT)
    clear = free & (ctx.canyon_part == abrupt_face.FREE) & ~(ctx.canyon_held | ctx.canyon_deck | ctx.is_bridge | ctx.walk_tube | ctx.road_mask
                                                           | ctx.door_any | ctx.side_wet | ctx.vacated | ctx.ledge_mask)
    return held(sides, blocks, plane, ctx.B, lambda i: clear & ((ctx.owner < 0) | (ctx.owner == C.plate_index[i])),
                clear & (ctx.owner < 0) & ~ctx.fixed, points)
