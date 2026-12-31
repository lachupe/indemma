"""The brows of a storey: where a level way's passage lies well under a room's ceiling, the room's own wall goes on over the passage's
mouth, from the passage's roof up to the room's (FEAT.754). One rule for a framed opening and for a bare neck between a high room and a
low one, read off the field's heights: which mouths have a brow (cuts()), which points lie in the passage behind it (passage_at()), the
line of the roof's mesh the brow stands on (laid()) and the seam between two columns of the wall that count their rows apart (seam())."""
from __future__ import annotations

from itertools import pairwise
from typing import NamedTuple

import numpy as np

from bake.cave_shell import field as fields
from bake.cave_shell import outline, rooms, worked

SCAN = 0.05
ON_LINE = 1e-9
WELL_BELOW = fields.LINTEL_IN
WORKED_BELOW = 0.05


class Cut(NamedTuple):
    """One mouth with a brow: its room and the room across (-1: none on the storey) by their place among the storey's, the way's step out of
    the room, its crossing, how far into the room the mouth lies, its two ends along the side, and its frame's crown (fields.crowns()) or None."""
    room: int
    other: int
    step: tuple
    x: float
    y: float
    deep: float
    lo: float
    hi: float
    crown: tuple | None

    def seen(self, px, py):
        """(how far into the room, how far along the side) plan points lie from the crossing."""
        dx, dy = px - self.x, py - self.y
        return -(dx * self.step[0] + dy * self.step[1]), dy * self.step[0] - dx * self.step[1]

    def at(self, d, along):
        return self.x - self.step[0] * d - self.step[1] * along, self.y - self.step[1] * d + self.step[0] * along


class Laid(NamedTuple):
    """A brow on the plan mesh: its cut's index, the points it stands on from one wall to the other with the room on their left, and the
    triangles of the passage behind it."""
    cut: int
    chain: np.ndarray
    behind: np.ndarray


def cuts(f, tall, over=None):
    """[Cut] of the storey, `tall` its rooms' heights: each open level way's mouth whose passage is more than WELL_BELOW (WORKED_BELOW in worked stone) lower than the room
    and which stands on the field's plan with its crossing. A framed one's mouth is its band's face, a bare one's where the room's own hollow
    begins or the neck behind it (open_between()); a hidden way (Place.secrets) has none but where a room of worked stone has it cut, nor has a mouth no rock closes on both sides. Where
    a kept way up or down cuts the rock beside it open (field.collars()), that second hollow between the two rooms is a mouth too (beside()),
    if the room across is the lower. A mouth the opening of a way up lies across has none either (pierced()). If the room across is not lower, that hollow keeps the room's own roof, and a passage that runs round into it (reached())
    is not closed: its roof comes down to the frame's crown without a brow (mesh.crowned()). `over`(room, x, y): how high a room's roof stands at a
    crossing in its side, where that is not its `tall`."""
    at = {r.id: i for i, r in enumerate(f.members)}
    framed = fields.framed_by_side(f.place)
    hidden = {(room, tuple(way), str(other)) for room, way, _word, other in f.place.secrets}
    found = {(r.id, tuple(way), str(other)) for r, way, _word, other in f.cuts
             if any(worked.is_worked(f.place.rooms[one]) for one in (r.id, str(other)) if one in f.place.rooms)} if hidden else set()
    crowned = [(((box[0] + box[2]) / 2.0, (box[1] + box[3]) / 2.0), (box, height)) for box, height in f.crowns]
    out = []
    for k, step, other, _radius, (x, y) in fields.level_ways(f.place, f.storey):
        if other is not None and (k, step, other.id) in hidden - found:
            continue
        r, i = f.place.rooms[k], at[k]
        j = at.get(other.id, -1) if other is not None else -1
        window = fields.window_of(framed, k, step, other)
        crown = next((row for (cx, cy), row in crowned if window is not None and abs(cx - x) + abs(cy - y) < 1e-6), None)
        if crown is None and (window is not None or j < 0):
            continue
        cut = Cut(i, j, step, x, y, mouth(f, r, step, x, y, window, j), 0.0, 0.0, crown)
        here, there = (tall[i], tall[j]) if over is None else (over(i, x, y), over(j, x, y) if j >= 0 else 0.0)
        low = min(([] if crown is None else [crown[1]]) + ([] if j < 0 else [there]))
        if here - low <= (WORKED_BELOW if worked.is_worked(r) else WELL_BELOW):
            continue
        if not on_grid(f, cut):
            continue
        half = r.half[1] if step[0] else r.half[0]
        cut = open_between(f, cut, half)
        if cut is None or pierced(f, cut):
            continue
        if j >= 0 and there < here:
            others = beside(f, cut, half)
            if not any(pierced(f, other) for other in others):
                out += [cut, *others]
        elif not reached(f, cut, half, np.arange(max(cut.deep - SCAN, 0.0), -cut.deep, -SCAN), -2.0 * half, cut.lo) \
                and not reached(f, cut, half, np.arange(max(cut.deep - SCAN, 0.0), -cut.deep, -SCAN), cut.hi, 2.0 * half):
            out.append(cut)
    return list(dict.fromkeys(out))


