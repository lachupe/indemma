"""A sliding panel in the bed between two rooms under water, one over the other: where its leaf lies, the rebate and the shaft cut for it in the
two patches of its hidden way. Its leaf is the door record's (bake/edges/door_look.py)."""
from __future__ import annotations

from itertools import pairwise

import numpy as np

from bake.cave_shell import field, mesh, packing, ways
from bake.cave_shell.distinct import distinct
from bake.shared import grid

LEAF = "sliding_panel"
SIDE = 2.2
BEVEL = 0.033
THICK = 0.12
GAP = 0.01
OVERLAP = 0.1
UNDER_BED = 0.02
HIDDEN_BY = 0.05
COVER = 0.01
CLEAR = 0.3
EDGE_PARTS = 5
ROUND = 1.1
CUT = {"down": "floor", "up": "ceiling"}
RECORD = ("side", "bevel", "thick", "top", "travel")


def seat_half():
    return SIDE / 2.0 + GAP


def shaft_half():
    return SIDE / 2.0 - OVERLAP


def travel():
    """How far east the leaf slides: its trailing edge ends HIDDEN_BY behind the rebate's wall."""
    return round(2.0 * seat_half() - GAP + HIDDEN_BY, 3)


def pairs(edges):
    """[(upper room, lower room)] of the ways up or down of `edges` whose door is a sliding panel."""
    out = []
    for e in edges:
        if e.get("passage") == "vertical" and (e.get("door") or {}).get("leaf") == LEAF:
            a, b = str(e["a"]), str(e["b"])
            out.append((a, b) if e["dir_a"] == "down" else (b, a))
    return out


def fit(place, edges):
    """The seated ends of each sliding panel given `panel`: the leaf (RECORD; `top` its upper face over the end's own room's floor) and the rock
    cut for it: `under` the rebate's ledge, `far` the height its lining ends at, both over that floor. The leaf lies under the lowest bed of
    its whole travel, so shut, open or not found yet no bed point stands below it. The upper end's shaft ends at the highest rock of the lower
    room's ceiling round it, the lower end's inside the leaf: neither reaches into the other room."""
    for upper, lower in pairs(edges):
        keys = (upper, "down"), (lower, "up")
        name = "the sliding panel %s:down, %s:up" % (upper, lower)
        if any(key not in place.way_spots for key in keys):
            raise ValueError("%s: the cave shell cuts no way at one of its ends" % name)
        over, under = place.rooms[upper], place.rooms[lower]
        spot = over.way_frame.in_plan(place.way_spots[keys[0]]["at"])
        there = under.way_frame.in_plan(place.way_spots[keys[1]]["at"])
        if max(abs(a - b) for a, b in zip(spot, there, strict=True)) > 0.01:
            raise ValueError("%s: its two ends stand apart, %s and %s" % (name, spot, there))
        found = place.found(set(keys))
        rise = (over.storey - under.storey) * grid.LEVEL_HEIGHT
        slid = travel()
        swept = sweep(spot, slid)
        side = min(ways.in_own(over, swept[0], swept[1]), ways.in_own(over, swept[2], swept[3]))
        bed = heights_round(field.StoreyField(found, over.storey), swept, bed_at)
        below = field.StoreyField(found, under.storey)
        top = float(bed.min()) - UNDER_BED
        ledge = top - THICK
        roof = heights_round(below, swept, roof_at) - rise
        hole = shaft_half()
        ceiling = heights_round(below, (spot[0] - hole, spot[1] - hole, spot[0] + hole, spot[1] + hole), roof_at) - rise
        rock = ledge - float(roof.max())
        if side < CLEAR or rock < CLEAR:
            raise ValueError("%s: %.2f to its room's side and %.2f of rock under its leaf, %.2f needed" % (name, side, rock, CLEAR))
        for key, room, lift, far in ((keys[0], over, 0.0, float(ceiling.max())), (keys[1], under, rise, (top + ledge) / 2.0)):
            at = lift - room.floor
            place.way_spots[key]["panel"] = {"side": SIDE, "bevel": BEVEL, "thick": THICK, "travel": slid, "top": round(top + at, 3),
                                             "under": round(ledge + at, 3), "far": round(far + at, 3)}


