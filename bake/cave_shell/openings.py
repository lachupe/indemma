"""The openings declared in a hall's plan (cave_shell_pilot.json `isles`: name -> `openings` [row]): a hole in the hall's wall toward one side of
its rectangle, with rock closed above and beside it. A row is {name, side: north | east | south | west, at, width, height, head, thickness}:
`at` the middle of the opening in units along that side from the rectangle's south west corner, `height` over its sill, `head` the radius its
top corners are rounded by, `thickness` the most rock it goes through (the hall's outline must stand that near the side or nearer, and
LEAST_ROCK off it or farther). `sill` raises it, units over the hall's floor: "street", the floor of the
street a storey over the hall all along its width, or [west or south end, the other end]; the wall under it stays whole and its sill is a floor
from the wall's face to the side. `recess` carries it on that many units beyond the side and closes it there;
`open_above` {end: east | north | west | south, height} leaves that end of the recess open over that height beyond the side. `parapet` asks
for one along the lip of its sill's floor (lips()). The wall is cut
along the declared shape, never inside it (ROUGH only widens it), and the reveal is built on the cut's own points (lined()). A way out of a
hall room through an opening has no tunnel of its own in the field (covers()): the opening is its way."""
from __future__ import annotations

from typing import NamedTuple

import numpy as np

from bake.shared.noise import value_noise

SIDES = {"north": ((0, 1), (1.0, 0.0), (0.0, 1.0)), "east": ((1, 0), (0.0, 1.0), (1.0, 0.0)),
         "south": ((0, 0), (1.0, 0.0), (0.0, -1.0)), "west": ((0, 0), (0.0, 1.0), (-1.0, 0.0))}
ENDS = {"north": ("west", "east"), "south": ("west", "east"), "east": ("south", "north"), "west": ("south", "north")}
FACING = {"north": "south", "south": "north", "east": "west", "west": "east"}
KEYS = {"name", "side", "at", "width", "height", "head", "thickness"}
MORE = {"sill", "recess", "open_above", "parapet", "why"}
LEAST_ROCK = 0.5
MOST_ROCK = 8.0
LEAST_WIDE, LEAST_HIGH = 2.0, 2.5
MOST_RECESS = 24.0
SLAB_PAST = 2.0
ROUGH = 0.45
LAP = 0.1
STEP = 1.0
CALM_NEAR, CALM_FAR = 3.0, 9.0
HALVINGS = 24
SAME = 0.05
SPIKE, FOOT_SPIKE = 0.04, 0.2
ON_EDGE = 1e-3
EPS = 1e-9
LIP_BACK, LIP_STATION, LIP_LEVEL = 0.25, 1.0, 0.05
SIDE_STATION = 0.1
STREET = "street"


class Opening(NamedTuple):
    name: str
    start: tuple
    along: tuple
    out: tuple
    at: float
    width: float
    height: float
    head: float
    thickness: float
    sill: tuple
    recess: float
    open_end: int
    open_over: float
    parapet: bool = False


def of_rows(hall, rows, box, outline, dark, street=None):
    """The Openings of a hall's `rows`, checked against its rectangle `box`, its plan `outline` [(x, y)] and its `dark` height; `street(o, x, y)` is the
    street's floor over the hall's at the points (x, y) of the line of `o`'s side."""
    out = []
    for row in rows:
        made = of_row(hall, row, box, dark, street)
        for other in out:
            if other.name == made.name:
                refuse(hall, made.name, "is named twice")
            if other.out == made.out and abs(other.at - made.at) < (other.width + made.width) / 2.0:
                refuse(hall, made.name, "overlaps the opening %s" % other.name)
        s = np.linspace(made.at - made.width / 2.0, made.at + made.width / 2.0, int(np.ceil(made.width / 0.25)) + 1)
        deep = rock_depth(made, outline, s)
        if not ((deep >= LEAST_ROCK) & (deep <= made.thickness)).all():
            refuse(hall, made.name, "finds the hall's wall %.1f to %.1f off its side, not %.1f to %.1f" % (deep.min(), deep.max(), LEAST_ROCK, made.thickness))
        out.append(made)
    return tuple(out)


