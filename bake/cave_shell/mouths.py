"""The rock round a mouth, where a cave meets open land inside one place (rooms.natural_mouth(), fact shell.natural_mouth).

The cave's hollow runs on past the room's side (fields.stub()) and the hill over it falls off into the open room. opened() ends the hollow just
inside the side (shortened()), lays the hill's own front over the whole side down to the ground, its border the hill's own points (front()), opens it
round the hollow's edge (Opening) and closes the rock between the two edges (lip()). Every edge is shared, so no line of sight passes between them.
CUT: units into the rock the hollow ends. DEEP: how far in the front meets the hill. PAST: how far out both are cut away. FACE_SINK: the
front's foot below the ground."""
from __future__ import annotations

from collections import deque
from typing import NamedTuple

import numpy as np

from bake.cave_shell import field as fields
from bake.cave_shell import joins
from bake.cave_shell import rooms as R
from bake.shared.noise import value_noise

PAST = fields.MOUTH_REACH + 2.0
CUT, DEEP = 0.35, 3.0
FACE_COLUMN, FACE_ROWS = 0.25, 13
FACE_SINK, FOOT_LEAST = 0.7, 0.02
BORDER_STEP, END_FADE, BESIDE = 0.5, 2.5, 0.01
BROW, BROW_FADE, BROW_DEEP = 0.9, 2.5, 1.5
RECESS_SLOPE = 0.4
SPRING, ROUND = 0.45, 2.6
FLARE_LEAST, FLARE_MOST, CROWN_FLARE = 0.15, 0.5, 0.2
LIP_RINGS, LIP_TURN = 3, 0.8
WELD, SAME, STEP_LEAST = 4, 1e-6, 1e-3
HOLLOW = ("walls", "walls_high", "ceiling", "dark", "end", "end_high")
GROUND, COVERS = ("floor", "bed"), ("rim", "cap")
SEAMED = (*GROUND, "lid", *HOLLOW)


class Window(NamedTuple):
    """The clear opening of a way: `half` its width, `height` over the ground, None where the hollow's own roof is its head."""

    half: float
    height: float | None


class Mouth(NamedTuple):
    """One side's mouth: `room` the cave's room; `line` along it, deep positive into the cave; `side` (x0, y0, x1, y1); `over` the open room;
    `ways` where the ways' walking lines cross, along the side; `windows` each way's own clear Window."""

    room: str
    line: joins.Side
    side: tuple
    over: object
    ways: tuple
    windows: tuple


def natural(f):
    """The storey's ways out that end in a natural mouth: [(room, step, other room)]."""
    return [(r, d, o) for r, d, _w, o in getattr(f, "stubs", []) if R.natural_mouth(f.place, r.id, o, d)]


def hilled(place, k, step, other):
    """Whether the shell builds its hill over what the way of room `k` across its side `step` opens onto (rooms.across()): land of the place
    under the open sky beside it. Land of the world, and the outside cell of a way out to land held elsewhere, stand outside the shell."""
    if (k, (int(step[0]), int(step[1]))) in place.outside:
        return False
    o = place.rooms.get(str(other))
    return o is not None and not o.shell and not o.covered


def flat(f):
    """The rows of f.mouths that keep the flat face (mesh.mouth_face())."""
    keys = {(r.id, (int(d[0]), int(d[1]))) for r, d, o in natural(f) if hilled(f.place, r.id, d, o)}
    return [row for row in getattr(f, "mouths", []) if (row[0].id, (int(row[1][0]), int(row[1][1]))) not in keys]


def mouths_of(f):
    """[Mouth] of the storey, one a side: two ways across one side share its face."""
    sides, framed = {}, fields.framed_by_side(f.place)
    for r, d, other in natural(f):
        if not hilled(f.place, r.id, d, other):
            continue
        over = R.across(f.place, r.id, other, d)
        side = R.shared_side(r, over)
        line = joins.Side(side, (-int(d[0]), -int(d[1])))
        bx, by = R.side_point(r, d)
        ways = sides.setdefault(side, (r.id, line, over, []))[3]
        window = fields.window_of(framed, r.id, (int(d[0]), int(d[1])), over)
        clear = Window(r.way, None) if window is None else Window(r.way_frame.shape(float(window["width"])) / 2.0, r.way_frame.shape(float(window["height"])))
        ways.append((float((bx - line.x0) * line.ux + (by - line.y0) * line.uy), clear))
    return [Mouth(room, line, side, over, *zip(*ways, strict=True)) for side, (room, line, over, ways) in sides.items()]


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