def on_grid(f, cut):
    """Whether a cut stands on the field's plan, its mouth and its crossing."""
    xs, ys = f.grid()
    px, py = cut.at(np.array([cut.deep, 0.0]), np.zeros(2))
    return bool(((px > xs[1]) & (px < xs[-2]) & (py > ys[1]) & (py < ys[-2])).all())


def mouth(f, r, step, x, y, window, j):
    """How far into room `r` a way's passage reaches from its crossing."""
    if window is not None:
        band = max(float(window.get("depth") or 0.0) / 2.0, fields.RIB_HALF)
        return band if j >= 0 or worked.keeps_size(r) else 2.0 * band
    d = np.arange(0.0, r.half[0] if step[0] else r.half[1], SCAN)
    px, py = x - step[0] * d, y - step[1] * d
    ring, *shape = f.shape(r)
    rows, blocks = (fields.ring_rows, fields.columns([shape[:3]], 3)) if ring else (fields.rect_rows, fields.rects([shape]))
    inside = fields.nearest(rows, blocks, px, py) < 0.0
    return float(d[np.argmax(inside)]) if inside.any() else 0.0


def solid_at(f, px, py):
    """The field at plan points as the plan mesh draws it (mesh.plan_of(), outline.drawn()), its hidden ways uncut, as the tiles have it, but beside rooms of worked stone. The
    mouths are read off the rock that is built: a sliver too thin for the plan's grid parts no mouth in two. In the walls of worked stone the
    mesh has the field's own corners (worked.cornered()), so there the field itself is read."""
    xs, ys = f.grid()
    beside = any(worked.is_worked(r) for r in f.members)
    drawn = outline.drawn(lambda x, y: f.distance(x, y, beside), (xs[0], ys[0]), fields.GRID, px, py)
    if not beside:
        return drawn
    return np.where(np.abs(f.worked_off(px, py)) <= fields.RIB_HALF + SCAN, f.distance(px, py, True), drawn)


def hollows(f, cut, reach):
    """[(from, to)] along the side at a cut's mouth, `reach` to either side of it: the stretches of hollow rock closes on both sides."""
    along = np.arange(-reach, reach + SCAN, SCAN)
    solid = np.flatnonzero(solid_at(f, *cut.at(max(cut.deep - SCAN, 0.0), along)) >= 0.0)
    return [(float(along[a]), float(along[b])) for a, b in pairwise(solid) if b > a + 1]


def pierced(f, cut):
    """Whether the opening of a way up lies across the line of a `cut`'s mouth: the way rises through both roofs there, and a wall between them
    would hang in it. A hidden way too, found or not: the tiles round its patch and the patch have one roof (mesh.brow_cuts()). Nor is there a
    wall between the roofs where a hidden way, once found, opens the rock that holds it (opened_by_hidden())."""
    from bake.cave_shell import ways
    if opened_by_hidden(f, cut):
        return True
    ends_x, ends_y = cut.at(cut.deep, np.array([cut.lo, cut.hi]))
    grow = ways.OPENING_WOBBLE
    return any(ends_x.min() < x1 + grow and ends_x.max() > x0 - grow and ends_y.min() < y1 + grow and ends_y.max() > y0 - grow
               for _k, (x0, y0, x1, y1) in ways.up_boxes(f.place, f.storey, hidden=True))


def opened_by_hidden(f, cut):
    """Whether the storey's hidden ways, all found (rooms.Place.found()), change the hollow along the line of a `cut`'s mouth or
    in the rock as far as fields.GRID past its two ends, where the brow stands."""
    known = f.kept("known", lambda: known_field(f))
    if known is None:
        return False
    line = cut.at(cut.deep, np.arange(cut.lo - fields.GRID, cut.hi + fields.GRID, SCAN))
    return bool(((solid_at(f, *line) < 0.0) != (solid_at(known, *line) < 0.0)).any())


def known_field(f):
    from bake.cave_shell import secrets
    hidden = secrets.hidden_ways(f.place, f.storey)
    return fields.StoreyField(f.place.found(hidden), f.storey) if hidden else None