def refuse(hall, name, why):
    raise ValueError("isles %s: the opening %s %s" % (hall, name, why))


def onto(o):
    """Whether opening `o` lets the hall be seen into from a storey over its floor: it stands on a sill, or its recess is open above."""
    return bool(o.sill) or o.open_end != 0


def of_row(hall, row, box, dark, street=None):
    name = str(row.get("name") or "without a name")
    if KEYS - set(row) or set(row) - KEYS - MORE or not row["name"]:
        refuse(hall, name, "wants %s, and may have %s" % (", ".join(sorted(KEYS)), ", ".join(sorted(MORE))))
    if row["side"] not in SIDES:
        refuse(hall, name, "is on no side of %s" % ", ".join(SIDES))
    corner, along, out = SIDES[row["side"]]
    start = (box[2] if corner[0] else box[0], box[3] if corner[1] else box[1])
    length = box[2] - box[0] if along[0] else box[3] - box[1]
    try:
        at, width, height, head, thickness = (float(row[key]) for key in ("at", "width", "height", "head", "thickness"))
        if row.get("sill") == STREET:
            stations = np.linspace(at - width / 2.0, at + width / 2.0, int(np.ceil(width / STEP)) + 1)
            x, y = (start[k] + along[k] * stations for k in (0, 1))
            sill = tuple(zip(stations.tolist(), np.asarray(street((start, along, out), x, y), float).tolist(), strict=True))
        else:
            low, high = (float(v) for v in row.get("sill", (0.0, 0.0)))
            sill = ((at - width / 2.0, low), (at + width / 2.0, high)) if (low, high) != (0.0, 0.0) else ()
        heights = [h for _, h in sill] or [0.0]
        low, high = min(heights), max(heights)
        recess = float(row.get("recess", 0.0))
        end, over = 0, 0.0
        if "open_above" in row:
            end = (-1, 1)[ENDS[row["side"]].index(row["open_above"]["end"])]
            over = float(row["open_above"]["height"])
    except (KeyError, TypeError, ValueError) as error:
        raise ValueError("isles %s: the opening %s has a value that is not as a row wants it" % (hall, name)) from error
    if not (width >= LEAST_WIDE and height >= LEAST_HIGH):
        refuse(hall, name, "is %.1f wide and %.1f high, less than %.1f by %.1f" % (width, height, LEAST_WIDE, LEAST_HIGH))
    if at - width / 2.0 < 0.0 or at + width / 2.0 > length:
        refuse(hall, name, "leaves its side, %.1f long" % length)
    if not 0.0 <= head <= min(width / 2.0, height):
        refuse(hall, name, "has a head of %.1f, past half its width or its height" % head)
    if not LEAST_ROCK <= thickness <= MOST_ROCK:
        refuse(hall, name, "has %.1f of rock, not %.1f to %.1f" % (thickness, LEAST_ROCK, MOST_ROCK))
    if not np.isfinite(heights).all():
        refuse(hall, name, "has a sill on the street where no room stands")
    if low < 0.0 or (sill and low <= 0.0):
        refuse(hall, name, "has a sill that is not wholly on the floor or wholly over it")
    if max(low, high) + height + ROUGH >= dark:
        refuse(hall, name, "reaches the hall's dark at %.1f" % dark)
    if not 0.0 <= recess <= MOST_RECESS or (recess and low > 0.0):
        refuse(hall, name, "has a recess that is past %.1f or behind a sill" % MOST_RECESS)
    if end and not (recess and 0.0 < over < height):
        refuse(hall, name, "is open above a height only in a recess, between its floor and its head")
    parapet = row.get("parapet", False)
    if parapet not in (False, True) or (parapet and not low > 0.0):
        refuse(hall, name, "has a parapet, true or false, only over a sill")
    return Opening(name, start, along, out, at, width, height, head, thickness, sill, recess, end, over, bool(parapet))


