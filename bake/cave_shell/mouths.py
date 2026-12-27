"""The rock round a mouth, where a cave meets open land inside one place (rooms.natural_mouth(), fact shell.natural_mouth).

The cave's hollow runs on past the room's side (fields.stub()) and the hill over it falls off into the open room. opened() cuts both at the
side, hangs the rock's face from the cut hill down to the ground and to the cave's cut roof, lets that face stand in and out of the side
(joins.relief()), and rounds the opening with the lip and the ground with the sill a cave's opening into a built room has (joins.lip(),
joins.sill()). One face, one lip and one sill for both kinds of opening; here the hill, not a built room's ceiling, ends the rock.
PAST: units into the open room the hollow and the hill's foot are cut away. FACE_SINK: the face's foot below the ground."""
from __future__ import annotations

from itertools import pairwise
from typing import NamedTuple

import numpy as np

from bake.cave_shell import field as fields
from bake.cave_shell import joins
from bake.cave_shell import rooms as R

PAST = fields.MOUTH_REACH + 2.0
FACE_COLUMN, FACE_ROW = 0.25, 0.5
FACE_SINK = 0.7
TOP_BACK, TOP_UNDER, TOP_SHORT = 0.6, 0.03, 0.02
ROOF = ("walls", "walls_high", "ceiling", "dark", "end", "end_high")


class Mouth(NamedTuple):
    """One side's mouth: `line` along it, deep positive into the cave; `side` (x0, y0, x1, y1); `over` the open room; `ways` where the
    ways' walking lines cross, along the side; `windows` each way's own framed window (field.window_of()), None where it has none."""

    line: joins.Side
    side: tuple
    over: object
    ways: tuple
    windows: tuple


def natural(f):
    """The storey's ways out that end in a natural mouth: [(room, step, other room)]."""
    return [(r, d, o) for r, d, _w, o in getattr(f, "stubs", []) if R.natural_mouth(f.place, r.id, o, d)]


def hilled(place, other):
    """Whether the shell builds its hill over `other`: land of the place under the open sky. Land of the world stands outside the shell."""
    o = place.rooms.get(str(other))
    return o is not None and not o.shell and not o.covered


def flat(f):
    """The rows of f.mouths that keep the flat face (mesh.mouth_face())."""
    keys = {(r.id, (int(d[0]), int(d[1]))) for r, d, o in natural(f) if hilled(f.place, o)}
    return [row for row in getattr(f, "mouths", []) if (row[0].id, (int(row[1][0]), int(row[1][1]))) not in keys]


def mouths_of(f):
    """[Mouth] of the storey, one a side: two ways across one side share its face."""
    sides, framed = {}, fields.framed_by_side(f.place)
    for r, d, other in natural(f):
        if not hilled(f.place, other):
            continue
        over = R.across(f.place, r.id, other, d)
        side = R.shared_side(r, over)
        line = joins.Side(side, (-int(d[0]), -int(d[1])))
        bx, by = R.side_point(r, d)
        ways = sides.setdefault(side, (line, over, []))[2]
        window = fields.window_of(framed, r.id, (int(d[0]), int(d[1])), over)
        ways.append((float((bx - line.x0) * line.ux + (by - line.y0) * line.uy), window))
    return [Mouth(line, side, over, *zip(*ways, strict=True)) for side, (line, over, ways) in sides.items()]


def lines(f):
    """The sides the hollow is cut along: its open edges there are meant."""
    return [m.side for m in mouths_of(f)]


