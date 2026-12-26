"""The brows of a storey: where a level way's passage lies well under a room's ceiling, the room's own wall goes on over the passage's
mouth, from the passage's roof up to the room's (FEAT.754). One rule for a framed opening and for a bare neck between a high room and a
low one, read off the field's heights: which mouths have a brow (cuts()), which points lie in the passage behind it (passage_at()), the
line of the roof's mesh the brow stands on (laid()) and the seam between two columns of the wall that count their rows apart (seam())."""
from __future__ import annotations

import heapq
from typing import NamedTuple

import numpy as np

from bake.cave_shell import field as fields, rooms

SCAN = 0.05
WELL_BELOW = fields.LINTEL_IN


class Cut(NamedTuple):
    """One mouth with a brow: its room and the room across (-1: none on the storey) by their place among the storey's, the way's step out of
    the room, its crossing, how far into the room the mouth lies, its two ends along the side, its frame's crown (fields.crowns()) or None."""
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


def cuts(f, tall):
    """[Cut] of the storey, `tall` its rooms' heights: each open level way's mouth whose passage is more than WELL_BELOW lower than the
    room. A framed one's mouth is its band's face, a bare one's where the room's own hollow begins; a hidden way is closed rock and has
    none, nor has a mouth no rock closes on both sides."""
    at = {r.id: i for i, r in enumerate(f.members)}
    framed = fields.framed_by_side(f.place)
    crowned = [(((box[0] + box[2]) / 2.0, (box[1] + box[3]) / 2.0), (box, height)) for box, height in f.crowns]
    out = []
    for k, step, other, _radius, (x, y) in fields.level_ways(f.place, f.storey):
        r, i = f.place.rooms[k], at[k]
        j = at.get(other.id, -1) if other is not None else -1
        window = fields.window_of(framed, k, step, other)
        crown = next((row for (cx, cy), row in crowned if window is not None and abs(cx - x) + abs(cy - y) < 1e-6), None)
        if crown is None and (window is not None or j < 0):
            continue
        low = min(([] if crown is None else [crown[1]]) + ([] if j < 0 else [tall[j]]))
        if tall[i] - low <= WELL_BELOW:
            continue
        cut = Cut(i, j, step, x, y, mouth(f, r, step, x, y, window, j), 0.0, 0.0, crown)
        ends = open_between(f, cut, r.half[1] if step[0] else r.half[0])
        if ends is not None:
            out.append(cut._replace(lo=ends[0], hi=ends[1]))
    return list(dict.fromkeys(out))


def mouth(f, r, step, x, y, window, j):
    """How far into room `r` a way's passage reaches from its crossing."""
    if window is not None:
        band = max(float(window.get("depth") or 0.0) / 2.0, fields.RIB_HALF)
        return band if j >= 0 else 2.0 * band
    d = np.arange(0.0, r.half[0] if step[0] else r.half[1], SCAN)
    px, py = x - step[0] * d, y - step[1] * d
    ring, *shape = f.shape(r)
    if ring:
        inside = fields.nearest(fields.ring_rows, fields.columns([shape[:3]], 3), px, py) < 0.0
    else:
        inside = fields.nearest(fields.rect_rows, fields.rects([shape]), px, py) < 0.0
    return float(d[np.argmax(inside)]) if inside.any() else 0.0


def open_between(f, cut, half):
    """The two ends of the hollow along the side at a cut's mouth, as the tiles have the field; None where the way there is closed or the
    hollow runs on past the room's side."""
    d = np.arange(0.0, cut.deep + SCAN, SCAN)
    if (f.distance(*cut.at(d, 0.0 * d), False) >= 0.0).any():
        return None
    along = np.arange(-half, half + SCAN, SCAN)
    solid = f.distance(*cut.at(max(cut.deep - SCAN, 0.0), along), False) >= 0.0
    low, high = along[solid & (along < 0.0)], along[solid & (along > 0.0)]
    return (float(low[-1]), float(high[0])) if len(low) and len(high) else None


def passage_at(found, px, py):
    """The index of the cut in whose passage each plan point lies, -1 for none."""
    way = np.full(np.shape(px), -1)
    for k, cut in enumerate(found):
        d, along = cut.seen(px, py)
        way = np.where((d < cut.deep) & (d >= 0.0 if cut.other >= 0 else d > -rooms.CELL) & (along > cut.lo) & (along < cut.hi), k, way)
    return way


def across(found, px, py, way):
    """Plan points with those of a passage (`way`) put on the far side of their crossing, square to it: where its ceiling is read."""
    px, py = np.array(px, float), np.array(py, float)
    for k, cut in enumerate(found):
        if cut.other >= 0 and (way == k).any():
            mine = way == k
            d = np.maximum(cut.seen(px[mine], py[mine])[0], 0.0) + SCAN
            px[mine], py[mine] = px[mine] + cut.step[0] * d, py[mine] + cut.step[1] * d
    return px, py


