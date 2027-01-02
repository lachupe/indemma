import itertools
import math

import numpy as np

from bake.room_rules.side_records.frame_rect import lattice_rect
from bake.shared import grid, side_key

FLOAT = 0.05
HERO_BURY = 0.15
HANGS = 0.3
ON_FLOOR = 0.4
LEVEL_FLOOR = 0.5
WALL_NEAR = 0.2
POST_BODY = 0.7
KIT_WALL = "k"
SKY = 8
ROUNDED = 0.01
OVERHANG_MOST = 0.1
SLIVER = 1e-3
SLENDER = 2.2
PAST_SLOT = 0.05
SAMPLES = 9
RING = np.arange(8) * (math.pi / 4.0)
RING_X = np.concatenate([[0.0], np.cos(RING)])
RING_Y = np.concatenate([[0.0], np.sin(RING)])


def footing(ground, X, Y, R, H, BLO, BHI, LIFT, GROW=None, MOST=None, rounds=5, steep=False, YAW=None, ALONG=None, SEEN=None):
    """T1 placement for columns of pieces: the base z of each, shrinking a piece that cannot stand (its hull spans more ground than it may bury) up to
    `rounds` times by 0.8 in size, then dropping it. On a slope a piece first grows taller (up to GROW times) and sinks deeper, as a rock embedded in
    a hillside does, before it shrinks. In a quad a cut splits it is footed from the quad's lowest corner to its highest. A lifted piece (LIFT > 0, a lintel) stands that far over the highest ground under it.
    MOST: how high over the ground at its middle each piece may top out: it neither stands nor grows taller than that (side_rise.most_of()).
    `steep`: a piece also grows by what its own bury share BLO takes off its reach up a slope (a side's last fillers: what else would be dropped).
    `ALONG` (with `YAW`): the pieces that are a long module facing YAW, footed along their length and not on a disc (see check_footing()).
    `SEEN`: how many times wider than its footing disc each piece is drawn. A loose piece (SEEN > 1) sinks to the lowest ground under all it shows,
    and where that buries its middle deeper than its share BHI it grows no slenderer than SLENDER, then shrinks: rock hangs off no face and stands as no spike on one.
    Returns (z, R, H, ok); the z of a not-ok piece is meaningless."""
    n = len(X)
    z = np.zeros(n)
    ok = np.zeros(n, bool)
    R, H = np.array(R, float), np.array(H, float)
    own = H.copy()
    todo = np.arange(n)
    for _ in range(rounds):
        if not len(todo):
            break
        loose = np.zeros(len(todo), bool) if SEEN is None else (SEEN[todo] > 1.0) & (LIFT[todo] <= 0)
        wide = R[todo] * np.where(loose, SEEN[todo], 1.0) if loose.any() else R[todo]
        px, py = ring(X[todo], Y[todo], R[todo])
        if ALONG is not None:
            line = ALONG[todo]
            t = R[todo, None] * RING_X[None, :]
            px[line] = X[todo][line, None] + t[line] * np.cos(YAW[todo][line])[:, None]
            py[line] = Y[todo][line, None] + t[line] * np.sin(YAW[todo][line])[:, None]
        if loose.any():
            px, py = (np.concatenate(both, axis=1) for both in zip((px, py), ring(X[todo], Y[todo], wide), strict=True))
        G = ground.at(px, py)
        low, high = ground.cut_span(px, py) if hasattr(ground, "cut_span") else (G, G)
        disc = len(RING_X)
        under, over = np.fmin(G, low), np.fmax(G, high)[:, :disc]
        gc, gmin, gmax = G[:, 0], under[:, :disc].min(axis=1), over.max(axis=1)
        laid, shown = gmin, gmin
        if loose.any():
            drawn, lowest = G[:, disc:].min(axis=1), under[:, disc:].min(axis=1)
            gmin, shown = np.where(loose, np.fmin(gmin, lowest), gmin), np.where(loose, drawn, gmin)
        if MOST is not None:
            H[todo] = lowered(H[todo], BLO[todo], MOST[todo], gc - gmin - 0.03)
        slim = np.maximum(own[todo], 2.0 * SLENDER * wide + shown - gmin)
        H[todo] = np.where(loose, np.minimum(H[todo], slim), H[todo])
        if GROW is not None and loose.any():
            sunk = np.minimum(gc - BLO[todo] * H[todo], laid + 0.03) - np.minimum(gc - BLO[todo] * H[todo], gmin + 0.03)
            slim = np.minimum(H[todo] * GROW[todo], slim)
            H[todo] = np.where(loose, np.maximum(H[todo], np.minimum(H[todo] + sunk, slim)), H[todo])
            if MOST is not None:
                H[todo] = lowered(H[todo], BLO[todo], MOST[todo], gc - gmin - 0.03)
        h = H[todo]
        zz = np.minimum(gc - BLO[todo] * h, gmin + 0.03)
        zz = np.where(LIFT[todo] > 0, gmax + LIFT[todo], zz)
        zz = np.round(zz, 2)
        face = loose & (gc - gmin > BHI[todo] * h)
        good = (LIFT[todo] > 0) | (zz >= gmax - BHI[todo] * h + 0.01) & ~face
        if GROW is not None:
            need = np.nonzero(~good & (GROW[todo] > 1.0))[0]
            if len(need):
                t = todo[need]
                h2 = np.minimum(H[t] * GROW[t], (gmax[need] - (gmin[need] + 0.03)) / BHI[t] + 0.02)
                if steep:
                    h2 = np.minimum(H[t] * GROW[t], np.maximum(h2 + ROUNDED / BHI[t], (gmax[need] - gc[need] + 0.01 + ROUNDED) / np.maximum(BHI[t] - BLO[t], 0.01)))
                h2 = np.where(loose[need], np.minimum(h2 + ROUNDED / BHI[t], slim[need]), h2)
                if MOST is not None:
                    h2 = lowered(h2, BLO[t], MOST[t], gc[need] - gmin[need] - 0.03)
                z2 = np.round(np.minimum(gc[need] - BLO[t] * h2, gmin[need] + 0.03), 2)
                fit = (z2 >= gmax[need] - BHI[t] * h2 + 0.01) & (h2 >= H[t]) & ~(loose[need] & (gc[need] - gmin[need] > BHI[t] * h2))
                H[t[fit]] = h2[fit]
                zz[need[fit]] = z2[fit]
                good[need[fit]] = True
        z[todo[good]] = zz[good]
        ok[todo[good]] = True
        todo, again = todo[~good], loose[~good]
        R[todo] *= 0.8
        own[todo] *= 0.9
        H[todo] = np.where(again, own[todo], 0.9 * H[todo])
    return z, R, H, ok