def split(v, tri, value):
    """(points, triangles where `value` >= 0, triangles where it is below, the points' values) of a mesh cut along the zero of `value`, a
    number at every point that runs straight along every edge."""
    value = np.where(np.abs(value) < 1e-7, 0.0, value)
    below = value[tri] < 0.0
    count = below.sum(axis=1)
    keep, rest = [tri[count == 0]], [tri[count == 3]]
    points, made, at = [v], {}, len(v)

    def cross(i, j):
        nonlocal at
        for end in (i, j):
            if value[end] == 0.0:
                return end
        key = (min(i, j), max(i, j))
        if key not in made:
            a, b = key
            points.append((v[a] + (v[b] - v[a]) * (value[a] / (value[a] - value[b])))[None])
            made[key] = at
            at += 1
        return made[key]

    for corners, under, n in zip(tri[(count == 1) | (count == 2)], below[(count == 1) | (count == 2)], count[(count == 1) | (count == 2)], strict=True):
        lone = int(np.nonzero(under if n == 1 else ~under)[0][0])
        a, b, c = (int(corners[(lone + i) % 3]) for i in range(3))
        ab, ac = cross(a, b), cross(a, c)
        one, two = np.array([[a, ab, ac]]), np.array([[ab, b, c], [ab, c, ac]])
        (rest if n == 1 else keep).append(one)
        (keep if n == 1 else rest).append(two)
    return np.concatenate(points), whole(np.concatenate(keep)), whole(np.concatenate(rest)), np.concatenate([value, np.zeros(at - len(v))])


def whole(tri):
    """The triangles with three corners of their own: a cut through a corner leaves none with the same one twice."""
    return tri[(tri != np.roll(tri, 1, axis=1)).all(axis=1)]


def edges(tri):
    return {(min(a, b), max(a, b)) for row in tri.tolist() for a, b in ((row[0], row[1]), (row[1], row[2]), (row[2], row[0]))}


def cut_box(part, planes):
    """(part without the box where every one of `planes` (a function of the points, negative inside) is negative, [(plane's index, point's
    index, point's index)] the edges of the cut). A triangle lying in the first plane goes with the box. Every plane cuts the whole part, so
    that no triangle beside the box keeps a long edge against two short ones."""
    v, tri = part
    for plane in planes:
        v, over, under, _value = split(v, tri, plane(v))
        tri = np.concatenate([over, under])
    inside = np.zeros(len(tri), bool)
    if len(tri):
        middle = v[tri].mean(axis=1)
        inside = np.all([plane(middle) < (1e-7 if i == 0 else 0.0) for i, plane in enumerate(planes)], axis=0)
    keep, rest = tri[~inside], tri[inside]
    cuts = []
    for a, b in sorted(edges(keep) & edges(rest)):
        middle = (v[a] + v[b])[None] / 2.0
        on = [i for i, plane in enumerate(planes) if abs(float(plane(middle)[0])) < 1e-6]
        if on:
            cuts.append((on[0], a, b))
    return (v, keep), cuts


def refined(part, line, cuts, marks):
    """The part with the edges of its cut along the side (cut_box(), plane 0) split at every one of `marks` (along the side) they pass, so
    that the face's points are the shell's own and no sight line passes between the two where the face stands in and out."""
    v, tri = part
    points, at, rows = [v], len(v), {k: row for k, row in enumerate(tri.tolist())}
    holding, fresh = {}, len(rows)
    for k, row in rows.items():
        for a, b in zip(row, row[1:] + row[:1], strict=True):
            holding.setdefault((min(a, b), max(a, b)), []).append(k)
    for plane, a, b in cuts:
        if plane != 0:
            continue
        along = place_of(line, v[[a, b]])[0]
        inside = marks[(marks > along.min() + 1e-4) & (marks < along.max() - 1e-4)]
        if not len(inside):
            continue
        shares = np.sort((inside - along[0]) / (along[1] - along[0]))
        points.append(v[a] + (v[b] - v[a]) * shares[:, None])
        chain = [a, *range(at, at + len(shares)), b]
        at += len(shares)
        for k in holding.get((min(a, b), max(a, b)), []):
            row = rows.get(k)
            if row is None or a not in row or b not in row:
                continue
            i = next(i for i in range(3) if {row[i], row[(i + 1) % 3]} == {a, b})
            first, third = row[i], row[(i + 2) % 3]
            along_row = chain if first == a else chain[::-1]
            del rows[k]
            for p, q in pairwise(along_row):
                new, fresh = fresh, fresh + 1
                rows[new] = [p, q, third]
                for x, y in ((p, q), (q, third), (third, p)):
                    holding.setdefault((min(x, y), max(x, y)), []).append(new)
    return np.concatenate(points), np.array(list(rows.values()), int).reshape(-1, 3)


