"""Rooms of worked stone in the cave shell: they keep their whole size, with straight upright walls, true corners and a level floor and roof.

A room is one only where it is given the form (rooms.FINISHES "worked", the pilot's `finish`). Its hollow is its own rectangle less WALL on
every side, whatever its neighbours' rock does: WALL of rock stands on either side of each of its sides (walled()), open where a level way
crosses it (openings_of()), as wide as the way is, or as the frame or leaf in it: round those the rock stands out of the wall as deep as
the shell's band (standing_out()). A room its words call narrow keeps its told width and a
round one its ring (keeps_size()): they are cut as straight, by the field's own shapes."""
from __future__ import annotations

import numpy as np

FORM = "worked"
WALL = 0.5
OPEN_IN = 3.0
OPEN_PAST = 0.5
EASE = 2.0
LENDS = 16.0
AT_LINE = 0.05
NEAR_GRID = 0.017
OFF_GRID = 0.02
BUILT_PAST = 0.05
SAME = 2e-3
CLIP_LEAST = 1e-6
RETURN = 0.6
RETURN_GAP = 0.35
HALVINGS = 12
CREASE = 0.82
WALL_PARTS = ("walls", "walls_high")
FACES = (*WALL_PARTS, "floor", "ceiling")


def is_worked(room):
    return room.owner == FORM


def told_narrow(room):
    return (room.tight or room.passage > 0) and not (room.chamber or room.small)


def keeps_size(room):
    """Whether a room's hollow is its whole rectangle less its walls."""
    return is_worked(room) and room.shape != "circle" and not room.bore and not told_narrow(room)


def opening(room, step, half, at, out):
    """(x0, y0, x1, y1): what the way across `room`'s side `step` at `at`, `half` to either side of it, opens in the rock beside that side, from
    WALL + OPEN_IN inside the room to `out` past the side, never past the room's own corners."""
    (cx, cy), (hx, hy) = room.centre, room.half
    (dx, dy), (x, y) = step, at
    near, far = -(WALL + OPEN_IN), out
    if dx:
        x0, x1 = sorted((x + dx * near, x + dx * far))
        return x0, max(y - half, cy - hy + WALL), x1, min(y + half, cy + hy - WALL)
    y0, y1 = sorted((y + dy * near, y + dy * far))
    return max(x - half, cx - hx + WALL), y0, min(x + half, cx + hx - WALL), y1


def openings_of(rooms, ways, window_at, out, origin):
    """opening() as far as `out` of every level way of the rooms that keep their size, boxed(): `ways` field.level_ways(), as wide as the shell cuts
    the way or as the window its frame or leaf stands in (`window_at`(room id, step, room across))."""
    found = []
    for k, step, other, radius, at in ways:
        room = rooms[k]
        if keeps_size(room):
            window = window_at(k, step, other)
            half = radius if window is None else room.way_frame.shape(float(window["width"])) / 2.0
            found.append(boxed(opening(room, step, half, at, out), step, origin))
    return found


def short_of(box, axis, at, sign):
    """`box` no further along `axis` than `at` on the side `sign` leads to; None where nothing of it is left."""
    out = list(box)
    end = axis + 2 if sign > 0 else axis
    out[end] = min(out[end], at) if sign > 0 else max(out[end], at)
    return tuple(out) if out[axis] < out[axis + 2] else None


def past(cells, x, y):
    """How far plan points lie past the sides of the nearest of `cells` (a column each of middle x, y and half width, depth), negative in it."""
    cx, cy, hx, hy = cells
    qx, qy = np.abs(x - cx) - hx, np.abs(y - cy) - hy
    return np.minimum.reduce(np.hypot(np.maximum(qx, 0.0), np.maximum(qy, 0.0)) + np.minimum(np.maximum(qx, qy), 0.0), axis=0)


def walled(off, d, opened, doors, ways):
    """The field `d` with the rooms' own hollows in it and WALL of rock either side of their sides, `off` past() of them, but where `opened`
    (a field) is hollow: in the rooms and their walls alone, past those `d` has it already. `doors`: their openings, a little past the wall too.
    `ways`: the hollow of their openings run on past the wall, where the rock beyond is `d`'s own."""
    own = np.minimum(np.where(off <= 0.0, off + WALL, np.maximum(d, np.minimum(WALL - off, ways))), doors)
    return np.where(off < WALL, np.minimum(own, opened), own)


def eased(off):
    """1 in a room of worked stone, falling to 0 EASE past its sides: how much of the finish there is its own."""
    return np.clip(1.0 - np.maximum(off, 0.0) / EASE, 0.0, 1.0)