def seamed(parts, planes):
    """`parts` with every part of the closed hollow (SEAMED) cut along each of `planes`, its triangles all kept: a cut through one part splits
    the edges it shares with the others at the same points, so the seams stay closed far from the mouth too."""
    out = dict(parts)
    for name in SEAMED:
        if name in out and len(out[name][1]):
            v, tri = out[name]
            for plane in planes:
                v, over, under, _value = split(v, tri, plane(v))
                tri = np.concatenate([over, under])
            out[name] = (v, tri)
    return out


def place_of(line, v):
    """(along the side, into the rock) of points."""
    x, y = v[:, 0] - line.x0, -v[:, 2] - line.y0
    return x * line.ux + y * line.uy, x * line.step[0] + y * line.step[1]


def standing(line, along, height, deep):
    x, y = line.at(along, deep)
    return np.stack([x, height, -y], axis=1)


def before(line, deep):
    """The planes (cut_box()) of the box from PAST units out in the open room to `deep` units into the rock, over the whole side."""
    return [lambda v: place_of(line, v)[1] - deep, lambda v: -place_of(line, v)[0], lambda v: place_of(line, v)[0] - line.length,
            lambda v: -PAST - place_of(line, v)[1]]


def highest(rows, at):
    """The highest of the edges `rows` [(along, height, along, height)], each from left to right, over each of `at`; -inf where none passes."""
    if not len(rows):
        return np.full(len(at), -np.inf)
    a, low, b, high = np.asarray(rows).T
    share = (at[:, None] - a) / np.maximum(b - a, 1e-12)
    return np.where((share >= 0.0) & (share <= 1.0), low + (high - low) * share, -np.inf).max(axis=1)


def skyline(rows, step):
    """[(along, height)] over 0..1 of the upper edge of `rows` (highest()): every end of an edge and every crossing of two on it, a step up or down as two
    points in one place, and where no edge passes a point each `step` with the height -inf."""
    rows = [row if row[0] <= row[2] else (*row[2:], *row[:2]) for row in rows if abs(row[0] - row[2]) > SAME]
    at = [np.linspace(0.0, 1.0, int(np.ceil(1.0 / step)) + 1)]
    at[0] = at[0][~np.isfinite(highest(rows, at[0])) | np.isin(at[0], (0.0, 1.0))]
    if rows:
        a, low, b, high = np.array(rows).T
        slope = (high - low) / (b - a)
        lean, height = slope[:, None] - slope[None, :], (low - slope * a)[None, :] - (low - slope * a)[:, None]
        with np.errstate(divide="ignore", invalid="ignore"):
            cross = height / lean
        at += [a, b, cross[(cross > np.maximum(a[:, None], a[None, :])) & (cross < np.minimum(b[:, None], b[None, :]))]]
    at = np.unique(np.clip(np.concatenate(at), 0.0, 1.0))
    at = at[np.append(True, np.diff(at) > 4.0 * SAME)]
    out = []
    for share, left, right in zip(at, highest(rows, at - SAME), highest(rows, at + SAME), strict=True):
        left, right = (right if share <= SAME else left), (left if share >= 1.0 - SAME else right)
        out += [(share, left)] if left == right or abs(left - right) < STEP_LEAST else [(share, left), (share, right)]
    return np.array(out)


def joined(parts):
    at, vs, ts = 0, [np.zeros((0, 3))], [np.zeros((0, 3), int)]
    for v, tri in parts:
        vs.append(v)
        ts.append(tri + at)
        at += len(v)
    return np.concatenate(vs), np.concatenate(ts)


def eased(x):
    x = np.clip(x, 0.0, 1.0)
    return x * x * (3.0 - 2.0 * x)


def welded(v):
    return np.unique(np.round(v, WELD), axis=0, return_inverse=True)[1].reshape(-1)


def groups(n, pairs):
    """A number for each of `n` points, the same for points `pairs` join."""
    mark = np.arange(n)
    while len(pairs):
        low = np.minimum(mark[pairs[:, 0]], mark[pairs[:, 1]])
        fresh = mark.copy()
        np.minimum.at(fresh, mark[pairs[:, 0]], low)
        np.minimum.at(fresh, mark[pairs[:, 1]], low)
        fresh = fresh[fresh]
        if np.array_equal(fresh, mark):
            break
        mark = fresh
    return mark