def closed(f, cut, half):
    """A `cut` with the two ends of the hollow along the side at its mouth, which may bulge past the room's side: it is followed as far as the
    middle of a room beside it. None where it runs on there, or is wider than the room's whole side: that hollow is no mouth of the room, the
    rooms beside it run together in it."""
    return next((cut._replace(lo=lo, hi=hi) for lo, hi in hollows(f, cut, 2.0 * half) if lo < 0.0 < hi and hi - lo <= 2.0 * half), None)


def open_between(f, cut, half):
    """A `cut` with the two ends of its mouth (closed()). Where a bare one's hollow runs on at the line the room's own begins at, or
    a way up opens there (pierced()), its mouth is the neck behind that line: where the way is narrowest between there and the crossing. None where the way is shut, or open to a side all
    along."""
    d = np.arange(0.0, cut.deep + SCAN, SCAN)
    if (solid_at(f, *cut.at(d, 0.0 * d)) >= 0.0).any():
        return None
    mouth = closed(f, cut, half)
    if cut.crown is not None or (mouth is not None and not pierced(f, mouth)):
        return mouth
    necks = [closed(f, cut._replace(deep=float(deep)), half) for deep in d[d < cut.deep][::-1]]
    return min((neck for neck in necks if neck is not None and not pierced(f, neck)), key=lambda neck: round((neck.hi - neck.lo) / SCAN), default=None)


def beside(f, cut, half):
    """[Cut] of the other hollows through the rock a `cut` opens, between the same two rooms: bare mouths on the line of its own, followed as
    open_between() does. One that does not meet the cut's own mouth again in the room (reached()) is a bay in the passage's wall, no mouth."""
    other, side = f.members[cut.other], 1 if cut.step[0] else 0
    d = np.arange(-SCAN, cut.deep + SCAN, SCAN)
    out = []
    for lo, hi in hollows(f, cut, 2.0 * half):
        middle = (lo + hi) / 2.0
        at = cut.at(0.0, middle)
        px, py = cut.at(*np.meshgrid(d, np.arange(lo + SCAN, hi, SCAN), indexing="ij"))
        through = (solid_at(f, px, py) < 0.0).all(axis=0).any()
        if lo < 0.0 < hi or not through or abs(at[side] - other.centre[side]) >= other.half[side]:
            continue
        if reached(f, cut, half, np.arange(max(cut.deep - SCAN, 0.0), cut.deep + half, SCAN), lo, hi):
            out.append(cut._replace(x=float(at[0]), y=float(at[1]), lo=lo - middle, hi=hi - middle, crown=None))
    return out


def reached(f, cut, half, d, lo, hi):
    """Whether the hollow along the side between `lo` and `hi` meets a `cut`'s own mouth over the lines `d` into the room, the mouth's first:
    those before it tell whether the two meet in the room, those behind it whether they meet in the passage."""
    along = np.arange(-2.0 * half, 2.0 * half, SCAN)
    px, py = cut.at(*np.meshgrid(d, along, indexing="ij"))
    hollow = solid_at(f, px, py) < 0.0
    met = np.zeros(hollow.shape, bool)
    met[0] = hollow[0] & (along > cut.lo) & (along < cut.hi)
    while True:
        more = met.copy()
        more[1:] |= met[:-1]
        more[:-1] |= met[1:]
        more[:, 1:] |= met[:, :-1]
        more[:, :-1] |= met[:, 1:]
        more &= hollow
        if (more == met).all():
            return bool(met[0, (along > lo) & (along < hi)].any())
        met = more


def passage_at(found, px, py):
    """The index of the cut in whose passage each plan point lies, -1 for none."""
    way = np.full(np.shape(px), -1)
    for k, cut in enumerate(found):
        d, along = cut.seen(px, py)
        way = np.where((d < cut.deep) & (d >= 0.0 if cut.other >= 0 else d > -rooms.CELL) & (along > cut.lo) & (along < cut.hi), k, way)
    return way


def before(cut):
    """The `way` of a plan point that stands on the brow of cut `cut` itself, in the room in front of it, wherever the point is moved to."""
    return -2 - cut


def roofed_by(found, way, own):
    """The room whose roof stands over each plan point: past a brow the lower one, on it (before()) the high one, else the one whose cell it
    lies in (`own`)."""
    named = np.array([cut.other for cut in found] + [cut.room for cut in reversed(found)] + [-1])[way]
    return np.where(named >= 0, named, own)