def placed(o, x, y):
    """(units along the side, units beyond it) of plan points."""
    px, py = x - o.start[0], y - o.start[1]
    return px * o.along[0] + py * o.along[1], px * o.out[0] + py * o.out[1]


def rock_depth(o, outline, s):
    """How far inside the side the hall's outline stands at `s` along it; without end where it does not."""
    a = np.array(outline, float)
    b = np.roll(a, -1, axis=0)
    (sa, da), (sb, db) = placed(o, a[:, 0], a[:, 1]), placed(o, b[:, 0], b[:, 1])
    out = np.full(len(s), np.inf)
    for i, at in enumerate(s):
        cross = ((sa - at) * (sb - at) <= 0.0) & (sa != sb)
        deep = -(da[cross] + (db[cross] - da[cross]) * (at - sa[cross]) / (sb[cross] - sa[cross]))
        if len(deep):
            out[i] = deep.min()
    return out


def sill_at(o, s):
    if not o.sill:
        return np.zeros(np.shape(s))
    at, height = zip(*o.sill, strict=True)
    return np.interp(s, at, height)


def within(o, s, rise):
    """How far points `s` along the side and `rise` over the hall's floor lie inside the opening's shape, negative outside it: never less than
    the declared shape, its jambs and head widened by up to ROUGH."""
    top = sill_at(o, s) + o.height
    side = o.width / 2.0 - np.abs(s - o.at)
    under = top - rise
    round_x, round_y = o.head - side, o.head - under
    corner = (round_x > 0.0) & (round_y > 0.0)
    out = np.where(corner, o.head - np.hypot(np.maximum(round_x, 0.0), np.maximum(round_y, 0.0)), np.minimum(side, under))
    out = out + ROUGH * value_noise(s / 1.7 + o.at, rise / 1.3)
    if o.sill:
        out = np.minimum(out, rise - sill_at(o, s))
    return out


def fronts(halls, faced):
    out = []
    for hall in halls:
        box = hall.boxes[0]
        for way in sorted({o.out for o in hall.openings if o.sill}):
            row = [o for o in hall.openings if o.out == way and o.sill]
            o = row[0]
            s = np.arange(0.0, (box[2] - box[0] if o.along[0] else box[3] - box[1]) + SIDE_STATION, SIDE_STATION)
            deep = rock_depth(o, hall.outline, s)
            edges = np.flatnonzero(np.diff(np.concatenate([[False], np.isfinite(deep) & (deep > 0.0), [False]]).astype(int)))
            runs = [(s[a], s[b - 1]) for a, b in edges.reshape(-1, 2)]
            for side in faced:
                (sa, da), (sb, db) = placed(o, side[0], side[1]), placed(o, side[2], side[3])
                if max(abs(da), abs(db)) < LAP:
                    low, high = min(sa, sb), max(sa, sb)
                    runs = [(a, b) for left, right in runs for a, b in ((left, min(right, low)), (max(left, high), right)) if b - a > SIDE_STATION]
            for a, b in runs:
                if any(a < other.at < b for other in row):
                    x0, y0, x1, y1 = (float(o.start[k % 2] + o.along[k % 2] * at) for k, at in enumerate((a, a, b, b)))
                    out.append(((-way[0], -way[1]), (x0, y0, x1, y1)))
    return out


def covers(halls, x, y, step):
    """Whether the way out across the side point (x, y) along `step` goes through an opening of `halls`."""
    for hall in halls:
        for o in hall.openings:
            s, d = placed(o, x, y)
            if (int(o.out[0]), int(o.out[1])) == (int(step[0]), int(step[1])) and abs(d) < LAP and abs(s - o.at) < o.width / 2.0:
                return True
    return False