def record_of(anchor):
    """{"panel": ...} of a seated way with a sliding panel, for its way record; {} of any other."""
    held = anchor.get("panel")
    return {"panel": {name: held[name] for name in RECORD}} if held else {}


def bed_at(f, x, y):
    return mesh.floor_field(f, x, y, f(x, y), mesh.SEED)


def roof_at(f, x, y):
    return np.where(f(x, y) < 0.0, mesh.roof_over(f, x, y, x, y, None, mesh.SEED), -np.inf)


def heights_round(f, box, read):
    """`read` at every point of the mesh's grid whose cells touch `box`: no height drawn inside it passes their least and most."""
    xs = np.arange(np.floor(box[0] / mesh.GRID), np.ceil(box[2] / mesh.GRID) + 1) * mesh.GRID
    ys = np.arange(np.floor(box[1] / mesh.GRID), np.ceil(box[3] / mesh.GRID) + 1) * mesh.GRID
    x, y = (v.ravel() for v in np.meshgrid(xs, ys))
    return read(f, x, y)


def withheld(place):
    """`place` with each found sliding panel's way still whole rock: no round opening is cut for it (ways.opened())."""
    held = {key for key, anchor in place.way_spots.items() if anchor.get("panel")}
    if not held:
        return place
    shown = place.found(())
    shown.way_spots = {key: dict(anchor, hidden=True) if key in held else anchor for key, anchor in place.way_spots.items()}
    return shown


def opened(parts, place, storey):
    """`parts` of `storey`, its ways opened (ways.opened()) but the sliding panels' (withheld()), with the rebate and the shaft of each panel found."""
    for (k, direction), anchor in sorted(place.way_spots.items()):
        room = place.rooms[k]
        if anchor.get("panel") and not anchor.get("hidden") and room.storey == storey:
            centre = room.way_frame.in_plan(anchor["at"])
            if direction == "down":
                covered("%s:%s" % (k, direction), parts[CUT[direction]], sweep(centre, anchor["panel"]["travel"]), room.floor + anchor["panel"]["top"])
            parts = cut(parts, direction, centre, room.floor, anchor["panel"])
    return parts


def sweep(centre, slid):
    """The plan box (x0, y0, x1, y1) the leaf covers from shut to `slid` units east."""
    half = SIDE / 2.0
    return centre[0] - half, centre[1] - half, centre[0] + half + slid, centre[1] + half


def covered(name, bed, swept, top):
    """Refuses a drawn `bed` that comes closer than COVER to the leaf's upper face `top` anywhere over its whole slide `swept`: a triangle is nowhere
    lower than its lowest corner. fit() lays the leaf by the bed's field on the mesh's grid; the built bed has points between, at a wall's foot
    or a sill (mesh.jambs()), which only the mesh itself tells."""
    v, _n, tri = bed
    tri = np.asarray(tri).reshape(-1, 3)
    over = touched(np.stack([v[:, 0], -v[:, 2]], axis=1)[tri], np.array([swept[:2], swept[2:]]))
    if not over.any():
        raise ValueError("the sliding panel %s: no bed is drawn over its leaf" % name)
    left = float(v[tri[over], 1].min()) - top
    if left < COVER:
        raise ValueError("the sliding panel %s: the drawn bed leaves %.3f over its leaf, %.3f needed" % (name, left, COVER))


def ring(centre, half):
    """(N, 2) plan points round the square `half` about `centre`, EDGE_PARTS to a side, its corners among them."""
    t = np.arange(EDGE_PARTS) * 2.0 / EDGE_PARTS - 1.0
    one = np.ones(EDGE_PARTS)
    x, y = np.concatenate([t, one, -t, -one]), np.concatenate([-one, t, one, -t])
    return np.stack([centre[0] + half * x, centre[1] + half * y], axis=1)