def lent(past):
    """1 where a room of worked stone is the nearest room, falling to 0 where it lies LENDS farther off than that: how much of its height, finish
    and colour it lends the blend of its storey's rooms there."""
    share = np.clip(1.0 - past / LENDS, 0.0, 1.0)
    return share * share * (3.0 - 2.0 * share)


def straight(off):
    """1 in a room of worked stone, 0 from its neighbour's face of the wall on: where a wall stands upright and even."""
    return np.clip(1.0 - np.maximum(off, 0.0) / WALL, 0.0, 1.0)


def followed(place, members):
    """Which of `members` (a column each) the floor of each (a row) follows: that of a room of worked stone its own and those a level way
    joins to it, so that it lies level beside rock; any other's all of them."""
    at = {r.id: i for i, r in enumerate(members)}
    out = np.array([[not is_worked(r)] * len(members) for r in members], bool)
    np.fill_diagonal(out, True)
    for a, b, _way, _path in place.links:
        if a in at and b in at:
            out[at[a], at[b]] = out[at[b], at[a]] = True
    return out


def trued(f, pts, line, xs, ys):
    """outline.cells()' points with those of its outline (`line`) by the rooms of worked stone where the rock begins on their grid line, as near
    the grid's own points as NEAR_GRID: cells() keeps them farther off, and an opening came out as much narrower or wider than its leaf."""
    pts = pts.copy()
    line = line[f.worked_off(*pts[line].T) <= WALL + AT_LINE]
    for axis, own, across in ((0, xs, ys), (1, ys, xs)):
        ids = line[np.isin(pts[line, 1 - axis], across) & ~np.isin(pts[line, axis], own)]
        if not len(ids):
            continue
        k = np.searchsorted(own, pts[ids, axis])
        ends = [pts[ids].copy(), pts[ids].copy()]
        ends[0][:, axis], ends[1][:, axis] = own[k - 1], own[k]
        rock_first = f(*ends[0].T) >= 0.0
        hollow, rock = np.where(rock_first, own[k], own[k - 1]), np.where(rock_first, own[k - 1], own[k])
        for _ in range(HALVINGS):
            middle = (hollow + rock) / 2.0
            ends[0][:, axis] = middle
            solid = f(*ends[0].T) >= 0.0
            hollow, rock = np.where(solid, hollow, middle), np.where(solid, middle, rock)
        size = own[k] - own[k - 1]
        pts[ids, axis] = np.clip((hollow + rock) / 2.0, own[k - 1] + NEAR_GRID * size, own[k] - NEAR_GRID * size)
    return pts


def off_grid(value, origin, wider):
    """`value` as far off the grid's own lines (one a unit from `origin`) as OFF_GRID, moved on toward `wider` (1 or -1)."""
    line = origin + np.round(value - origin)
    return value if abs(value - line) >= OFF_GRID else line + wider * OFF_GRID


def boxed(box, step, origin):
    """`box`, what a way across a side `step` opens, its two jambs off_grid(), never narrower."""
    a = 1 if step[0] else 0
    out = list(box)
    out[a], out[a + 2] = off_grid(box[a], origin[a], -1), off_grid(box[a + 2], origin[a], 1)
    return tuple(out)


def returns(spans, lo, hi, origin):
    """[(from, to)] along a side from `lo` to `hi`: where its rock stands deeper than the wall round the openings `spans` in it, RETURN to
    either side; two that leave less than RETURN_GAP between them, or between one and the room's corner, are one."""
    out = []
    for a, b in sorted(spans):
        a, b = off_grid(a - RETURN, origin, -1), off_grid(b + RETURN, origin, 1)
        a, b = lo if a - lo < RETURN_GAP + WALL else a, hi if hi - b < RETURN_GAP + WALL else b
        if out and a - out[-1][1] < RETURN_GAP:
            out[-1] = (out[-1][0], max(out[-1][1], b))
        else:
            out.append((a, b))
    return out


def standing_out(necks, rooms, origin, shut=()):
    """([[(x0, y0, x1, y1)]] a row a neck (field.necks()): the stretches of its band that stand out of the wall of the rooms that keep their size
    (returns()), [(x, y)]: every corner their walls, openings and returns have), but for those of the windows round the points `shut`."""
    boxes, corners = [], [(cx + a * (hx - WALL), cy + b * (hy - WALL)) for r in rooms for (cx, cy), (hx, hy) in [(r.centre, r.half)]
                          for a in (-1, 1) for b in (-1, 1)]
    for (x0, y0, x1, y1), held, half in necks:
        windows = [w for w in held if not any(w[0] < x < w[2] and w[1] < y < w[3] for x, y in shut)]
        a = 1 if x0 == x1 else 0
        line, (lo, hi) = (x0, y0)[1 - a], sorted(((x0, y0)[a], (x1, y1)[a]))
        spans = returns([(w[a], w[a + 2]) for w in windows], lo, hi, origin[a])
        boxes.append([(line - half - 1.0, p, line + half + 1.0, q) if a else (p, line - half - 1.0, q, line + half + 1.0) for p, q in spans])
        for along in {v for span in spans for v in span} | {v for w in windows for v in (w[a], w[a + 2])}:
            for off in (-half, half):
                for wall in (0.0, half - WALL, WALL - half):
                    corners.append((line + off + wall, along) if a else (along, line + off + wall))
    return boxes, corners