def calm(halls, x, y):
    """The share of a face's drift off its line (isles.upper(), a built side's relief) kept at plan points: none by an opening, whose face
    stands as its row says."""
    out = np.ones(len(x))
    for hall in halls:
        for o in hall.openings:
            s, d = placed(o, x, y)
            near = np.hypot(np.maximum(np.abs(s - o.at) - o.width / 2.0, 0.0), np.maximum(np.abs(d) - o.thickness, 0.0))
            out = np.minimum(out, np.clip((near - CALM_NEAR) / (CALM_FAR - CALM_NEAR), 0.0, 1.0))
    return out


def ends(halls, floor, x, y, height):
    """Whether points lie on an edge an opening's reveal declares open: its far rim past the side, or the open end of its recess."""
    out = np.zeros(len(x), bool)
    for hall in halls:
        for o in hall.openings:
            s, d = placed(o, x, y)
            if not o.recess:
                out |= (np.abs(d - LAP) < SAME) & (np.abs(s - o.at) < o.width / 2.0 + ROUGH + SAME)
            elif o.open_end:
                over = (s - o.at) * o.open_end > o.width / 2.0 - o.head
                out |= over & (d > LAP - SAME) & (d < o.recess + SAME) & (height - floor > o.open_over - STEP)
    return out


def split(o, floor, part, over=None):
    """(kept, taken): the (points, triangles) of `part` outside and inside the opening, its triangles cut along the shape. `over`: no higher than
    that many units over the floor (the face at the side of a built room, closed above its ceiling)."""
    v, tri = part
    if not len(tri):
        return part, (np.zeros((0, 3)), np.zeros((0, 3), int))

    def inside(p):
        s, d = placed(o, p[:, 0], -p[:, 2])
        rise = p[:, 1] - floor
        g = within(o, s, rise)
        if over is not None and not o.recess:
            g = np.minimum(g, over - rise)
        return np.where((d > -o.thickness - SLAB_PAST) & (d < o.recess + SLAB_PAST), g, -1.0)

    hit = inside(v) > 0.0
    cut = hit[tri].any(axis=1)
    kept, taken, points, made = [tri[~cut]], [], [v], {}
    count = len(v)

    def between(a, b):
        nonlocal count
        key = (a, b)
        if key not in made:
            lo, hi = 0.0, 1.0
            for _ in range(HALVINGS):
                mid = (lo + hi) / 2.0
                if inside((v[a] + (v[b] - v[a]) * mid)[None, :])[0] > 0.0:
                    hi = mid
                else:
                    lo = mid
            points.append((v[a] + (v[b] - v[a]) * lo)[None, :])
            made[key] = count
            count += 1
        return made[key]

    for t in tri[cut].tolist():
        rings = ([], [])
        for i, a in enumerate(t):
            b = t[(i + 1) % 3]
            rings[int(hit[a])].append(a)
            if hit[a] != hit[b]:
                c = between(b, a) if hit[a] else between(a, b)
                rings[0].append(c)
                rings[1].append(c)
        for ring, into in zip(rings, (kept, taken), strict=True):
            into.extend(np.array([[ring[0], ring[i], ring[i + 1]]]) for i in range(1, len(ring) - 1))
    points = np.concatenate(points)

    def mesh(rows):
        tris = np.concatenate(rows).astype(int) if rows else np.zeros((0, 3), int)
        return points, tris

    return mesh(kept), mesh(taken)


def cut(halls, floor, parts):
    """(`parts` [(points, triangles)] of the faces of a storey's rock without what the openings of `halls` take, [(Opening, [(points,
    triangles) taken])]). `parts`: [(part, over)], `over` the height over the floor no opening without a recess takes a part's face above
    (the face at the side of a built room, closed above its ceiling), None where it takes all, the hall's own wall: only what that loses is
    listed as taken, the faces at a side standing behind it."""
    out, taken = [part for part, _over in parts], []
    for hall in halls:
        for o in hall.openings:
            holes = []
            for k, (_part, over) in enumerate(parts):
                out[k], hole = split(o, floor, out[k], over)
                if over is None:
                    holes.append(hole)
            taken.append((o, holes))
    return out, taken


