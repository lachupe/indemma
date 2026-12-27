import itertools
import math

import numpy as np

from bake.room_rules.side_records.frame_rect import lattice_rect
from bake.shared import grid

FLOAT = 0.05
HERO_BURY = 0.15
ROUNDED = 0.01
OVERHANG_MOST = 0.1
SLIVER = 1e-3
SAMPLES = 9
RING = np.arange(8) * (math.pi / 4.0)
RING_X = np.concatenate([[0.0], np.cos(RING)])
RING_Y = np.concatenate([[0.0], np.sin(RING)])


def footing(ground, X, Y, R, H, BLO, BHI, LIFT, GROW=None, MOST=None, rounds=5, steep=False, YAW=None, ALONG=None):
    """T1 placement for columns of pieces: the base z of each, shrinking a piece that cannot stand (its hull spans more ground than it may bury) up to
    `rounds` times by 0.8 in size, then dropping it. On a slope a piece first grows taller (up to GROW times) and sinks deeper, as a rock embedded in
    a hillside does, before it shrinks. In a quad a cut splits it is footed from the quad's lowest corner to its highest. A lifted piece (LIFT > 0, a lintel) stands that far over the highest ground under it.
    MOST: how high over the ground at its middle each piece may top out: it neither stands nor grows taller than that (side_rise.most_of()).
    `steep`: a piece also grows by what its own bury share BLO takes off its reach up a slope (a side's last fillers: what else would be dropped).
    `ALONG` (with `YAW`): the pieces that are a long module facing YAW, footed along their length and not on a disc (see check_footing()).
    Returns (z, R, H, ok); the z of a not-ok piece is meaningless."""
    n = len(X)
    z = np.zeros(n)
    ok = np.zeros(n, bool)
    R, H = np.array(R, float), np.array(H, float)
    todo = np.arange(n)
    for _ in range(rounds):
        if not len(todo):
            break
        px = X[todo, None] + R[todo, None] * RING_X[None, :]
        py = Y[todo, None] + R[todo, None] * RING_Y[None, :]
        if ALONG is not None:
            line = ALONG[todo]
            t = R[todo, None] * RING_X[None, :]
            px[line] = X[todo][line, None] + t[line] * np.cos(YAW[todo][line])[:, None]
            py[line] = Y[todo][line, None] + t[line] * np.sin(YAW[todo][line])[:, None]
        G = ground.at(px, py)
        low, high = ground.cut_span(px, py) if hasattr(ground, "cut_span") else (G, G)
        gc, gmin, gmax = G[:, 0], np.fmin(G, low).min(axis=1), np.fmax(G, high).max(axis=1)
        if MOST is not None:
            H[todo] = lowered(H[todo], BLO[todo], MOST[todo], gc - gmin - 0.03)
        h = H[todo]
        zz = np.minimum(gc - BLO[todo] * h, gmin + 0.03)
        zz = np.where(LIFT[todo] > 0, gmax + LIFT[todo], zz)
        zz = np.round(zz, 2)
        good = (LIFT[todo] > 0) | (zz >= gmax - BHI[todo] * h + 0.01)
        if GROW is not None:
            need = np.nonzero(~good & (GROW[todo] > 1.0))[0]
            if len(need):
                t = todo[need]
                h2 = np.minimum(H[t] * GROW[t], (gmax[need] - (gmin[need] + 0.03)) / BHI[t] + 0.02)
                if steep:
                    h2 = np.minimum(H[t] * GROW[t], np.maximum(h2 + ROUNDED / BHI[t], (gmax[need] - gc[need] + 0.01 + ROUNDED) / np.maximum(BHI[t] - BLO[t], 0.01)))
                if MOST is not None:
                    h2 = lowered(h2, BLO[t], MOST[t], gc[need] - gmin[need] - 0.03)
                z2 = np.round(np.minimum(gc[need] - BLO[t] * h2, gmin[need] + 0.03), 2)
                fit = (z2 >= gmax[need] - BHI[t] * h2 + 0.01) & (h2 >= H[t])
                H[t[fit]] = h2[fit]
                zz[need[fit]] = z2[fit]
                good[need[fit]] = True
        z[todo[good]] = zz[good]
        ok[todo[good]] = True
        todo = todo[~good]
        R[todo] *= 0.8
        H[todo] *= 0.9
    return z, R, H, ok


def lowered(h, blo, most, sunk):
    """Heights `h` cut so that a piece sunk by the larger of its share `blo` and `sunk` tops out no higher than `most` over its foot."""
    return np.minimum(h, np.maximum(most / (1.0 - blo), most + sunk))