def ring(X, Y, R):
    """The points a disc of radius R round (X, Y) is read at."""
    return X[:, None] + R[:, None] * RING_X[None, :], Y[:, None] + R[:, None] * RING_Y[None, :]


def loose_hanging(ground, X, Y, Z, WIDE):
    """The loose pieces, drawn WIDE in radius, whose base stands over the ground under some part of what they show."""
    return np.nonzero((Z[:, None] - np.asarray(ground.at(*ring(X, Y, WIDE)), float) > FLOAT + 1e-6).any(axis=1))[0]


def lowered(h, blo, most, sunk):
    """Heights `h` cut so that a piece sunk by the larger of its share `blo` and `sunk` tops out no higher than `most` over its foot."""
    return np.minimum(h, np.maximum(most / (1.0 - blo), most + sunk))


def line_feet(ground, X, Y, R, YAW, TILED):
    t = R[:, None] * RING_X[None, :]
    cos, sin = np.cos(YAW)[:, None], np.sin(YAW)[:, None]
    feet = np.asarray(ground.at(X[:, None] + t * cos, Y[:, None] + t * sin), float)
    level = getattr(ground, "level", None)
    if level is None or not np.any(TILED):
        return feet
    most = np.maximum(R - grid.CELL_UNITS / (2.0 * ground.per) - PAST_SLOT, 0.0)[:, None]
    t = np.clip(t, -most, most)
    px, py = X[:, None] + t * cos, Y[:, None] + t * sin
    cols = np.floor((px / grid.CELL_UNITS - (ground.west - 0.5)) * ground.per).astype(np.int64)
    rows = np.floor(((ground.north + 0.5) - py / grid.CELL_UNITS) * ground.per).astype(np.int64)
    held = (rows >= 0) & (rows < level.shape[0]) & (cols >= 0) & (cols < level.shape[1])
    held &= level[np.clip(rows, 0, level.shape[0] - 1), np.clip(cols, 0, level.shape[1] - 1)]
    return np.where(TILED[:, None] & held, ground.at(px, py), feet)