def place_of(line, v):
    """(along the side, into the rock) of points."""
    x, y = v[:, 0] - line.x0, -v[:, 2] - line.y0
    return x * line.ux + y * line.uy, x * line.step[0] + y * line.step[1]


def porch(line):
    """The planes of the box of the open room before a side (cut_box()): the side itself, its two ends, and PAST units out."""
    return [lambda v: place_of(line, v)[1], lambda v: -place_of(line, v)[0], lambda v: place_of(line, v)[0] - line.length,
            lambda v: -PAST - place_of(line, v)[1]]


def highest(cuts, along):
    """The highest of the cut edges [(along, height, along, height)] over each of `along`; -inf where none passes."""
    out = np.full(len(along), -np.inf)
    for a, low, b, high in cuts:
        if b < a:
            a, low, b, high = b, high, a, low
        on = (along >= a - 1e-9) & (along <= b + 1e-9)
        out[on] = np.maximum(out[on], low + (high - low) * np.clip((along[on] - a) / max(b - a, 1e-9), 0.0, 1.0))
    return out


def joined(parts):
    at, vs, ts = 0, [np.zeros((0, 3))], [np.zeros((0, 3), int)]
    for v, tri in parts:
        vs.append(v)
        ts.append(tri + at)
        at += len(v)
    return np.concatenate(vs), np.concatenate(ts)


def ladder(left, right):
    """(points, triangles) of the strip between two upright chains of points, each from its foot to its top."""
    v, tri = np.concatenate([left, right]), []
    i, j, n = 0, 0, len(left)
    while i < n - 1 or j < len(right) - 1:
        if j == len(right) - 1 or (i < n - 1 and left[i + 1, 1] <= right[j + 1, 1]):
            tri.append((i, n + j, i + 1))
            i += 1
        else:
            tri.append((i, n + j, n + j + 1))
            j += 1
    return v, np.array(tri, int).reshape(-1, 3)


def upward(v, tri):
    """(points, triangles) with every triangle looking up."""
    front = -np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
    return v, np.where((front[:, 1] < 0.0)[:, None], tri[:, ::-1], tri)


def hung(ends, feet, levels, out):
    """(points, triangles) of the face hung from its columns' tops down to `feet`, looking along `out` (x, height, -y). `ends`: the two
    points at the head of each stretch (n, 2, 3), `feet` their heights (n, 2), `levels` which column line each end stands on (n, 2). Two
    stretches sharing a column line get the same points on it, so that they part nowhere when the face is moved (stood())."""
    heights = {}
    for stretch, (lines_, foot) in enumerate(zip(levels, feet, strict=True)):
        for end in (0, 1):
            heights.setdefault(lines_[end], []).extend((foot[end], ends[stretch][end][1]))
    made = []
    for stretch, (lines_, foot) in enumerate(zip(levels, feet, strict=True)):
        chains = []
        for end in (0, 1):
            x, top, z = ends[stretch][end]
            seen = np.array(heights[lines_[end]])
            rows = np.arange(np.ceil(seen.min() / FACE_ROW), np.floor(seen.max() / FACE_ROW) + 1) * FACE_ROW
            h = np.unique(np.concatenate([rows, seen]))
            h = h[(h >= foot[end] - 1e-9) & (h <= top + 1e-9)]
            chains.append(np.stack([np.full(len(h), x), h, np.full(len(h), z)], axis=1))
        made.append(ladder(*chains))
    v, tri = joined(made)
    front = -np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
    tri = tri[np.abs(front).sum(axis=1) > 1e-9]
    front = -np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
    return v, np.where((front @ out < 0.0)[:, None], tri[:, ::-1], tri)