def cut(parts, direction, centre, floor, panel):
    """`parts` with the panel's shaft: in the bed a square rebate for the leaf, its ledge and the square shaft inside it; in the ceiling the shaft
    alone. Each joins the rock on the cut's own points and ends in the dark sheet at `far`."""
    hole = shaft_half()
    line = ring(centre, seat_half() if direction == "down" else hole)
    out = dict(parts)
    out[CUT[direction]], rim = holed(parts[CUT[direction]], line, centre)
    rows = [rim]
    if direction == "down":
        rows += [level(line, floor + panel["under"]), level(ring(centre, hole), floor + panel["under"])]
    far = level(ring(centre, hole), floor + panel["far"])
    steps = np.arange(1, ways.LINING_ROWS + 1) / ways.LINING_ROWS
    rows += [rows[-1] + (far - rows[-1]) * step for step in steps]
    face = np.array([centre[0], 0.0, -centre[1]])
    stone = [strip(a, b, face, direction) for a, b in pairwise(rows)]
    add(out, packing.LINING_PARTS[direction], stone)
    middle = np.array([[centre[0], floor + panel["far"], -centre[1]]])
    k = np.arange(len(far))
    sheet = np.concatenate([far, middle]), np.stack([np.full(len(far), len(far)), k, (k + 1) % len(far)], axis=1)
    add(out, "lid", [upright(*sheet, 1.0 if direction == "down" else -1.0)])
    return out


def level(line, height):
    return np.stack([line[:, 0], np.full(len(line), height), -line[:, 1]], axis=1)


def add(parts, name, pieces):
    """`pieces` [(points, triangles)] joined to part `name`, each shaded by itself: a cut edge stays sharp."""
    held = [parts[name]] if name in parts else []
    held += [(v, mesh.normals(v, tri), tri) for v, tri in pieces]
    at = np.cumsum([0] + [len(v) for v, _n, _t in held])
    parts[name] = (np.concatenate([v for v, _n, _t in held]), np.concatenate([n for _v, n, _t in held]),
                   np.concatenate([np.asarray(t).reshape(-1, 3) + base for (_v, _n, t), base in zip(held, at[:-1], strict=True)]))


def strip(a, b, centre, direction):
    """The closed band between the rings `a` and `b`: a level one (the ledge) faces up, or down in a ceiling; an upright one the shaft's middle."""
    n = len(a)
    v = np.concatenate([a, b])
    k, after = np.arange(n), (np.arange(n) + 1) % n
    tri = np.concatenate([np.stack([k, after, n + k], axis=1), np.stack([after, n + after, n + k], axis=1)])
    if np.ptp(v[:, 1]) < 1e-6:
        return upright(v, tri, 1.0 if direction == "down" else -1.0)
    return v, ways.facing(v, tri, centre, inward=True)


def upright(v, tri, up):
    face = -np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
    return v, np.where((face[:, 1] * up < 0)[:, None], tri[:, ::-1], tri)


def holed(part, line, centre):
    """(`part` with the convex outline `line` cut out of it, the points of the cut on its own surface): the triangles that reach into it or stand
    close round it (ROUND: so no point the rest keeps lies on it) go, and the band between the rest and the outline is filled anew on the points of both."""
    v, n, tri = part
    tri = np.asarray(tri).reshape(-1, 3)
    plan = np.stack([v[:, 0], -v[:, 2]], axis=1)
    gone = touched(plan[tri], centre + (line - centre) * ROUND)
    bary, host = placed_on(plan[tri[gone]], line)
    if not gone.any() or (host < 0).any():
        raise ValueError("a sliding panel's cut at %s runs off the rock it is cut in" % (tuple(centre),))
    corners = tri[gone][host]
    rim = np.einsum("ij,ijk->ik", bary, v[corners])
    rim[:, 0], rim[:, 2] = line[:, 0], -line[:, 1]
    shade = np.einsum("ij,ijk->ik", bary, n[corners])
    shade /= np.maximum(np.linalg.norm(shade, axis=1, keepdims=True), 1e-9)
    outer = border(v, tri[gone])
    up = np.sign(-np.cross(v[tri[gone][:, 1]] - v[tri[gone][:, 0]], v[tri[gone][:, 2]] - v[tri[gone][:, 0]])[:, 1].sum())
    points = np.concatenate([v, rim])
    band = between(points, outer, len(v) + np.arange(len(line)), centre)
    _v, band = upright(points, band, up)
    return (points, np.concatenate([n, shade]), np.concatenate([tri[~gone], band])), rim