def walked(rows):
    """The points of the chain of edges `rows` [(point, point)] in order from one end to the other; none where it has no two ends."""
    beside = {}
    for a, b in rows:
        beside.setdefault(a, []).append(b)
        beside.setdefault(b, []).append(a)
    ends = [p for p, near in beside.items() if len(near) == 1]
    if len(ends) != 2:
        return []
    came, line = {ends[0]: None}, deque([ends[0]])
    while line:
        p = line.popleft()
        for q in beside[p]:
            if q not in came:
                came[q] = p
                line.append(q)
    if ends[1] not in came:
        return []
    chain = [ends[1]]
    while came[chain[-1]] is not None:
        chain.append(came[chain[-1]])
    return chain


def shortened(parts, line, ways):
    """(`parts` with the hollows the `ways` (along the side) leave through ended CUT units into the rock, [points] each one's own edge there, up one
    wall, over the roof and down the other). What stands past the cut goes as far as it hangs together with that edge, and any piece that
    reaches out of the front's face, where no rock stands round it: a hollow in the rock that no way crosses keeps its walls."""
    names = [name for name in HOLLOW if name in parts and len(parts[name][1])]
    if not names:
        return parts, []
    rows, at = [], 0
    for name in names:
        v, tri = parts[name]
        points, inner, outer, _value = split(v, tri, place_of(line, v)[1] - CUT)
        rows.append((name, points, inner, outer, at))
        at += len(points)
    v = np.concatenate([row[1] for row in rows])
    same = welded(v)
    where = np.zeros((same.max() + 1, 3))
    where[same] = v
    inner = whole(same[np.concatenate([row[2] + row[4] for row in rows])])
    outer = same[np.concatenate([row[3] + row[4] for row in rows])]
    met = np.array(sorted(edges(inner) & edges(whole(outer))), int).reshape(-1, 2)
    along, deep = place_of(line, where)
    met = met[(np.abs(deep[met]) - CUT < 1e-3).all(axis=1)]
    chained, hanging = groups(len(where), met), groups(len(where), np.concatenate([outer[:, :2], outer[:, 1:]]))
    chains, gone = [], np.zeros(len(where), bool)
    for one in np.unique(chained[met[:, 0]]) if len(met) else []:
        mine = met[chained[met[:, 0]] == one]
        reach = along[mine]
        if not any(reach.min() <= way <= reach.max() for way in ways):
            continue
        chain = walked(mine.tolist())
        if not chain:
            continue
        chains.append(where[chain if along[chain[0]] < along[chain[-1]] else chain[::-1]])
        gone |= np.isin(hanging, np.unique(hanging[mine]))
    if chains:
        out_of = np.zeros(len(where), bool)
        out_of[outer] = True
        gone |= np.isin(hanging, np.unique(hanging[out_of & (deep < -joins.RELIEF) & (deep > -PAST) & (along > 0.0) & (along < line.length)]))
    out = dict(parts)
    for name, points, kept, past, first in rows:
        out[name] = (points, np.concatenate([kept, past[~gone[same[past[:, 0] + first]]]]))
    return out, chains


def outside(edge, along, height):
    """How far points lie outside the outline `edge` [(along, height)], closed between its ends: negative inside it."""
    points = np.stack([along, height], axis=1)
    a, b = edge, np.roll(edge, -1, axis=0)
    run = b - a
    share = np.clip(((points[:, None] - a) * run).sum(axis=2) / np.maximum((run ** 2).sum(axis=1), 1e-12), 0.0, 1.0)
    far = np.linalg.norm(points[:, None] - a - share[:, :, None] * run, axis=2).min(axis=1)
    over = (a[:, 1] > height[:, None]) != (b[:, 1] > height[:, None])
    with np.errstate(divide="ignore", invalid="ignore"):
        cross = a[:, 0] + (height[:, None] - a[:, 1]) * run[:, 0] / run[:, 1]
    inside = (over & (along[:, None] < cross)).sum(axis=1) % 2 == 1
    return np.where(inside, -far, far)