def face(mouth, cuts, marks, roof_cuts, runs, ground_at, arch_at, hill_cut, hill_at):
    """The rock's face of a mouth. Across the whole side from the hill's top, its cut edge or `hill_at`(x, y) where the higher, down to the
    ground: the cave's (`ground_at`(x, y)) or the open room's floor, the lower. Over the opening (the stretches outside `runs`,
    mesh.jamb_runs()) only down to the arch (`arch_at`(along, x, y), where the lip stands) or the cave's cut roof, the lower of the two.
    Where the hill stops short of the side the face's head turns back TOP_BACK into the rock under it. From every edge where the hill was
    cut at the box's other sides it hangs to the ground. Also gives the face's foot where it stands on the cut roof, for reveal()."""
    line, backs, edge = mouth.line, [], []

    def footing(x, y):
        return np.minimum(ground_at(x, y), mouth.over.floor) - FACE_SINK

    outs = [(-line.step[0], line.step[1]), (line.ux, -line.uy), (-line.ux, line.uy), (-line.step[0], line.step[1])]
    columns = np.unique(np.concatenate([marks[(marks > 0.0) & (marks < line.length)], [0.0, line.length]]))
    ends, feet = [], []
    for s0, s1 in pairwise(columns):
        at = np.array([s0, s1])
        inner, middle = at + ((s0 + s1) / 2.0 - at) * 1e-6, (s0 + s1) / 2.0
        x, y = line.at(at, 0.0)
        cut, stands = highest(hill_cut, inner), hill_at(x, y)
        top = np.stack([x, np.fmax(cut, stands), -y], axis=1)
        foot = footing(x, y)
        over = not any(lo <= middle <= hi for lo, hi in runs)
        if over:
            roof = highest(roof_cuts, inner)
            arch = arch_at(at, x, y)
            foot = np.minimum(arch, np.where(np.isfinite(roof), roof, np.inf))
            if (roof <= arch).all() and np.isfinite(roof).all() and (roof < top[:, 1]).all():
                if edge and abs(edge[-1][2] - s0) < 1e-9 and abs(edge[-1][3] - roof[0]) > 1e-3:
                    edge.append((s0, edge[-1][3], s0, float(roof[0])))
                edge.append((s0, float(roof[0]), s1, float(roof[1])))
        ends.append(top)
        feet.append(np.minimum(foot, top[:, 1]))
        if (cut < stands - TOP_SHORT).any():
            bx, by = line.at(at, TOP_BACK)
            back = np.stack([bx, hill_at(bx, by) - TOP_UNDER, -by], axis=1)
            backs.append(upward(np.concatenate([top, back]), np.array([[0, 2, 1], [1, 2, 3]])))
    levels = [(k, k + 1) for k in range(len(ends))]
    made = [hung(ends, feet, levels, np.array([outs[0][0], 0.0, outs[0][1]])), *backs]
    for plane, a, b in cuts:
        if plane == 0:
            continue
        top = np.stack([a, b])
        foot = np.minimum(footing(top[:, 0], -top[:, 2]), top[:, 1])
        made.append(hung([top], [foot], [(0, 1)], np.array([outs[plane][0], 0.0, outs[plane][1]])))
    return joined(made), edge


def reveal(f, mouth, edge, seed, sunk):
    """(points, triangles) closing the step along the arch: from the face's foot on the cave's cut roof (face()), as the face stands
    (stood()), back to the same edge as the shell stands `sunk` behind it, looking down into the opening. `edge`: segments
    [(along, height, along, height)] from left to right."""
    line = mouth.line
    at = np.array(edge).reshape(-1, 2)
    if not len(at):
        return at.reshape(0, 3), np.zeros((0, 3), int)
    x, y = line.at(at[:, 0], 0.0)
    points = np.stack([x, at[:, 1], -y], axis=1)
    n = len(at)
    v = np.concatenate([stood(f, mouth, (points, None), seed, by)[0] for by in (0.0, sunk)])
    k = np.arange(0, n, 2)
    tri = np.concatenate([np.stack([k, k + 1, k + n], axis=1), np.stack([k + 1, k + n + 1, k + n], axis=1)])
    ds, dh = at[k + 1, 0] - at[k, 0], at[k + 1, 1] - at[k, 1]
    looks = np.tile(np.stack([dh * line.ux, -ds, -dh * line.uy], axis=1), (2, 1))
    front = -np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
    turned = (front * looks).sum(axis=1) < 0.0
    return v, np.where(turned[:, None], tri[:, ::-1], tri)[np.abs(front).sum(axis=1) > 1e-9]