def touched(corners, line):
    """Which plan triangles (T, 3, 2) share ground with the square `line`: no side of either parts them."""
    lo, hi = line.min(axis=0), line.max(axis=0)
    apart = (corners.max(axis=1) <= lo + 1e-9).any(axis=1) | (corners.min(axis=1) >= hi - 1e-9).any(axis=1)
    square = np.array([lo, (hi[0], lo[1]), hi, (lo[0], hi[1])])
    turn = np.sign(cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]))
    for i in range(3):
        a, b = corners[:, i], corners[:, (i + 1) % 3]
        side = cross((b - a)[:, None], square[None] - a[:, None]) * turn[:, None]
        apart |= (side <= 1e-9).all(axis=1)
    return ~apart


def cross(a, b):
    return a[..., 0] * b[..., 1] - a[..., 1] * b[..., 0]


def placed_on(corners, points):
    """(weights (N, 3), index (N,), -1 for none) of the plan triangle each point lies in."""
    a, b, c = corners[None, :, 0], corners[None, :, 1], corners[None, :, 2]
    p = points[:, None]
    whole = cross(b - a, c - a)
    safe = np.where(np.abs(whole) < 1e-12, 1.0, whole)
    weights = np.stack([cross(b - p, c - p), cross(c - p, a - p), cross(a - p, b - p)], axis=2) / safe[..., None]
    least = np.where(np.abs(whole) < 1e-12, -np.inf, weights.min(axis=2))
    host = least.argmax(axis=1)
    kept = np.arange(len(points))
    return weights[kept, host], np.where(least[kept, host] < -1e-6, -1, host)


def border(v, tri):
    """The one closed line round the triangles `tri`, as indices into `v` in order."""
    from bake.tiles import pack
    spot = distinct(np.rint(v * pack.QUANTUM).astype(np.int64))[2]
    first = {}
    for i in np.unique(tri).tolist():
        first.setdefault(int(spot[i]), i)
    t = spot[tri]
    sides = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]).tolist()
    held = {tuple(side) for side in sides}
    follows = {a: b for a, b in sides if (b, a) not in held}
    start = next(iter(follows))
    line, at = [start], follows[start]
    while at != start:
        line.append(at)
        at = follows[at]
    if len(line) != len(follows):
        raise ValueError("the rock a sliding panel is cut in does not lie in one piece")
    return np.array([first[k] for k in line])


def between(points, outer, inner, centre):
    """The triangles of the band between two closed lines, `inner` inside `outer`: the two are joined by the shortest line between them and the one
    line they make is filled, each time the corner of the shortest third side that holds no other point of it. None lies over another."""
    plan = np.stack([points[:, 0], -points[:, 2]], axis=1) - np.asarray(centre)
    def turned(line, way):
        return line if cross(plan[line], plan[np.roll(line, -1)]).sum() * way > 0 else line[::-1]
    a, b = turned(outer, 1.0), turned(inner, -1.0)
    apart = ((plan[a][:, None] - plan[b][None]) ** 2).sum(axis=2)
    i, j = np.unravel_index(int(apart.argmin()), apart.shape)
    line = np.concatenate([np.roll(a, -i), a[i:i + 1], np.roll(b, -j), b[j:j + 1]])
    out = []
    while len(line) > 3:
        before, after = np.roll(line, 1), np.roll(line, -1)
        p, q, r = plan[before], plan[line], plan[after]
        open_ = cross(q - p, r - p) > 1e-9
        others = plan[line][None]
        held = (cross((q - p)[:, None], others - p[:, None]) > -1e-9) & (cross((r - q)[:, None], others - q[:, None]) > -1e-9) \
            & (cross((p - r)[:, None], others - r[:, None]) > -1e-9)
        own = (line[None] == line[:, None]) | (line[None] == before[:, None]) | (line[None] == after[:, None])
        open_ &= ~(held & ~own).any(axis=1)
        if not open_.any():
            raise ValueError("the rock a sliding panel is cut in folds round it")
        k = int(np.where(open_, ((r - p) ** 2).sum(axis=1), np.inf).argmin())
        out.append((before[k], line[k], after[k]))
        line = np.delete(line, k)
    return np.array([*out, tuple(line)])