class Opening(NamedTuple):
    """The outline of a mouth on the rock's front: `middle` along the side, half as wide as `half`, `top` its crown's height, `floor` the ground's.
    `hollow`: the hollow's own edge [(along, height)] where that is the opening, which the outline then never cuts into; else None."""

    middle: float
    half: float
    top: float
    floor: float
    hollow: np.ndarray | None

    def past(self, along, height, seed):
        """How far points of the front lie past the outline: negative in the opening. Upright below the spring, round over it, ragged all round."""
        half = self.half + FLARE_LEAST + (FLARE_MOST - FLARE_LEAST) * value_noise(height / 0.9 + seed, np.sign(along - self.middle) * 3.7 + self.middle)
        top = self.top + CROWN_FLARE * value_noise(along / 0.8 - seed, np.full(np.shape(along), self.middle))
        spring = self.floor + SPRING * (self.top - self.floor)
        across, up = np.abs(along - self.middle) / half, np.maximum(height - spring, 0.0) / (top - spring)
        out = (across ** ROUND + up ** ROUND) ** (1.0 / ROUND) - 1.0
        return out if self.hollow is None else np.minimum(out, (outside(self.hollow, along, height) - FLARE_LEAST) / half)


def opening_of(mouth, chain, floor):
    """The Opening of a mouth round a hollow's edge `chain` (shortened()). A way with a frame or a leaf in it: its window (field.window_of()). A
    way with nothing in its opening: the shell's own hollow (way_records.plain_windows()), round about its way (field.level_ways()) as high as its roof."""
    along = place_of(mouth.line, chain)[0]
    mine = [(at, window) for at, window in zip(mouth.ways, mouth.windows, strict=True) if along.min() <= at <= along.max()]
    low = max(min(at - window.half for at, window in mine), float(along.min()))
    high = min(max(at + window.half for at, window in mine), float(along.max()))
    tall = [window.height for _at, window in mine if window.height is not None]
    framed = len(tall) == len(mine)
    foot = np.array([[along[-1], floor - PAST], [along[0], floor - PAST]])
    return Opening((low + high) / 2.0, (high - low) / 2.0, floor + max(tall) if framed else float(chain[:, 1].max()), floor,
                   None if framed else np.concatenate([np.stack([along, chain[:, 1]], axis=1), foot]))


def zipped(one, other, at_one, at_other):
    """The triangles between two chains of points (their numbers `one` and `other`), each where `at_one` and `at_other` say, both rising."""
    tri, i, j = [], 0, 0
    while i < len(one) - 1 or j < len(other) - 1:
        if j == len(other) - 1 or (i < len(one) - 1 and at_one[i + 1] <= at_other[j + 1]):
            tri.append((one[i], other[j], one[i + 1]))
            i += 1
        else:
            tri.append((one[i], other[j], other[j + 1]))
            j += 1
    return np.array(tri, int).reshape(-1, 3)


def border(line, cuts, height_at):
    """[(points, where)] of the four sides of the front's plan (before()), round it from the open room's left corner: the cut hill's own points where the
    hill was cut there, else the front's. `where`: the side's number and the share of it a point stands at."""
    corners = [(0.0, -PAST), (line.length, -PAST), (line.length, DEEP), (0.0, DEEP), (0.0, -PAST)]
    out = []
    for k, plane in enumerate((3, 2, 0, 1)):
        (s0, d0), (s1, d1) = corners[k], corners[k + 1]
        long = abs(s1 - s0) + abs(d1 - d0)
        rows = []
        for a, b in cuts.get(plane, []):
            along, deep = place_of(line, np.stack([a, b]))
            t = (np.abs(along - s0) + np.abs(deep - d0)) / long
            rows.append((float(t[0]), float(a[1]), float(t[1]), float(b[1])))
        t, top = skyline(rows, BORDER_STEP / long).T
        along, deep = s0 + (s1 - s0) * t, d0 + (d1 - d0) * t
        out.append((standing(line, along, np.where(np.isfinite(top), top, height_at(along, deep)), deep)[:-1], k + t[:-1]))
    return np.concatenate([v for v, _t in out]), np.concatenate([t for _v, t in out])