def check_footing(ground, X, Y, Z, R, H, BHI, HERO, LIFT, YAW=None, ALONG=None, TILED=None):
    """T1 over placed columns. Returns the indices that fail: (off the ground band, hero under-buried, hanging). `ground`: the support surface
    (bake/side_pieces/support.py: the drawn land), built from the folder's files, never a level the laying chose: a
    check handed the laying's own level passed every piece laid on a wrong one (FIX.792: 45,000 hung while every land.log said "T1 failures: 0").
    `ALONG` (with `YAW`): the pieces that are a thin wall module facing YAW (side_kits.lay(): its length across the facing), whose foot is the line
    along its length, not a disc: a disc of half its length reached both rooms' ground across a step it stands on (FIX.792, 4782|18047)."""
    px = X[:, None] + R[:, None] * RING_X[None, :]
    py = Y[:, None] + R[:, None] * RING_Y[None, :]
    G = np.asarray(ground.at(px, py), float)
    if ALONG is not None and np.any(ALONG):
        tiled = np.zeros(len(X), bool) if TILED is None else TILED
        G[ALONG] = line_feet(ground, X[ALONG], Y[ALONG], R[ALONG], YAW[ALONG], tiled[ALONG])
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


def rooms_at(rows, storey):
    """The lattice rectangles of the rooms of `rows` (rooms_under()) on `storey`."""
    return [lattice_rect(row) for row in rows.values() if row[4] == storey]


def over_lower(points, floor, ground):
    """Whether one of the world `points` [(x, y)] lies over a room of `ground.under` (rooms_under()) whose floor is under `floor`."""
    under = [r for r in getattr(ground, "under", ()) if r[4] < floor - ROUNDED]
    spots = [(x / grid.CELL_UNITS + 0.5, y / grid.CELL_UNITS + 0.5) for x, y in points]
    return any(x0 < x < x1 and y0 < y < y1 for x, y in spots for x0, y0, x1, y1, *_ in under)


def own_floor(lows, built):
    """The floor a post stands on (side_kits.lay_posts()): the lowest built one beside it (`lows` as ground_sides(), `built` as stands_on()), the
    higher of the two where neither is built."""
    return min([low for low, on in zip(lows[:2], built, strict=True) if on] or [max(lows[:2])])