def stood(f, mouth, part, seed, sunk=0.0):
    """The part's points on the side moved as the face stands: out into the open room by joins.RELIEF and back again with the rock's
    lumps, so that nothing of the shell behind the side shows through it. `sunk`: units behind the face, for what the face and the
    lip's collar (joins.COLLAR_SUNK behind it) cover."""
    v, tri = part
    if not len(v):
        return part
    line = mouth.line
    along, deep = place_of(line, v)
    on = (np.abs(deep) < 1e-6) & (along > 0.0) & (along < line.length)
    if not on.any():
        return part
    by = joins.relief(line, along[on], v[on, 1], seed, joins.solid_depth(f, line, along[on]), joins.RELIEF - sunk)
    v = v.copy()
    v[on, 0] += line.step[0] * by
    v[on, 2] -= line.step[1] * by
    return v, tri


def kept_clear(mouth, gap, height):
    """(half width, height) of the opening the lip leaves free in `gap`: joins.LIP_KEEP of the window of the ways crossing it, else of the
    hollow itself (the gap, `height` over the floor)."""
    a, b = gap
    windows = [w for at, w in zip(mouth.ways, mouth.windows, strict=True) if w is not None and a - fields.WAY_AT <= at <= b + fields.WAY_AT]
    width = max((float(w["width"]) for w in windows), default=b - a)
    height = max((float(w["height"]) for w in windows), default=height)
    return joins.LIP_KEEP * width / 2.0, joins.LIP_KEEP * height


def shared_out(gaps, k, length):
    """The planes keeping gap `k` of `gaps` [(a, b)] to its share of the side: to the middle between it and the next."""
    lo = 0.0 if k == 0 else (gaps[k - 1][1] + gaps[k][0]) / 2.0
    hi = length if k == len(gaps) - 1 else (gaps[k][1] + gaps[k + 1][0]) / 2.0
    return lo, hi


def cut_lines(line, v, cuts):
    """[(along, height, along, height)] of the cut edges (cut_box()) on the side itself."""
    out = []
    for plane, a, b in cuts:
        if plane == 0:
            at = place_of(line, v[[a, b]])[0]
            out.append((float(at[0]), float(v[a, 1]), float(at[1]), float(v[b, 1])))
    return out


def hill_over(hill_cut, a, b):
    """The lowest the cut hill stands over the stretch a..b of the side; inf where it is nowhere cut there."""
    top = highest(hill_cut, np.linspace(a, b, max(3, int(np.ceil((b - a) / FACE_COLUMN)) + 1)))
    return float(top[np.isfinite(top)].min()) if np.isfinite(top).any() else np.inf