def grid_cell(x, y, xs, ys):
    return np.searchsorted(ys, y) - 1, np.searchsorted(xs, x) - 1


def outline_path(f, box, start, end, corners):
    """The rock's line in the grid cell `box` (x0, y0, x1, y1) from `start` to `end`, its hollow on the left, as the points it turns at, where it
    runs square to the grid between the lines of `corners` and of its ends; None where it does not."""
    lines = []
    for a in (0, 1):
        found = [box[a], box[a + 2]]
        for value in [c[a] for c in corners] + [start[a], end[a]]:
            if min(abs(value - v) for v in found) > SAME:
                found.append(value)
        lines.append(np.array(sorted(found)))
    X, Y = lines
    MX, MY = np.meshgrid((X[1:] + X[:-1]) / 2.0, (Y[1:] + Y[:-1]) / 2.0, indexing="ij")
    hollow = f(MX, MY) < 0.0
    after = {}
    for a in range(1, len(X) - 1):
        for b in np.flatnonzero(hollow[a - 1] != hollow[a]).tolist():
            u, v = ((a, b), (a, b + 1)) if hollow[a - 1, b] else ((a, b + 1), (a, b))
            after[u] = v
    for b in range(1, len(Y) - 1):
        for a in np.flatnonzero(hollow[:, b - 1] != hollow[:, b]).tolist():
            u, v = ((a, b), (a + 1, b)) if hollow[a, b] else ((a + 1, b), (a, b))
            if u in after:
                return None
            after[u] = v
    at, last = (tuple(int(np.argmin(np.abs(line - point[a]))) for a, line in enumerate(lines)) for point in (start, end))
    path = [at]
    while at != last and at in after:
        at = after.pop(at)
        path.append(at)
    if at != last or after:
        return None
    spots = np.array([(X[a], Y[b]) for a, b in path])
    turns = [i for i in range(1, len(spots) - 1) if abs(cross(spots[i] - spots[i - 1], spots[i + 1] - spots[i])) > 1e-9]
    return spots[turns]


def cross(u, v):
    return u[0] * v[1] - u[1] * v[0]


def clipped(ring, pts):
    """The triangles of the simple polygon `ring` (points of `pts`, counterclockwise): the widest of its ears first; None where it has none."""
    ring, out = list(ring), []
    while len(ring) > 3:
        best, least = None, CLIP_LEAST
        for i in range(len(ring)):
            a, b, c = (pts[ring[(i + d) % len(ring)]] for d in (-1, 0, 1))
            area = cross(b - a, c - b)
            if area <= least * max(np.hypot(*(c - a)), 1e-9):
                continue
            if any(min(cross(b - a, p - a), cross(c - b, p - b), cross(a - c, p - c)) >= -1e-12
                   for k in ring if k not in (ring[i - 1], ring[i], ring[(i + 1) % len(ring)]) for p in [pts[k]]):
                continue
            best, least = i, area / max(np.hypot(*(c - a)), 1e-9)
        if best is None:
            return None
        out.append((ring[best - 1], ring[best], ring[(best + 1) % len(ring)]))
        ring.pop(best)
    return out + [tuple(ring)]