def edges_of(tri):
    """(each triangle's three edges as sorted point pairs, a row an edge; the triangle of each)."""
    e = np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), axis=1)
    return e, np.tile(np.arange(len(tri)), 3)


def path(pts, edges, start, end, inner):
    """The points of the shortest way along `edges` from `start` to `end` over `inner` points alone, held to the straight line between
    them, never two sides of one triangle in a row (on the line that triangle had no width); None where there is none."""
    a, b = pts[start], pts[end]
    span = np.maximum(np.hypot(*(b - a)), 1e-9)
    side = (b - a) / span
    off = np.abs((pts[:, 0] - a[0]) * side[1] - (pts[:, 1] - a[1]) * side[0])
    near = {}
    for u, v in edges:
        if all(p in (start, end) or inner[p] for p in (u, v)) and not {u, v} == {start, end}:
            size = float(np.hypot(*(pts[u] - pts[v]))) * (1.0 + float(off[u] + off[v]) / 2.0)
            near.setdefault(int(u), []).append((int(v), size))
            near.setdefault(int(v), []).append((int(u), size))
    best, before, todo = {start: 0.0}, {}, [(0.0, start)]
    while todo:
        far, u = heapq.heappop(todo)
        if u == end:
            break
        if far > best[u]:
            continue
        for v, size in near.get(u, []):
            if far + size < best.get(v, np.inf):
                best[v], before[v] = far + size, u
                heapq.heappush(todo, (far + size, v))
    if end not in before:
        return None
    out = [end]
    while out[-1] != start:
        out.append(before[out[-1]])
    out = out[::-1]
    i = 0
    while i < len(out) - 2:
        beside = {v for v, _size in near[out[i]]}
        last = max(k for k in range(i + 1, len(out)) if out[k] in beside)
        out[i + 1:last] = []
        i += 1
    return np.array(out)


def laid(found, pts, tri, rings):
    """([Laid], the cut each plan point's roof belongs to the passage of, -1 for none) of the storey's cuts on its plan mesh, `rings` the
    outline's loops: a brow runs along the mesh's own edges between the outline's points nearest the mouth's two ends."""
    way = passage_at(found, pts[:, 0], pts[:, 1])
    line = np.unique(np.concatenate(rings)) if len(rings) else np.zeros(0, np.int64)
    inner = np.ones(len(pts), bool)
    inner[line] = False
    out, taken = [], set()
    centre = pts[tri].mean(axis=1) if len(tri) else np.zeros((0, 2))
    for k, cut in enumerate(found):
        d, along = cut.seen(centre[:, 0], centre[:, 1])
        near = np.flatnonzero((d > -rooms.CELL / 4) & (d < cut.deep + 3.0) & (along > cut.lo - 3.0) & (along < cut.hi + 3.0))
        if not len(near) or not len(line):
            continue
        ends = [cut.at(cut.deep, at) for at in (cut.lo, cut.hi)]
        start, end = (int(line[np.argmin(np.hypot(pts[line, 0] - x, pts[line, 1] - y))]) for x, y in ends)
        edges, owner = edges_of(tri[near])
        chain = path(pts, np.unique(edges, axis=0), start, end, inner) if start != end else None
        if chain is None or len(chain) < 3 or taken & set(chain.tolist()):
            continue
        behind = flooded(pts, tri[near], edges, owner, chain)
        if behind is None:
            continue
        taken |= set(chain.tolist())
        mine = near[behind[(d[near][behind] >= 0.0) | (cut.other < 0) | np.isin(tri[near[behind]], chain).any(axis=1)]]
        points = np.unique(tri[mine])
        way[way == k] = -1
        way[points[(cut.seen(pts[points, 0], pts[points, 1])[0] >= 0.0) | (cut.other < 0)]] = k
        way[chain] = -1
        out.append(Laid(k, chain, mine))
    return out, way


def flooded(pts, tri, edges, owner, chain):
    """The triangles of `tri` on the passage's side of a brow's `chain`, reached from it without crossing it; None where they run round to
    the room's side."""
    key = edges[:, 0] * len(pts) + edges[:, 1]
    barred = np.sort(np.stack([chain[:-1], chain[1:]], axis=1), axis=1)
    barred = barred[:, 0] * len(pts) + barred[:, 1]
    centre = pts[tri].mean(axis=1)
    behind, front = np.zeros(len(tri), bool), np.zeros(len(tri), bool)
    for a, b, wall in zip(chain[:-1], chain[1:], barred, strict=True):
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