def across(found, px, py, way):
    """Plan points with those of a passage (`way`) put on their crossing, square to it: where its ceiling is read."""
    px, py = np.array(px, float), np.array(py, float)
    for k, cut in enumerate(found):
        if cut.other >= 0 and (way == k).any():
            mine = way == k
            d = np.maximum(cut.seen(px[mine], py[mine])[0], 0.0)
            px[mine], py[mine] = px[mine] + cut.step[0] * d, py[mine] + cut.step[1] * d
    return px, py


def edges_of(tri):
    """(each triangle's three edges as sorted point pairs, a row an edge; the triangle of each)."""
    e = np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), axis=1)
    return e, np.tile(np.arange(len(tri)), 3)


def crossed(a, b, p, q):
    """Which of the edges `p` to `q` [(x, y)] the straight line from `a` to `b` meets between its ends, an edge's own ends counted in."""
    def side(u, v, w):
        return (v[..., 0] - u[..., 0]) * (w[..., 1] - u[..., 1]) - (v[..., 1] - u[..., 1]) * (w[..., 0] - u[..., 0])
    return (side(a, b, p) * side(a, b, q) <= 0.0) & (side(p, q, a) * side(p, q, b) <= 0.0)


def beyond(a, b, p, q):
    """Which of the edges `p` to `q` lie on the straight line from `a` to `b` itself, wholly past one of its ends: crossed() counts them in, though
    a wall that runs straight on beside its opening is not in the way of a line across it."""
    way = np.asarray(b, float) - a
    size = max(float(way @ way), 1e-18)
    (along_p, off_p), (along_q, off_q) = (((v - a) @ way / size, ((v - a) @ np.array([-way[1], way[0]])) / size) for v in (p, q))
    on_line = np.maximum(np.abs(off_p), np.abs(off_q)) <= ON_LINE
    return on_line & ((np.maximum(along_p, along_q) < 0.0) | (np.minimum(along_p, along_q) > 1.0))


def hollow_at(at, pts, rim):
    """Whether a plan point lies within the outline, `rim` its edges as pairs of `pts`."""
    (ax, ay), (bx, by) = pts[rim[:, 0]].T, pts[rim[:, 1]].T
    over = (ay > at[1]) != (by > at[1])
    return bool((ax[over] + (at[1] - ay[over]) / (by[over] - ay[over]) * (bx[over] - ax[over]) > at[0]).sum() % 2)


def ends_of(cut, pts, rings, stood, straight=False):
    """The outline's points nearest a cut's two ends with nothing but hollow on the straight line between them (hollow_at(): a line through
    nothing but rock crosses no wall either); None where there are none.
    `stood` [(start, end)]: the brows already laid. Where two mouths meet at a room's corner the later brow ends on a point of its own past
    the other's, so that the two lines neither cross nor share an end and a stretch of the room's wall stands between them. `straight`: the storey
    has walls of worked stone, which run on in the line itself (beyond())."""
    fore = np.concatenate(rings)
    rim = np.stack([fore, np.concatenate([np.roll(ring, -1) for ring in rings])], axis=1)
    reach = max(cut.hi - cut.lo, rooms.CELL / 4)
    d, along = cut.seen(pts[fore, 0], pts[fore, 1])
    near = (np.abs(d - cut.deep) < reach) & (along > cut.lo - reach) & (along < cut.hi + reach)
    fore, d, along = fore[near], d[near], along[near]
    low, high = np.flatnonzero(along < 0.0), np.flatnonzero(along > 0.0)
    if not len(low) or not len(high):
        return None
    taken = np.array(stood, int).reshape(-1, 2)
    walls = np.concatenate([rim, taken])
    far = np.hypot(d[low] - cut.deep, along[low] - cut.lo)[:, None] + np.hypot(d[high] - cut.deep, along[high] - cut.hi)[None, :]
    for pick in np.argsort(far, axis=None, kind="stable"):
        i, j = np.unravel_index(pick, far.shape)
        start, end = int(fore[low[i]]), int(fore[high[j]])
        others = walls[~np.isin(walls, (start, end)).any(axis=1)]
        line = pts[start], pts[end], pts[others[:, 0]], pts[others[:, 1]]
        if not np.isin(taken, (start, end)).any() and not (crossed(*line) & ~(beyond(*line) if straight else np.zeros(len(others), bool))).any() \
                and hollow_at((pts[start] + pts[end]) / 2.0, pts, rim):
            return start, end
    return None