def stitch(part, holes):
    """The floor's (points, triangles) with its open edges divided where a cut of the walls put a point on them, so that it stays joined to
    the wall's foot."""
    v, tri = part
    made = [points[np.unique(rows)] for points, rows in holes if len(rows)]
    if not made or not len(tri):
        return part
    made = np.unique(np.concatenate(made), axis=0)
    _, first, which = np.unique(np.round(v, 4), axis=0, return_index=True, return_inverse=True)
    welded = first[which.reshape(-1)][tri]
    pairs = np.sort(np.concatenate([welded[:, [0, 1]], welded[:, [1, 2]], welded[:, [2, 0]]]), axis=1)
    edges, count = np.unique(pairs, axis=0, return_counts=True)
    divided = {}
    for a, b in edges[count == 1].tolist():
        along = v[b] - v[a]
        length = float(along @ along)
        if length == 0.0:
            continue
        near = made[(made >= np.minimum(v[a], v[b]) - SAME).all(axis=1) & (made <= np.maximum(v[a], v[b]) + SAME).all(axis=1)]
        share = (near - v[a]) @ along / length
        on = (share > 0.0) & (share < 1.0) & (np.linalg.norm(near - v[a] - share[:, None] * along, axis=1) < ON_EDGE)
        on &= (np.linalg.norm(near - v[a], axis=1) > ON_EDGE) & (np.linalg.norm(near - v[b], axis=1) > ON_EDGE)
        if on.any():
            divided[(a, b)] = near[on][np.argsort(share[on])]
    if not divided:
        return part
    points, rows, count, kept = [v], [], len(v), np.ones(len(tri), bool)
    for at, corners in enumerate(welded.tolist()):
        sides = [(corners[k], corners[(k + 1) % 3]) for k in range(3)]
        if not any(tuple(sorted(side)) in divided for side in sides):
            continue
        ring = []
        for k, (a, b) in enumerate(sides):
            ring.append(int(tri[at][k]))
            more = divided.get((min(a, b), max(a, b)))
            if more is not None:
                more = more if a < b else more[::-1]
                points.append(more)
                ring.extend(range(count, count + len(more)))
                count += len(more)
        points.append(v[tri[at]].mean(axis=0)[None, :])
        rows.extend((count, ring[i], ring[(i + 1) % len(ring)]) for i in range(len(ring)))
        count += 1
        kept[at] = False
    return np.concatenate(points), np.concatenate([tri[kept], np.array(rows, int)])


def border(holes):
    """(points, [(a, b)]): the edges round the triangles taken from the walls, each as its one triangle runs it."""
    from bake.tiles import pack
    points = np.concatenate([v for v, _t in holes])
    offsets = np.cumsum([0] + [len(v) for v, _t in holes])
    tri = np.concatenate([t + at for (_v, t), at in zip(holes, offsets, strict=False)])
    _, first, which = np.unique(np.rint(points * pack.QUANTUM).astype(np.int64), axis=0, return_index=True, return_inverse=True)
    tri = first[which.reshape(-1)][tri]
    tri = tri[(tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 2] != tri[:, 0])]
    runs = {}
    for a, b in np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]).tolist():
        runs.setdefault((min(a, b), max(a, b)), []).append((a, b))
    return points, [edges[0] for edges in runs.values() if len(edges) == 1]