def check_footing(ground, X, Y, Z, R, H, BHI, HERO, LIFT, YAW=None, ALONG=None):
    """T1 over placed columns. Returns the indices that fail: (off the ground band, hero under-buried, hanging). `ground`: the support surface
    (bake/side_pieces/support.py: the drawn land), built from the folder's files, never a level the laying chose: a
    check handed the laying's own level passed every piece laid on a wrong one (FIX.792: 45,000 hung while every land.log said "T1 failures: 0").
    `ALONG` (with `YAW`): the pieces that are a thin wall module facing YAW (side_kits.lay(): its length across the facing), whose foot is the line
    along its length, not a disc: a disc of half its length reached both rooms' ground across a step it stands on (FIX.792, 4782|18047)."""
    px = X[:, None] + R[:, None] * RING_X[None, :]
    py = Y[:, None] + R[:, None] * RING_Y[None, :]
    if ALONG is not None and np.any(ALONG):
        t = R[ALONG, None] * RING_X[None, :]
        px[ALONG] = X[ALONG, None] + t * np.cos(YAW[ALONG])[:, None]
        py[ALONG] = Y[ALONG, None] + t * np.sin(YAW[ALONG])[:, None]
    G = ground.at(px, py)
    d = Z[:, None] - G
    plain = LIFT <= 0
    off = plain & (((d > FLOAT + 1e-6).any(axis=1)) | ((d < -(BHI * H)[:, None] - 1e-6).any(axis=1)))
    hero = plain & HERO & ((G[:, 0] - Z) < HERO_BURY * H - 1e-6)
    hang = plain & (((d[:, 1:] > FLOAT + 1e-6).sum(axis=1)) > OVERHANG_MOST * 8)
    return np.nonzero(off)[0], np.nonzero(hero)[0], np.nonzero(hang)[0]


def rooms_under(rows, storey):
    """The rooms of `rows` {room: [west, south, wide, deep, storey, floor, scale]} of a storey below `storey`: (x0, y0, x1, y1 on the lattice, its
    floor, the top of its walls, both from `storey`'s level)."""
    out = []
    for row in rows.values():
        if row[4] < storey:
            floor = row[5] + (row[4] - storey) * grid.LEVEL_HEIGHT
            out.append((*lattice_rect(row), floor, floor + grid.WALL_HEIGHT * min(row[6], 1.0)))
    return out


def own_floor(lows, built):
    """The floor a post stands on (side_kits.lay_posts()): the lowest built one beside it (`lows` as ground_sides(), `built` as stands_on()), the
    higher of the two where neither is built."""
    return min([low for low, on in zip(lows[:2], built, strict=True) if on] or [max(lows[:2])])


def over_lower_room(post, foot, low, under, at):
    """The `foot` seat() gives a `post`, held out of the rooms of `under` (rooms_under()) below it: a foot under such a room's wall top and under
    the post's own floor (`post.floor`, else where it was laid) goes to the higher of that wall top and `low`, the ground under it, never over that
    floor (FIX.1986). A room is below only where its floor is under the post's own, and counts only where its wall
    tops out over the foot. The foot is never raised over this storey's ground `at` in the
    part of its footprint that no such room lies under (open_ground())."""
    x, y, reach = post.x / grid.CELL_UNITS + 0.5, post.y / grid.CELL_UNITS + 0.5, max(post.wr, post.r) / grid.CELL_UNITS
    floor = getattr(post, "floor", None)
    floor = post.z if floor is None else floor
    rooms = [(x0, y0, x1, y1, top) for x0, y0, x1, y1, bottom, top in under
             if bottom < floor - ROUNDED and top > foot and x0 < x + reach and x - reach < x1 and y0 < y + reach and y - reach < y1]
    if not rooms or foot >= min(max(r[4] for r in rooms), floor):
        return foot
    held = min(max(low, *(r[4] for r in rooms)), floor)
    return float(min(held, max(foot, open_ground((x - reach, y - reach, x + reach, y + reach), rooms, at))))


def open_ground(square, rooms, at):
    """The lowest ground `at` (world points) in the part of `square` (x0, y0, x1, y1 on the lattice) that none of `rooms` (x0, y0, x1, y1, ...)
    covers, inf where they cover it all."""
    xs, ys = (sorted({square[i], square[i + 2], *(min(max(r[j], square[i]), square[i + 2]) for r in rooms for j in (i, i + 2))}) for i in (0, 1))
    points = []
    for a, b in itertools.pairwise(xs):
        for c, d in itertools.pairwise(ys):
            mx, my = (a + b) / 2.0, (c + d) / 2.0
            if b - a > SLIVER and d - c > SLIVER and not any(r[0] < mx < r[2] and r[1] < my < r[3] for r in rooms):
                points.extend(itertools.product(np.linspace(a + SLIVER, b - SLIVER, SAMPLES), np.linspace(c + SLIVER, d - SLIVER, SAMPLES)))
    if not points:
        return math.inf
    X, Y = ((np.array(v) - 0.5) * grid.CELL_UNITS for v in zip(*points, strict=True))
    return float(np.min(at(X, Y)))