def opened(f, parts, seed, jamb_runs, ground_at, roof_at, hill_at, shafts):
    """`parts` of a storey (mesh.build()) with its natural mouths made. `jamb_runs`(side, step, wall points, ways): where the face stands to
    the ground; `ground_at`(x, y), `roof_at`(x, y): the cave's floor and roof; `hill_at`(x, y): the hill's top; `shafts`: the boxes a sill stops short of."""
    mouths = mouths_of(f) if "hill" in parts else []
    if not mouths:
        return parts
    parts = dict(parts)
    for mouth in mouths:
        line, cut = mouth.line, {}
        for name, part in list(parts.items()):
            parts[name], cut[name] = cut_box(part, porch(line))
        roof_cuts = [c for name in ROOF if name in cut for c in cut_lines(line, parts[name][0], cut[name])]
        hill_cut = cut_lines(line, parts["hill"][0], cut["hill"])
        cuts = [(plane, parts["hill"][0][a], parts["hill"][0][b]) for plane, a, b in cut["hill"]]
        wall = parts["walls"][0][np.unique(parts["walls"][1])] if "walls" in parts and len(parts["walls"][1]) else np.zeros((0, 3))
        step = (float(line.step[0]), float(line.step[1]))
        runs, gaps = jamb_runs(mouth.side, step, np.stack([wall[:, 0], -wall[:, 2]], axis=1) if len(wall) else None, mouth.ways)
        gaps = [(a, b) for a, b in gaps if b - a >= 1e-3 and any(a - fields.WAY_AT <= w <= b + fields.WAY_AT for w in mouth.ways)]
        tops = [hill_over(hill_cut, a, b) for a, b in gaps]

        def arch_at(at, x, y, gaps=gaps, tops=tops):
            out = roof_at(x, y)
            for (a, b), top in zip(gaps, tops, strict=True):
                out = np.where((at >= a) & (at <= b), np.minimum(out, top), out)
            return out

        def arch_over(x, y, line=line, arch_at=arch_at):
            at = (x - line.x0) * line.ux + (y - line.y0) * line.uy
            return arch_at(at, *line.at(at, 0.0))

        ends = [x for run in runs for x in run] + [c[i] for c in roof_cuts + hill_cut for i in (0, 2)]
        marks = np.unique(np.round(np.concatenate([np.arange(0.0, line.length, FACE_COLUMN), ends]), 4))
        for name in parts:
            parts[name] = refined(parts[name], line, cut[name], marks)
        for name in parts:
            parts[name] = stood(f, mouth, parts[name], seed, 0.0 if name == "hill" else 2.0 * joins.COLLAR_SUNK)
        front, foot_edge = face(mouth, cuts, marks, roof_cuts, runs, ground_at, arch_at, hill_cut, hill_at)
        parts["hill"] = joined([parts["hill"], stood(f, mouth, front, seed), reveal(f, mouth, foot_edge, seed, 2.0 * joins.COLLAR_SUNK)])
        for k, (a, b) in enumerate(gaps):
            sill = joins.sill(line, (a, b), ground_at, mouth.over.floor, joins.sill_reach(line, (a, b), shafts))
            parts["floor"] = joined([parts["floor"], sill])
            top = tops[k]
            if not np.isfinite(top):
                continue
            x, y = line.at(np.linspace(a, b, max(3, int(np.ceil((b - a) / FACE_COLUMN)) + 1)), 0.0)
            foot = float(min(mouth.over.floor, ground_at(x, y).min())) - joins.LIP_FOOT
            made = joins.lip(f, line, (a, b), [w for w in mouth.ways if a <= w <= b], foot, mouth.over.floor,
                             arch_over, seed, -joins.RELIEF, top,
                             lambda x, y, line=line, roof_cuts=roof_cuts: np.fmax(roof_at(x, y), highest(roof_cuts, (x - line.x0) * line.ux + (y - line.y0) * line.uy)),
                             kept_clear(mouth, (a, b), top - mouth.over.floor))
            if made is None:
                continue
            lo, hi = shared_out(gaps, k, line.length)
            made, _cut = cut_box(made, [lambda v, lo=lo, line=line: place_of(line, v)[0] - lo]) if k else (made, [])
            made, _cut = cut_box(made, [lambda v, hi=hi, line=line: hi - place_of(line, v)[0]]) if k < len(gaps) - 1 else (made, [])
            parts["hill"] = joined([parts["hill"], made])
    return parts


def crossing_heights(v, tri, axis, line, along):
    """The highest crossing of the mesh (`v`, `tri`) with the upright plane where plan axis `axis` (0 x, 1 y) is `line`, at each of `along` on it; -inf where none is."""
    out = np.full(len(along), -np.inf)
    if not len(tri):
        return out
    plan = np.stack([v[:, 0], -v[:, 2]], axis=1)
    off = plan[tri][:, :, axis] - line
    cut = (off.min(axis=1) <= 0.0) & (off.max(axis=1) >= 0.0) & (off.max(axis=1) > off.min(axis=1))
    for corners, o in zip(tri[cut], off[cut], strict=True):
        ends = []
        for i, j in ((0, 1), (1, 2), (2, 0)):
            if (o[i] <= 0.0) != (o[j] <= 0.0):
                t = o[i] / (o[i] - o[j])
                p, q = corners[i], corners[j]
                ends.append((plan[p, 1 - axis] + (plan[q, 1 - axis] - plan[p, 1 - axis]) * t, v[p, 1] + (v[q, 1] - v[p, 1]) * t))
        if len(ends) != 2:
            continue
        (a, low), (b, high) = sorted(ends)
        on = (along >= a) & (along <= b)
        out[on] = np.maximum(out[on], low + (high - low) * (along[on] - a) / max(b - a, 1e-9))
    return out