def line(p, foot, depth, far, out):
    """The points from `p`, `depth` beyond the side, square to it to `far`, along the line through `foot`, a point on the side: its stations
    are whole STEPs beyond the side, so two edges that meet in `p` share the line."""
    stations = [k * STEP for k in range(int(np.floor(depth / STEP)) + 1, int(np.ceil(far / STEP))) if depth < k * STEP < far]
    return [p] + [foot + out * d for d in (*stations, far)], [depth, *stations, far]


def strip(a, b, far, out):
    """The triangles between the lines of an edge's two ends, each (point, its line's foot on the side, depth)."""
    (left, dl), (right, dr) = line(*a, far, out), line(*b, far, out)
    i, k, tris = 0, 0, []
    while i < len(left) - 1 or k < len(right) - 1:
        if k == len(right) - 1 or (i < len(left) - 1 and dl[i + 1] <= dr[k + 1]):
            tris.append((right[k], left[i], left[i + 1]))
            i += 1
        else:
            tris.append((right[k], left[i], right[k + 1]))
            k += 1
    return tris


def feet(points, ids, out, depth, floor):
    """{id: the foot on the side of the line from points[id]}: points that stand within SPIKE of one another across the side (FOOT_SPIKE on
    the floor, where the wall's foot runs in and out) share the foot nearest them, so that a cut that doubles back on itself over a face
    running square to the side folds no two sheets onto one edge."""
    own = {i: points[i] - out * depth[i] for i in ids}
    within = {i: FOOT_SPIKE if points[i][1] - floor < SPIKE else SPIKE for i in ids}
    at = []
    for i, foot in own.items():
        if not any(np.abs(foot - other).max() < within[i] for other in at):
            at.append(foot)
    return {i: min(at, key=lambda other: np.abs(foot - other).max()) for i, foot in own.items()}


def cross(a, b, c):
    """Twice the area of the plan triangles a b c, over nothing where they turn left."""
    return (b[..., 0] - a[..., 0]) * (c[..., 1] - a[..., 1]) - (b[..., 1] - a[..., 1]) * (c[..., 0] - a[..., 0])


def loops(edges):
    """The closed runs of points that the edges [(from, to)] make, each point once where it is one point."""
    points, onward = {}, {}
    for edge in edges:
        a, b = (tuple(np.round(p, 4).tolist()) for p in edge)
        points[a], points[b] = edge
        if a != b:
            onward.setdefault(a, []).append(b)
    out = []
    while any(onward.values()):
        first = at = next(k for k, to in onward.items() if to)
        run = []
        while onward.get(at):
            run.append(points[at])
            at = onward[at].pop()
        if at == first and len(run) > 2:
            out.append(np.array(run))
    return out


def ears(flat):
    """Triangles [a, b, c] that fill the run of plan points `flat`, which turns left, on its own points: the best shaped ear is taken first."""
    left, out = list(range(len(flat))), []
    while len(left) > 2:
        best, at = -np.inf, 0
        for i, b in enumerate(left):
            a, c = left[i - 1], left[(i + 1) % len(left)]
            area = cross(flat[a], flat[b], flat[c])
            shape = area / max(sum(((flat[p] - flat[q]) ** 2).sum() for p, q in ((a, b), (b, c), (c, a))), EPS)
            if area <= EPS or shape <= best:
                continue
            others = flat[[k for k in left if k not in (a, b, c)]]
            if not np.any(np.all([cross(flat[p], flat[q], others) >= -EPS for p, q in ((a, b), (b, c), (c, a))], axis=0)):
                best, at = shape, i
        out.append([left[at - 1], left[at], left[(at + 1) % len(left)]])
        del left[at]
    return out