def cornered(f, pts, tri, cell, loops, xs, ys):
    """outline.cells()' mesh with trued() points and true corners in the rooms of worked stone: (points, triangles, cells, loops). In each grid
    cell with a corner of their walls the line cells() drew straight across it turns where the walls do (outline_path())."""
    if not loops:
        return pts, tri, cell, loops
    pts = trued(f, pts, np.concatenate(loops), xs, ys)
    pairs = np.concatenate([np.stack([ring, np.roll(ring, -1)], axis=1) for ring in loops])
    p, q = pairs.T
    mid = (pts[p] + pts[q]) / 2.0
    row, col = grid_cell(*mid.T, xs, ys)
    wide = len(xs) + 1
    key = row * wide + col
    held = {}
    for x, y in f.worked_corners:
        j, i = grid_cell(x, y, xs, ys)
        held.setdefault(int(j * wide + i), []).append((x, y))
    skew = np.abs(pts[p] - pts[q]).min(axis=1) > SAME
    near = np.maximum(f.worked_off(*pts[p].T), f.worked_off(*pts[q].T)) <= WALL + AT_LINE
    crossed = dict(zip(*(row.tolist() for row in np.unique(key, return_counts=True)), strict=True))
    at = [k for k in np.flatnonzero(near).tolist() if crossed[int(key[k])] == 1 and (skew[k] or int(key[k]) in held)]
    keys = cell[:, 0] * wide + cell[:, 1]
    own = {}
    for t in np.flatnonzero(np.isin(keys, key[at])).tolist():
        own.setdefault(int(keys[t]), []).append(t)
    pts, gone, made, made_at, put = list(pts), [], [], [], {}
    for k in at:
        a, b = pairs[k].tolist()
        j, i, mine = int(row[k]), int(col[k]), own.get(int(key[k]), [])
        edges = {(int(u), int(v)) for t in mine for u, v in zip(tri[t], np.roll(tri[t], -1), strict=True)}
        after = {u: v for u, v in edges if (v, u) not in edges}
        path = outline_path(f, (xs[i], ys[j], xs[i + 1], ys[j + 1]), pts[a], pts[b], held.get(int(key[k]), []))
        if after.get(a) != b or path is None or not len(path):
            continue
        ring = [b]
        while ring[-1] != a:
            ring.append(after[ring[-1]])
        new = list(range(len(pts), len(pts) + len(path)))
        pts += list(path)
        fan = clipped(ring + new, pts)
        if fan is None:
            del pts[new[0]:]
            continue
        gone += mine
        made += fan
        made_at += [(j, i)] * len(fan)
        put[a, b] = new
    if not put:
        return np.array(pts), tri, cell, loops
    left = np.ones(len(tri), bool)
    left[gone] = False
    loops = [np.array([c for a, b in zip(ring.tolist(), np.roll(ring, -1).tolist(), strict=True) for c in (a, *put.get((a, b), ()))], np.int64)
             for ring in loops]
    return (np.array(pts), np.concatenate([tri[left], np.array(made, np.int64)]),
            np.concatenate([cell[left], np.array(made_at, np.int64)]), loops)


def creased(f, parts):
    """`parts` {name: (points, normals, triangles)} with every edge of the rooms of worked stone lit sharp where the faces either side of it turn by
    more than CREASE: a point there is there once for each of its faces. The two parts a wall is drawn in are one face."""
    names = [name for name in FACES if name in parts and len(parts[name][-1])]
    whose = [name for name in WALL_PARTS if name in names]
    for group in ([whose] if whose else []) + [[name] for name in names if name not in whose]:
        parts.update(zip(group, sharpened(f, [parts[name] for name in group]), strict=True))
    return parts


def sharpened(f, held):
    v = np.concatenate([part[0] for part in held])
    first = np.cumsum([0] + [len(part[0]) for part in held])
    tri = np.concatenate([part[2] + at for part, at in zip(held, first, strict=False)])
    lit = np.concatenate([part[1] for part in held])
    face = np.cross(v[tri[:, 2]] - v[tri[:, 0]], v[tri[:, 1]] - v[tri[:, 0]])
    size = np.linalg.norm(face, axis=1)
    flat = face / np.maximum(size, 1e-12)[:, None]
    _, spot = np.unique(np.round(v, 4), axis=0, return_inverse=True)
    spot = spot.reshape(-1)
    near = f.worked_off(v[:, 0], -v[:, 2]) <= WALL + AT_LINE
    corner = np.flatnonzero(near[tri].reshape(-1) & (np.repeat(size, 3) > 1e-9))
    corner = corner[np.argsort(spot[tri.reshape(-1)[corner]], kind="stable")]
    at = spot[tri.reshape(-1)[corner]]
    own = lit[tri].reshape(-1, 3)
    for star in np.split(corner, np.flatnonzero(np.diff(at)) + 1) if len(corner) else ():
        mine = flat[star // 3]
        alike = mine @ mine.T >= CREASE
        if not alike.all():
            row = alike.astype(float) @ face[star // 3]
            own[star] = row / np.maximum(np.linalg.norm(row, axis=1), 1e-12)[:, None]
    out = []
    ends = np.cumsum([0] + [len(part[2]) for part in held])
    for (points, _normals, triangles), a, b in zip(held, ends[:-1], ends[1:], strict=True):
        rows = np.concatenate([triangles.reshape(-1, 1), np.round(own[3 * a:3 * b] * 512.0).astype(np.int64)], axis=1)
        _, pick, which = np.unique(rows, axis=0, return_index=True, return_inverse=True)
        out.append((points[triangles.reshape(-1)[pick]], own[3 * a:3 * b][pick], which.reshape(-1, 3)))
    return out