def laid(found, pts, tri, rings, straight=False):
    """([Laid], the cut each plan point's roof belongs to the passage of, -1 for none, points, triangles, the triangle each was cut from):
    the storey's cuts on its plan mesh, `rings` the outline's loops. A brow runs straight between the outline's points nearest the mouth's
    two ends, and the triangles it crosses are cut along it (outline.slit()); the narrowest mouth is laid first, so that a wide one that reaches
    round a room's corner ends before the neck beside it instead of closing it off. The points past the crossing are the passage's too, unless the
    room across has a brow of its own there: read off where the walls moved them, some would stand in the high room and take its ceiling."""
    chains, from_ = [], np.arange(len(tri))
    fixed = np.zeros(len(pts), bool)
    fixed[np.concatenate(rings) if len(rings) else []] = True
    for k in sorted(range(len(found)), key=lambda k: found[k].hi - found[k].lo):
        cut = found[k]
        ends = ends_of(cut, pts, rings, [(chain[0], chain[-1]) for _k, chain in chains], straight) if len(rings) else None
        if ends is None:
            continue
        pts, tri, parents, chain = outline.slit(pts, tri, *ends, fixed)
        from_ = from_[parents]
        fixed = np.concatenate([fixed, np.zeros(len(pts) - len(fixed), bool)])
        fixed[chain] = True
        chains.append((k, chain))
    chains.sort(key=lambda row: row[0])
    way = passage_at(found, pts[:, 0], pts[:, 1])
    out = []
    walls = np.concatenate([np.zeros((0, 2), int)] + [np.stack([chain[:-1], chain[1:]], axis=1) for _k, chain in chains])
    centre = pts[tri].mean(axis=1) if len(tri) else np.zeros((0, 2))
    for k, chain in chains:
        cut = found[k]
        d, along = cut.seen(centre[:, 0], centre[:, 1])
        near = np.flatnonzero((d > -rooms.CELL / 4) & (d < cut.deep + 3.0) & (along > cut.lo - 3.0) & (along < cut.hi + 3.0))
        edges, owner = edges_of(tri[near])
        behind = flooded(pts, tri[near], edges, owner, chain, walls)
        if behind is None:
            continue
        mine = near[behind[(d[near][behind] >= 0.0) | (cut.other < 0) | np.isin(tri[near[behind]], chain).any(axis=1)]]
        points = np.unique(tri[near[behind]])
        parted = any((other.x, other.y, other.room) == (cut.x, cut.y, cut.other) for other in found)
        way[way == k] = -1
        way[points[cut.seen(pts[points, 0], pts[points, 1])[0] >= 0.0] if parted else points] = k
        way[chain] = -1
        out.append(Laid(k, chain, mine))
    return out, way, pts, tri, from_


def flooded(pts, tri, edges, owner, chain, walls):
    """The triangles of `tri` on the passage's side of a brow's `chain`, reached from it without crossing it or another brow (`walls`, the
    edges of all); None where they run round to the room's side."""
    key = edges[:, 0] * len(pts) + edges[:, 1]
    walls = np.sort(walls, axis=1)
    barred = walls[:, 0] * len(pts) + walls[:, 1]
    own = np.sort(np.stack([chain[:-1], chain[1:]], axis=1), axis=1)
    centre = pts[tri].mean(axis=1)
    behind, front = np.zeros(len(tri), bool), np.zeros(len(tri), bool)
    for a, b, wall in zip(chain[:-1], chain[1:], own[:, 0] * len(pts) + own[:, 1], strict=True):
        for t in owner[key == wall]:
            side = (pts[b, 0] - pts[a, 0]) * (centre[t, 1] - pts[a, 1]) - (pts[b, 1] - pts[a, 1]) * (centre[t, 0] - pts[a, 0])
            (front if side > 0 else behind)[t] = True
    free = ~np.isin(key, barred)
    order = np.argsort(key[free], kind="stable")
    held, tris = key[free][order], owner[free][order]
    pair = np.flatnonzero(held[1:] == held[:-1])
    one, two = tris[pair], tris[pair + 1]
    while True:
        more = behind.copy()
        more[two[behind[one]]] = True
        more[one[behind[two]]] = True
        if (more == behind).all():
            break
        behind = more
    return None if (behind & front).any() else np.flatnonzero(behind)


def seam(left, right):
    """The triangles between two upright columns of points, `left` and `right` [(point, share of the column's height)] from foot to head,
    wound as mesh.quads()' (the next column on the right)."""
    out, i, j = [], 0, 0
    while i < len(left) - 1 or j < len(right) - 1:
        if j == len(right) - 1 or (i < len(left) - 1 and left[i + 1][1] <= right[j + 1][1]):
            out.append((left[i][0], right[j][0], left[i + 1][0]))
            i += 1
        else:
            out.append((right[j][0], right[j + 1][0], left[i][0]))
            j += 1
    return out