def over_lower_room(post, foot, low, ground, at):
    """The `foot` seat() gives a `post`, held out of the rooms of `ground.under` (rooms_under()) below it: a foot under such a room's wall top and
    under the post's own floor (`post.floor`, else where it was laid) goes to the higher of that wall top and `low`, the ground under it, never over
    that floor (FIX.1986). A room is below only where its floor is under the post's own, and counts only where its wall tops out over the foot. The
    foot is never raised over this storey's ground `at` in the part of its footprint that no such room lies under (open_ground(), with
    `ground.drawn` the rooms of its storey, rooms_at())."""
    x, y, reach = post.x / grid.CELL_UNITS + 0.5, post.y / grid.CELL_UNITS + 0.5, max(post.wr, post.r) / grid.CELL_UNITS
    floor = getattr(post, "floor", None)
    floor = post.z if floor is None else floor
    under, drawn = getattr(ground, "under", ()), getattr(ground, "drawn", ())
    rooms = [(x0, y0, x1, y1, top) for x0, y0, x1, y1, bottom, top in under
             if bottom < floor - ROUNDED and top > foot and x0 < x + reach and x - reach < x1 and y0 < y + reach and y - reach < y1]
    if not rooms or foot >= min(max(r[4] for r in rooms), floor):
        return foot
    held = min(max(low, *(r[4] for r in rooms)), floor)
    square = (x - reach, y - reach, x + reach, y + reach)
    return float(min(held, max(foot, open_ground(square, rooms, lambda px, py: surface(px, py, drawn, under, at, ground.per)))))


def reach_ground(pieces, ground, world, buried):
    """Draws each post that still hangs once seat() has read its foot down to what lies under it, its top kept; how many. seat() reads the foot
    on the slope between a floor's edge and the land beside it, so a post at a corner can end in the air. A post hangs where its foot is over the
    storey's own land in all of its footprint, on no floor or wall top (levels_near(), or its own level floor) and over no wall that carries it: a
    kit piece of its pass, or a roofed room's of another deck or storey (`world`'s "frame_rows": that room's own post stands there too). It goes
    down to the highest of the land's lowest point there and the levels under it, at most one storey: a post over a deeper drop stays, and so does
    one of a room of `buried` (foot_course.underground()), whose land is rock. The land's own pass has no rows and a storey of no frame has rows
    without a sky or walls (side_frames.world_storeys()): both are left."""
    rows = {rid: row for rid, row in (world.get("frame_rows") or {}).items() if len(row) > SKY}
    storey = next((rows[rid][4] for rid in world["rooms"] if rid in rows), None)
    if storey is None:
        return 0
    walls = [p for key in sorted(pieces) for p in pieces[key] if p.role.startswith("kit_") and p.role != "kit_post"]
    moved = 0
    for key in sorted(pieces):
        own = ground.of(key)
        land = getattr(own, "land", None)
        if land is None or not buried.isdisjoint(side_key.rooms_of(key)):
            continue
        for p in pieces[key]:
            if p.role != "kit_post" or getattr(p, "held_up", False):
                continue
            to = hangs_over(p, own, land, rows, storey, walls)
            if to is not None and p.z - to <= grid.LEVEL_HEIGHT:
                p.h, p.z = p.h + p.z - to, round(to, 3)
                moved += 1
    return moved


def hangs_over(post, own, land, rows, storey, walls):
    """The height reach_ground() draws `post` down to, None where it stands on something."""
    half = max(post.wr, post.r)
    X, Y = (v.ravel() for v in np.meshgrid(post.x + half * np.linspace(-1.0, 1.0, 5), post.y + half * np.linspace(-1.0, 1.0, 5)))
    lies = land.at(X, Y)
    if post.z - lies.max() <= HANGS:
        return None
    levels, carried = levels_near(post, half, rows, storey)
    floor = own.at(X, Y)
    if carried or any(abs(post.z - level) <= ON_FLOOR for level in levels) or (np.ptp(floor) < LEVEL_FLOOR and abs(post.z - floor.min()) <= LEVEL_FLOOR):
        return None
    for w in walls:
        dx, dy, c, s = post.x - w.x, post.y - w.y, math.cos(w.yaw), math.sin(w.yaw)
        beside = abs(dx * c + dy * s) <= w.ar + half * POST_BODY and abs(dy * c - dx * s) <= half + WALL_NEAR
        if beside and w.z < post.z - HANGS <= w.z + w.h:
            return None
    return float(max([lies.min(), *(level for level in levels if level < post.z)]))