def standing_top(line, parts):
    """top(along, deep) of the highest of the meshes `parts` over plan points about the front's box (before()); -inf where none stands."""
    plans, cells, first = [], [], 0
    for v, tri in parts:
        along, deep = place_of(line, v)
        near = (along[tri].max(axis=1) > -1.0) & (along[tri].min(axis=1) < line.length + 1.0) \
            & (deep[tri].max(axis=1) > -PAST - 1.0) & (deep[tri].min(axis=1) < DEEP + 1.0)
        plans.append(np.stack([along, v[:, 1], -deep], axis=1))
        cells.append(tri[near] + first)
        first += len(v)
    plan, cells = np.concatenate(plans), np.concatenate(cells)

    def top(along, deep):
        out = np.full(len(along), -np.inf)
        for at in np.unique(along):
            here = along == at
            out[here] = crossing_heights(plan, cells, 0, at, deep[here])
        return out

    return top


def front(f, line, cuts, spans, seed, ground_at, hill_at, own, bed):
    """(points, triangles) of the rock's front over the whole side: the hill's own top (`own`, standing_top()) as far as the side, from there falling to the ground within
    joins.RELIEF as a round broken face (joins.relief()), and near the side's ends the hill as it stands beside it. Its border is the edge the
    hill was cut along (`cuts`), point for point, so the hill runs on into it. Over the openings (`spans` along the side) stands a brow, BROW higher."""
    columns = np.linspace(0.0, line.length, int(np.ceil(line.length / FACE_COLUMN)) + 1)[1:-1]
    solid = (joins.solid_depth(f, line, columns) + RECESS_SLOPE * np.abs(columns[:, None] - columns[None, :])).min(axis=1)

    def height_at(along, deep):
        x, y = line.at(along, np.maximum(deep, 0.0))
        near = np.max([1.0 - np.maximum(np.maximum(lo - along, along - hi), 0.0) / BROW_FADE for lo, hi in spans], axis=0)
        whole_ = eased(np.minimum(along, line.length - along) / END_FADE)
        brow = BROW * eased(near) * (1.0 - eased((deep - BROW_DEEP) / (DEEP - BROW_DEEP))) * whole_
        foot = np.minimum(ground_at(x, y), bed) - FACE_SINK
        falls = np.sqrt(1.0 - np.clip(-deep / joins.RELIEF, 0.0, 1.0) ** 2)
        stood = own(along, np.maximum(deep, 0.0))
        smooth = hill_at(x, y, 0.0)
        top = hill_at(x, y, brow) + np.maximum(stood - smooth, 0.0)
        made = foot + np.maximum(top - foot, 0.0) * falls
        end = np.where(along < line.length / 2.0, -BESIDE, line.length + BESIDE)
        beside, level = (np.maximum(own(end, at), hill_at(*line.at(end, at), 0.0)) for at in (deep, np.maximum(deep, 0.0)))
        beside = beside + np.maximum(np.maximum(stood, smooth) - level, 0.0) * falls
        return made * whole_ + beside * (1.0 - whole_)

    turn = np.linspace(0.0, np.pi / 2.0, FACE_ROWS)
    rows = np.concatenate([np.arange(BORDER_STEP - PAST, -1.5 * joins.RELIEF, BORDER_STEP), -joins.RELIEF * np.cos(turn), np.arange(BORDER_STEP, DEEP - BORDER_STEP / 2.0, BORDER_STEP)])
    n, m = len(columns), len(rows)
    A, D = (part.reshape(-1) for part in np.meshgrid(columns, rows))
    H = height_at(A, D)
    held = 1.0 - eased((D - CUT) / (BROW_DEEP - CUT))
    moved = D + held * joins.relief(line, A, H, seed, np.tile(solid, m))
    k = (np.arange(m - 1)[:, None] * n + np.arange(n - 1)[None, :]).reshape(-1)
    grid = np.stack([k, k + n, k + 1, k + 1, k + n, k + n + 1], axis=1).reshape(-1, 3)
    edge, where = border(line, cuts, height_at)
    ring = np.concatenate([np.arange(n - 1), np.arange(m - 1) * n + n - 1, (m - 1) * n + np.arange(n - 1, 0, -1), np.arange(m - 1, 0, -1) * n])
    side = np.repeat(np.arange(4), [n - 1, m - 1, n - 1, m - 1])
    deep = (D[ring] + PAST) / (DEEP + PAST)
    along = A[ring] / line.length
    at = side + np.choose(side, [along, deep, 1.0 - along, 1.0 - deep])
    first = n * m
    between = zipped(np.append(first + np.arange(len(edge)), first), np.append(ring, ring[0]), np.append(where, 4.0), np.append(at, 4.0 + at[0]))
    v, tri = np.concatenate([standing(line, A, H, moved), edge]), whole(np.concatenate([grid, between]))
    left = line.ux * line.step[1] - line.uy * line.step[0] < 0.0
    return v, tri[:, ::-1] if left else tri