def flipped(flat, tri, held):
    """`tri` with each edge not in `held` turned until no triangle's circle holds the point across it (Delaunay)."""
    turned = True
    while turned:
        turned, owner = False, {}
        for n, (a, b, c) in enumerate(tri):
            for p, q, r in ((a, b, c), (b, c, a), (c, a, b)):
                owner[p, q] = n, r
        dirty = set()
        for (p, q), (n, r) in owner.items():
            if (q, p) not in owner or frozenset((p, q)) in held:
                continue
            m, t = owner[q, p]
            if n in dirty or m in dirty:
                continue
            rows = flat[[p, q, r]] - flat[t]
            inside = np.linalg.det(np.column_stack((rows, (rows ** 2).sum(axis=1))))
            if inside > EPS and cross(flat[r], flat[p], flat[t]) > EPS and cross(flat[r], flat[t], flat[q]) > EPS:
                tri[n], tri[m], turned = [r, p, t], [r, t, q], True
                dirty.update((n, m))
    return tri


def filled(flat):
    """(points, triangles) filling the left-turning run `flat` with a grid of about STEP inside it; `flat`'s points come first and its edges stay."""
    held = {frozenset((i, (i + 1) % len(flat))) for i in range(len(flat))}
    tri = flipped(flat, ears(flat), held)
    low, high = flat.min(axis=0), flat.max(axis=0)
    grid = np.stack(np.meshgrid(*(np.arange(a + STEP / 2.0, b, STEP) for a, b in zip(low, high, strict=True))), axis=-1).reshape(-1, 2)
    grid = grid + STEP * 0.3 * (np.stack((value_noise(grid[:, 0] * 3.1, grid[:, 1] * 2.3), value_noise(grid[:, 1] * 2.9, grid[:, 0] * 3.7)), axis=-1) - 0.5)
    a, b = flat, np.roll(flat, -1, axis=0)
    points = list(flat)
    for p in grid:
        along = np.clip(((p - a) * (b - a)).sum(axis=1) / np.maximum(((b - a) ** 2).sum(axis=1), EPS), 0.0, 1.0)
        if np.linalg.norm(a + along[:, None] * (b - a) - p, axis=1).min() < STEP / 2.0:
            continue
        corners = np.array(points)[np.array(tri)]
        sides = np.stack([cross(corners[:, i], corners[:, (i + 1) % 3], p) for i in range(3)], axis=1)
        n = int(np.argmax(sides.min(axis=1)))
        if sides[n].min() <= EPS:
            continue
        x, y, z = tri[n]
        new = len(points)
        points.append(p)
        tri[n] = [x, y, new]
        tri += [[y, z, new], [z, x, new]]
        tri = flipped(np.array(points), tri, held)
    return np.array(points), tri


def back(o, floor, edges):
    """The rock that closes a recess, [(point, point, point)] turned as the reveal that meets it in `edges`: a grid on the reveal's own far points,
    rough as the wall is, further into the rock and never nearer."""
    out, rows = np.array((o.out[0], 0.0, -o.out[1])), []
    for run in loops(edges):
        flat = np.stack((placed(o, run[:, 0], -run[:, 2])[0], run[:, 1] - floor), axis=-1)
        turns = np.sum(cross(np.zeros(2), flat, np.roll(flat, -1, axis=0)))
        if turns < 0.0:
            run, flat = run[::-1], flat[::-1]
        points, tri = filled(flat)
        inner = points[len(run):]
        deep = ROUGH * value_noise(inner[:, 0] / 1.7 + o.at, inner[:, 1] / 1.3)
        along = np.array((o.along[0], 0.0, -o.along[1]))
        within_side = run[0] + np.outer(inner[:, 0] - flat[0, 0], along) + np.outer(deep, out)
        within_side[:, 1] = floor + inner[:, 1]
        full = np.concatenate((run, within_side))
        rows.extend(tuple(full[[a, c, b] if turns > 0.0 else [a, b, c]]) for a, b, c in tri)
    return rows