def levels_near(post, half, rows, storey):
    """What the rooms of `rows` under `post`'s footprint (`half` wide each way) give it to stand on, from `storey`'s level: the floors of its own
    storey, of every deck, and the wall tops of the lower ones; and whether a roofed room's wall on the post's line has its foot inside it."""
    x, y, reach = post.x / grid.CELL_UNITS + 0.5, post.y / grid.CELL_UNITS + 0.5, half / grid.CELL_UNITS
    levels, carried = [], False
    for row in rows.values():
        x0, y0, x1, y1 = lattice_rect(row)
        if row[4] > storey or not (x0 < x + reach and x - reach < x1 and y0 < y + reach and y - reach < y1):
            continue
        floor = row[5] + (row[4] - storey) * grid.LEVEL_HEIGHT
        top = floor + grid.WALL_HEIGHT * min(row[6], 1.0)
        levels.append(floor if row[4] == storey else top)
        if row[SKY] == "roofed" and floor < post.z - HANGS <= top:
            on_line = (abs(x - x0), abs(y - y1), abs(x - x1), abs(y - y0))
            carried = carried or any(letter == KIT_WALL and gap < reach for letter, gap in zip(row[7], on_line, strict=False))
    return levels, carried


def surface(x, y, drawn, under, at, per):
    """The height of what a thing stands on at the lattice point (x, y): the floor of the room of `drawn` that holds it, read at its nearest point
    whose grid quad is all its own; else the open land of the ground `at` (world points, `per` grid points a cell). inf on the edge between two
    heights, which is neither: a quad of the grid outside every room of `drawn` that is not level and has a corner in such a room or inside the walls
    of a room of `under` (rooms_under())."""
    def read(px, py):
        return float(at((px - 0.5) * grid.CELL_UNITS, (py - 0.5) * grid.CELL_UNITS))
    half = 0.5 / per
    own = [r for r in drawn if r[0] <= x <= r[2] and r[1] <= y <= r[3]]
    if own:
        return min(read(min(max(x, r[0] + half), r[2] - half), min(max(y, r[1] + half), r[3] - half)) for r in own)
    west, south = ((math.floor(v * per - 0.5) + 0.5) / per for v in (x, y))
    corners = [(cx, cy, read(cx, cy)) for cx in (west, west + 1.0 / per) for cy in (south, south + 1.0 / per)]
    if max(c[2] for c in corners) - min(c[2] for c in corners) <= ROUNDED:
        return read(x, y)
    for cx, cy, z in corners:
        if any(r[0] <= cx <= r[2] and r[1] <= cy <= r[3] for r in drawn):
            return math.inf
        if any(r[0] <= cx <= r[2] and r[1] <= cy <= r[3] and r[4] - ROUNDED < z < r[5] - ROUNDED for r in under):
            return math.inf
    return read(x, y)


def open_ground(square, rooms, height):
    """The lowest `height` (surface()) in the part of `square` (x0, y0, x1, y1 on the lattice) that none of `rooms` (x0, y0, x1, y1, ...)
    covers, inf where they cover it all or nothing there is a surface."""
    xs, ys = (sorted({square[i], square[i + 2], *(min(max(r[j], square[i]), square[i + 2]) for r in rooms for j in (i, i + 2))}) for i in (0, 1))
    lowest = math.inf
    for a, b in itertools.pairwise(xs):
        for c, d in itertools.pairwise(ys):
            mx, my = (a + b) / 2.0, (c + d) / 2.0
            if b - a > SLIVER and d - c > SLIVER and not any(r[0] < mx < r[2] and r[1] < my < r[3] for r in rooms):
                for x, y in itertools.product(np.linspace(a + SLIVER, b - SLIVER, SAMPLES), np.linspace(c + SLIVER, d - SLIVER, SAMPLES)):
                    lowest = min(lowest, height(float(x), float(y)))
    return lowest