def spaced(chain, count):
    """`count` points evenly along a chain, and the share of its length each of its own points stands at."""
    run = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(chain, axis=0), axis=1))])
    run /= run[-1]
    even = np.linspace(0.0, 1.0, count)
    return np.stack([np.interp(even, run, chain[:, i]) for i in range(3)], axis=1), run


def lip(line, outer, inner):
    """(points, triangles) of the rock between the opening's edge on the front (`outer`) and the hollow's own edge (`inner`), both from left to
    right: round, along the rock's front where that is the outer side of the opening and into the rock where the front already stands in it. Both
    edges keep their own points."""
    count = max(len(outer), len(inner))
    (first, at_outer), (last, at_inner) = spaced(outer, count), spaced(inner, count)
    even = np.linspace(0.0, 1.0, count)
    (s0, d0), (s1, d1) = place_of(line, first), place_of(line, last)
    middle = (s1.min() + s1.max()) / 2.0
    opens = eased(0.5 + (np.abs(s0 - middle) - np.abs(s1 - middle) + first[:, 1] - last[:, 1]) / LIP_TURN)
    chains, at = [outer], [at_outer]
    for turn in np.linspace(0.0, np.pi / 2.0, LIP_RINGS + 2)[1:-1]:
        early, late = np.sin(turn), 1.0 - np.cos(turn)
        flat, deep = late + (early - late) * opens, early + (late - early) * opens
        chains.append(standing(line, s0 + (s1 - s0) * flat, first[:, 1] + (last[:, 1] - first[:, 1]) * flat, d0 + (d1 - d0) * deep))
        at.append(even)
    chains, at = [*chains, inner], [*at, at_inner]
    starts = np.cumsum([0] + [len(chain) for chain in chains])
    tri = np.concatenate([zipped(np.arange(a, b), np.arange(b, c), one, other)
                          for a, b, c, one, other in zip(starts[:-2], starts[1:-1], starts[2:], at[:-1], at[1:], strict=True)])
    left = line.ux * line.step[1] - line.uy * line.step[0] < 0.0
    return np.concatenate(chains), tri if left else tri[:, ::-1]


def apron(line, gap, edge, ground_at, level):
    """(points, triangles) of the ground through a mouth, from the cave's own ground at the side (`edge`: its points where it was cut there, so what
    moves them moves this with them) down or up to the open room's, `level`, where the front's foot stands. Beside the hollow (`gap` along the
    side) it runs on level under the rock, and there it laps under the cave's ground past the lip's foot."""
    ends = np.array([max(0.0, gap[0] - joins.SILL_LAP), min(line.length, gap[1] + joins.SILL_LAP)])
    along, deep = place_of(line, edge)
    on = (along > ends[0]) & (along < ends[1])
    order = np.argsort(along[on])
    own, points = along[on][order], edge[on][order]
    if len(own) < 2:
        own = np.linspace(*gap, int(np.ceil((gap[1] - gap[0]) / joins.SILL_STEP)) + 2)
        points = standing(line, own, ground_at(*line.at(own, 0.0)), np.zeros(len(own)))
    row = np.concatenate([points[:1], points, points[-1:]])
    along = np.concatenate([np.minimum(ends[:1], own[0]), own, np.maximum(ends[1:], own[-1])])
    row = np.concatenate([standing(line, along[:1], row[:1, 1], np.zeros(1)), points, standing(line, along[-1:], row[-1:, 1], np.zeros(1))])
    out, n = -np.linspace(0.0, joins.RELIEF + joins.PROUD, 5)[1:], len(row)
    share = eased(-out / joins.RELIEF)[:, None]
    falls = standing(line, np.tile(along, len(out)), (row[:, 1] + (level - joins.SILL_UNDER - row[:, 1]) * share).reshape(-1), np.repeat(out, n))
    k = (np.arange(len(out))[:, None] * n + np.arange(n - 1)[None, :]).reshape(-1)
    tri = np.concatenate([np.stack([k, k + n, k + 1], axis=1), np.stack([k + 1, k + n, k + n + 1], axis=1)])
    v = np.concatenate([row, falls])
    for one, two in ((along[0], own[0] + joins.SILL_LAP), (own[-1] - joins.SILL_LAP, along[-1])):
        A, D = (part.reshape(-1) for part in np.meshgrid(np.linspace(one, two, 4), [-CUT / 2.0, 0.0, CUT, 2.0 * CUT]))
        under = ground_at(*line.at(np.clip(A, own[0], own[-1]), np.maximum(D, 0.0)))
        under += (level - under) * eased(-D / joins.RELIEF) - joins.SILL_UNDER
        k = len(v) + (np.arange(3)[:, None] * 4 + np.arange(3)[None, :]).reshape(-1)
        tri = np.concatenate([tri, np.stack([k, k + 1, k + 4], axis=1), np.stack([k + 1, k + 5, k + 4], axis=1)])
        v = np.concatenate([v, standing(line, A, under, D)])
    left = line.ux * line.step[1] - line.uy * line.step[0] < 0.0
    return v, tri if left else tri[:, ::-1]