def lined(o, floor, holes):
    """(floor (points, triangles), rock (points, triangles)) of an opening's reveal: each edge of the cut carried square to the side as far as
    LAP past it, or to the recess's back, which closes it. Its triangles are wound as the shell's: their faces turn out of the rock."""
    empty = (np.zeros((0, 3)), np.zeros((0, 3), int))
    points, edges = border(holes) if holes else (None, [])
    if not edges:
        return empty, empty
    a, b = (points[[e[k] for e in edges]] for k in (0, 1))
    out = np.array((o.out[0], 0.0, -o.out[1]))
    s_of = lambda p: placed(o, p[:, 0], -p[:, 2])
    (sa, da), (sb, db) = s_of(a), s_of(b)
    end = o.recess or LAP
    s_mid, rise = (sa + sb) / 2.0, (a[:, 1] + b[:, 1]) / 2.0 - floor
    level = np.abs(a[:, 1] - b[:, 1]) < 0.35 * np.maximum(np.abs(sa - sb), 1e-9)
    ground = level & (rise < sill_at(o, s_mid) + o.height / 2.0)
    depth = placed(o, points[:, 0], -points[:, 2])[1]
    foot = feet(points, sorted({k for edge in edges for k in edge}), out, depth, floor)
    floors, rocks = [], []
    for i, (j, k) in enumerate(edges):
        far = end
        if o.open_end and not ground[i] and min((sa[i] - o.at) * o.open_end, (sb[i] - o.at) * o.open_end) > o.width / 2.0 - o.head and rise[i] > o.open_over:
            far = LAP
        quads = strip((a[i], foot[j], da[i]), (b[i], foot[k], db[i]), far, out)
        (floors if ground[i] else rocks).extend(quads)
    if o.recess:
        rocks.extend(back(o, floor, [(foot[j] + out * end, foot[k] + out * end) for j, k in edges]))

    def mesh(tris):
        if not tris:
            return empty
        v = np.array(tris, float).reshape(-1, 3)
        return v, np.arange(len(v)).reshape(-1, 3)[:, ::-1]

    return mesh(floors), mesh(rocks)


def lips(halls, floor, ground):
    """[[[x, height, z]]] for each opening that wants a parapet: the line it stands on, LIP_BACK in from where the sill's floor of the storey's
    `ground` (points, ..., triangles) ends over the hall."""
    out = []
    wanted = [o for hall in halls for o in hall.openings if o.parapet]
    if not wanted or ground is None:
        return out
    v, tri = ground[0], ground[-1]
    _, first, which = np.unique(np.round(v, 4), axis=0, return_index=True, return_inverse=True)
    welded = first[which.reshape(-1)][tri]
    pairs = np.sort(np.concatenate([welded[:, [0, 1]], welded[:, [1, 2]], welded[:, [2, 0]]]), axis=1)
    edges, count = np.unique(pairs, axis=0, return_counts=True)
    a, b = v[edges[count == 1, 0]], v[edges[count == 1, 1]]
    for o in wanted:
        (sa, da), (sb, db) = (placed(o, p[:, 0], -p[:, 2]) for p in (a, b))
        lip = (np.abs(a[:, 1] - floor - sill_at(o, sa)) < LIP_LEVEL) & (np.abs(b[:, 1] - floor - sill_at(o, sb)) < LIP_LEVEL)
        lip &= (np.abs(sb - sa) > np.abs(db - da)) & (np.maximum(da, db) < -LAP)
        half = o.width / 2.0 - LIP_BACK
        line = []
        for s in np.linspace(o.at - half, o.at + half, int(np.ceil(2.0 * half / LIP_STATION)) + 1):
            over = lip & ((sa - s) * (sb - s) <= 0.0) & (sa != sb)
            if not over.any():
                continue
            d = (da[over] + (db[over] - da[over]) * (s - sa[over]) / (sb[over] - sa[over])).min() + LIP_BACK
            x = o.start[0] + o.along[0] * s + o.out[0] * d
            y = o.start[1] + o.along[1] * s + o.out[1] * d
            line.append([round(float(c), 2) for c in (x, floor + sill_at(o, s), -y)])
        if len(line) > 1:
            out.append(line)
    return out