def opened(f, parts, seed, ground_at, hill_at, bed_of):
    """`parts` of a storey (mesh.build()) with its natural mouths made. `ground_at`(x, y): the cave's floor; `hill_at`(x, y, more): the hill's top, raised by
    `more`; `bed_of`(room): the lowest the open room's ground lies. A mouth no edge of the storey's hollow crosses
    is an error: flat() has already left out its flat face. A hidden way's patch is built round its own window alone (StoreyField), and a mouth past that has none."""
    for mouth in mouths_of(f) if "hill" in parts else []:
        line, over = mouth.line, mouth.over
        parts = seamed(parts, [lambda v, line=line: place_of(line, v)[1] - CUT, *before(line, 0.0)])
        parts, chains = shortened(parts, line, mouth.ways)
        if not chains:
            if f.window is not None:
                continue
            word = next(word for word, step in R.STEP.items() if step == (-line.step[0], -line.step[1]))
            raise ValueError("room %s, side %s, onto room %s: no edge of the cave's hollow crosses its mouth" % (mouth.room, word, over.id))
        own = standing_top(line, [parts[name][:2] for name in ("hill", "cap") if name in parts])
        edge = np.zeros((0, 3))
        for name in GROUND:
            if name in parts:
                parts[name], rows = cut_box(parts[name], before(line, 0.0))
                if name == "floor":
                    edge = parts[name][0][np.unique([i for plane, a, b in rows if plane == 0 for i in (a, b)]).astype(int)]
        for name in COVERS:
            if name in parts:
                parts[name] = cut_box(parts[name], before(line, DEEP))[0]
        (v, tri), rows = cut_box(parts["hill"], before(line, DEEP))
        cuts = {}
        for plane, a, b in rows:
            cuts.setdefault(plane, []).append((v[a], v[b]))
        openings = []
        for chain in chains:
            at = place_of(line, chain)[0]
            openings.append(opening_of(mouth, chain, float(ground_at(*line.at(np.array([at.min() + at.max()]) / 2.0, CUT))[0])))
        points, cells = front(f, line, cuts, [(o.middle - o.half, o.middle + o.half) for o in openings], seed, ground_at, hill_at, own, bed_of(over))
        made = []
        for chain, opening in zip(chains, openings, strict=True):
            along, deep = place_of(line, points)
            points, cells, cut_away, _value = split(points, cells, np.maximum(opening.past(along, points[:, 1], seed), deep - CUT))
            rim = points[walked(sorted(edges(cells) & edges(cut_away)))]
            if place_of(line, rim[[0, -1]])[0][0] > opening.middle:
                rim = rim[::-1]
            stands = np.nonzero(rim[:, 1] > bed_of(over) - FACE_SINK + FOOT_LEAST)[0]
            foot = np.array([0.0, bed_of(over) - FACE_SINK, 0.0])
            inner = np.concatenate([chain[:1] * [1.0, 0.0, 1.0] + foot, chain, chain[-1:] * [1.0, 0.0, 1.0] + foot])
            made.append(lip(line, rim[max(stands[0] - 1, 0):stands[-1] + 2], inner))
            along = place_of(line, chain)[0]
            gap = (float(along.min()), float(along.max()))
            parts["floor"] = joined([parts["floor"], apron(line, gap, edge, ground_at, bed_of(over))])
        parts["hill"] = joined([(v, tri), (points, cells)])
        parts["walls_high"] = joined([parts["walls_high"], *made])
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
