"""FIX.1305: the walk over a ledge, measured. The rock GroundWayBuilder draws for a course and its two legs (sections, facets and the blocks on the
lip), here in Python, and a figure's body swept along the route the game walks, from door to door: where any of it is in that rock, from a
step over the feet to its height. tests/ledge_points_smoke.gd does the same sweep over the sections the game's own builder makes; the fixture
tests/fixtures/ledge_points.json holds the sections for both.

    python3 -m tests.ledge_walk WORLD      the ledges of a bake folder (data/world, or a preview), measured on that folder's land"""
import itertools
import json
import math
import os
import re
import sys

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import way_shape  # noqa: E402
from bake.ways import ledge_shelf  # noqa: E402

PARTS = ("foot leg", "step on", "shelf", "step off", "top leg")
EVERY = 0.1
RINGS = 8
RAYS_OUT = (-0.45, -0.15, 0.2, 0.55, 0.9, 1.2)
SHEET = 0.005
SAME = 0.001
ASIDE = 0.0137
RAYS_UP = (-1.0, -0.6, -0.25, 0.15)


def source(*parts):
    with open(os.path.join(ROOT, "src", *parts), encoding="utf-8") as handle:
        return handle.read()


def numbers(text, name):
    said = re.search(r"^const %s(?:: \w+)? :?= (?:Vector[23]\()?([-0-9., ]+)\)?$" % name, text, re.M)
    found = [float(n) for n in said.group(1).split(",")]
    return found if len(found) > 1 else found[0]


BUILDER = source("runtime", "rooms", "ground_way_builder.gd")
TREAD, CHEEK, NOTCH, UNDER = (numbers(BUILDER, "LEDGE_" + name) for name in ("TREAD", "CHEEK", "NOTCH", "UNDER"))
HALF, BLOCK_EVERY, WANDER = (numbers(BUILDER, "LEDGE_" + name) for name in ("HALF", "BLOCK_EVERY", "WANDER"))
RAMPED = {int(k): (float(part), float(under)) for k, part, under in
          re.findall(r"(\d+): Vector2\(([0-9.]+), ([0-9.]+)\)", re.search(r"^const LEDGE_RAMPED.*$", BUILDER, re.M).group(0))}
PULL = numbers(BUILDER, "LUMP_PULL")
TALL = numbers(source("runtime", "ground", "settlement_houses.gd"), "FIGURE_HEIGHT")
BESIDE = TALL * numbers(source("runtime", "world", "room_occupants.gd"), "BODY_SHARE")
STEP = numbers(BUILDER, "STEP_RISE")
INTO = way_shape.number("ledge_into")
HEIGHTS = np.arange(STEP, TALL + 0.001, 0.06)
BODY = np.array([(0.0, 0.0)] + [(BESIDE * math.cos(k * math.tau / RINGS), BESIDE * math.sin(k * math.tau / RINGS)) for k in range(RINGS)])


def hashed(n, salt):
    h = math.sin(n * 127.1 + salt * 311.7) * 43758.5453
    return h - math.floor(h)


def between(pair, weight):
    return pair[0] + (pair[1] - pair[0]) * weight


def smooth(along, salt):
    whole = math.floor(along / WANDER)
    part = along / WANDER - whole
    return between((hashed(whole, salt), hashed(whole + 1.0, salt)), part * part * (3.0 - 2.0 * part))


def cut(along, room, seat):
    """GroundWayBuilder.ledge_cut(): the thirteen points of a section, each (out, up) from the course's point."""
    tread, cheek, notch = (between(pair, smooth(along, salt)) for pair, salt in ((TREAD, 1.0), (CHEEK, 2.0), (NOTCH, 3.0)))
    shape = ((HALF, -UNDER[0]), (HALF + 0.05, cheek * 0.5 - 0.35), (tread + 0.35, cheek), (tread, 0.0), (tread * 0.5, -0.03), (0.0, -0.05),
             (-tread * 0.5, -0.03), (-tread, 0.0), (-(tread + 0.3), notch), (-INTO, notch * 0.85), (-(INTO + 0.7), -0.9),
             (-(INTO + 0.7), -UNDER[2]), (0.2, -UNDER[1]))
    stand, edge, under, cheek_most, lip_most, ramp = room
    points = []
    for k, (x, y) in enumerate(shape):
        rough = 0.06 if 3 <= k <= 7 else 0.28 if k <= 1 else 0.18
        x += (hashed(seat * len(shape) + k, 31.0) - 0.5) * 2.0 * rough
        y += (hashed(seat * len(shape) + k, 37.0) - 0.5) * 2.0 * rough
        x = min(x - (stand if 9 <= k <= 11 else 0.0), edge)
        if k in (1, 2):
            y = min(y, lip_most)
        if k in (8, 9):
            y = min(y, cheek_most)
        elif k in (0, 1, 11, 12):
            y = max(y, -under)
        elif k == 10:
            y = max(y, -under * 0.5)
        if k in RAMPED:
            y = min(y, ramp * RAMPED[k][0] - RAMPED[k][1])
        points.append((x, y))
    return points


def cuts(course, legs):
    along, found = 0.0, []
    for i, room in enumerate(ledge_shelf.room(course, legs)):
        if i:
            along += math.hypot(course[i + 1][0] - course[i][0], course[i + 1][2] - course[i][2])
        found.append((along, room, cut(along, room, i)))
    return found


def ears(ring):
    """GroundWayBuilder.ledge_end(): the facets that close a section, each three of its corners."""
    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])

    left, found = list(range(len(ring))), []
    while len(left) > 2:
        best, least = 0, math.inf
        for j in range(len(left)):
            a, b, c = (ring[left[n % len(left)]] for n in (j - 1, j, j + 1))
            wide = cross(a, b, c)
            free = not any(cross(a, b, ring[n]) > 0.0 and cross(b, c, ring[n]) > 0.0 and cross(c, a, ring[n]) > 0.0 for n in left)
            rank = -1.0 if abs(wide) < 0.0001 else math.inf if wide < 0.0 else 0.0 if free else wide
            if rank < least:
                best, least = j, rank
        found.append((left[best - 1], left[best], left[(best + 1) % len(left)]))
        del left[best]
    return found


def rings_of(course, legs):
    foot, treads = np.array(course[0]), [np.array(p) for p in course[1:-1]]
    out = np.array([foot[0] - course[-1][0], 0.0, foot[2] - course[-1][2]])
    out, up = out / np.linalg.norm(out), np.array([0.0, 1.0, 0.0])
    sections = [points for _along, _room, points in cuts(course, legs)]
    return out, treads, sections, [[p - foot + out * x + up * y for x, y in points] for p, points in zip(treads, sections, strict=True)]


def facets(course, legs):
    """The facets of the sections and of the ends that close them as GroundWayBuilder.ledge() winds them, clockwise seen from the front: (tread, [(ring, corner of the section)],
    [the three points]), from the course's foot."""
    out, treads, sections, rings = rings_of(course, legs)
    up, found = np.array([0.0, 1.0, 0.0]), []

    def lay(i, half, turned):
        corners = [half[0], half[2], half[1]] if turned else list(half)
        points = [rings[n][m] for n, m in corners]
        if np.linalg.norm(np.cross(points[1] - points[0], points[2] - points[0])) >= 0.000001:
            found.append((i, corners, points))

    def close(i, turned):
        for ear in ears(sections[i]):
            lay(i, [(i, k) for k in ear], turned)

    before = False
    for i, ring in enumerate(rings[:-1]):
        turned = (treads[i + 1] - treads[i]).dot(np.cross(out, up)) > 0.0
        if i == 0 or turned != before:
            close(i, before if i else not turned)
        before = turned
        for k in range(len(ring)):
            a, a_next, b, b_next = (i, k), (i, (k + 1) % len(ring)), (i + 1, k), (i + 1, (k + 1) % len(ring))
            halves = ((a, a_next, b_next), (a, b_next, b)) if hashed(i * len(ring) + k, 43.0) < 0.5 else ((a, a_next, b), (a_next, b_next, b))
            for half in halves:
                lay(i, half, turned)
    close(len(rings) - 1, before)
    return out, found


def judged(course, legs, found):
    """(facets judged, those whose front is not the side the section turns away from its rock, edges no judged facet stands on): the facets between
    sections, by their points alone, against every edge of the two sections of every strip that has a length. check_winding() of
    tests/ledge_points_smoke.gd does the same on the mesh drawn."""
    out, treads, _sections, rings = rings_of(course, legs)
    lanes = np.cross(out, (0.0, 1.0, 0.0))
    ring_of = {tuple(p): i for i, ring in enumerate(rings) for p in ring}
    edges = {}
    for i, (a, b) in enumerate(itertools.pairwise(rings)):
        for ring in (a, b) if abs((treads[i + 1] - treads[i]).dot(lanes)) > SAME else ():
            for p, q in zip(ring, ring[1:] + ring[:1], strict=True):
                if np.linalg.norm(q - p) > SAME:
                    edges[i, tuple(p), tuple(q)] = False
    seen, wrong = 0, []
    for i, corners, points in found:
        keys = [tuple(p) for p in points]
        strip = min(ring_of[key] for key in keys)
        if strip == max(ring_of[key] for key in keys):
            continue
        front = -np.cross(points[1] - points[0], points[2] - points[0])
        stands = [(p, q) for p in range(3) for q in range(3) if (strip, keys[p], keys[q]) in edges]
        edges.update({(strip, keys[p], keys[q]): True for p, q in stands})
        seen += bool(stands)
        if stands and not any(front.dot(np.cross(points[q] - points[p], lanes)) > 0.0 for p, q in stands):
            wrong.append((i, corners))
    return seen, wrong, [edge for edge, met in edges.items() if not met]


def ends_of(course):
    """The sections where the rock ends: the first, the last and those where the lanes turn."""
    across = [p[0] for p in ledge_shelf._frame(course)]
    return {i for i in range(len(across)) if i in (0, len(across) - 1) or (across[i] - across[i - 1]) * (across[i + 1] - across[i]) < 0.0}


def within(section, ring):
    """A point sure to be in the rock of a section: the middle of the widest facet that closes it (ledge_end())."""
    return max((np.array([ring[k] for k in ear]) for ear in ears(section)), key=lambda t: np.linalg.norm(np.cross(t[1] - t[0], t[2] - t[0]))).mean(0)


def hollow(course, legs, found):
    """(rays, those that meet the back of a facet first (no front within SHEET of it), those that meet no front at all, looks at the middle of a section that meet nothing): along the lanes at every section from both sides, and
    straight up and slanting up along the lanes from below, all begun outside the rock."""
    out, treads, sections, rings = rings_of(course, legs)
    up = np.array([0.0, 1.0, 0.0])
    foot, lanes = np.array(course[0]), np.cross(out, up)
    middles = [within(section, ring) for section, ring in zip(sections, rings, strict=True)]
    corners = np.array([points for _i, _corners, points in found])
    one, two = corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]
    fronts = -np.cross(one, two)
    rays = back = none = unseen = 0
    for toward in (lanes, -lanes, up, up + lanes, up - lanes):
        side = np.cross(toward, two)
        flat = (one * side).sum(1)
        met = np.abs(flat) > 1e-12
        a, e, f, s, d, n = corners[met, 0], one[met], two[met], side[met], flat[met], fronts[met]
        for i, p in enumerate(treads):
            aside = treads[i + 1] - p if i + 1 < len(treads) else treads[i - 1] - p
            aside = lanes * math.copysign(ASIDE, aside.dot(lanes))
            aims = [middles[i]] + [p - foot + out * x + up * y for x in RAYS_OUT for y in (RAYS_UP if toward[1] == 0.0 else (0.0,))]
            for k, aim in enumerate(aims):
                start = aim - toward * 100.0 + aside
                gone = start - a
                u = (gone * s).sum(1) / d
                q = np.cross(gone, e)
                v = (q @ toward) / d
                hit = (u >= 0.0) & (v >= 0.0) & (u + v <= 1.0)
                if not hit.any():
                    unseen += k == 0
                    continue
                far = (f * q).sum(1)[hit] / d[hit]
                faces = n[hit] @ toward < 0.0
                rays += 1
                back += not faces[far <= far.min() + SHEET].any()
                none += not faces.any()
    return rays, back, none, unseen


class Rock:
    """The drawn rock of a ledge in its own frame: x along the lanes, y out from the face, height."""

    def __init__(self, course, legs):
        self.plane = ledge_shelf._plane(course)
        self.treads = [self.plane(p) for p in course[1:-1]]
        self.cuts = cuts(course, legs)
        self.rings = [np.array([(p[1] + x, p[2] + y) for x, y in points]) for p, (_along, _room, points) in zip(self.treads, self.cuts, strict=True)]
        self.blocks = []
        next_at = BLOCK_EVERY * (0.3 + 0.7 * smooth(0.0, 6.0))
        for p, (along, room, points) in zip(self.treads, self.cuts, strict=True):
            if along < next_at or min(room[1], room[4]) < ledge_shelf.FREE:
                continue
            next_at = along + BLOCK_EVERY * (0.6 + 0.8 * smooth(along, 7.0))
            size = [between(pair, smooth(along, salt)) for pair, salt in (((0.35, 0.75), 8.0), ((0.3, 0.6), 9.0), ((0.4, 0.9), 10.0))]
            size = [n * min(1.0, (points[2][0] - ledge_shelf.BODY) / (PULL[1] * 0.5 * math.hypot(size[0], size[2]))) for n in size]
            self.blocks.append((p[0], p[1] + points[2][0], p[2] + points[2][1] + size[1] * 0.2, size))

    def holds(self, across, out, heights):
        """Whether each point is in the rock: `across` and `out` one a column, `heights` a row of heights for each. A slice of a strip at `across` is
        the ring its facets make there; a block counts as the round of its corners at their farthest."""
        got = np.zeros(heights.shape, bool)
        for i, (a, b) in enumerate(itertools.pairwise(self.rings)):
            near, far = self.treads[i][0], self.treads[i + 1][0]
            if near == far:
                continue
            t = (across - near) / (far - near)
            lies = np.nonzero((t >= 0.0) & (t <= 1.0) & (out >= min(a[:, 0].min(), b[:, 0].min())) & (out <= max(a[:, 0].max(), b[:, 0].max())))[0]
            if not len(lies):
                continue
            t = t[lies][:, None, None]
            first = np.array([hashed(i * len(a) + k, 43.0) < 0.5 for k in range(len(a))])[:, None]
            from_a, to_b = np.where(first, a, np.roll(a, -1, 0)), np.where(first, np.roll(b, -1, 0), b)
            ring = np.empty((len(lies), 2 * len(a), 2))
            ring[:, ::2] = a + (b - a) * t
            ring[:, 1::2] = from_a + (to_b - from_a) * t
            after, x = np.roll(ring, -1, 1), out[lies][:, None]
            turns = ((ring[..., 0] <= x) & (after[..., 0] > x)) * 1 - ((ring[..., 0] > x) & (after[..., 0] <= x)) * 1
            wide = after[..., 0] - ring[..., 0]
            y = ring[..., 1] + (after[..., 1] - ring[..., 1]) * (x - ring[..., 0]) / np.where(wide == 0.0, 1.0, wide)
            got[lies] |= ((y[:, :, None] > heights[lies][:, None, :]) * turns[:, :, None]).sum(1) != 0
        for x, y, high, size in self.blocks:
            within = np.hypot(across - x, out - y) < PULL[1] * 0.5 * math.hypot(size[0], size[2])
            got |= within[:, None] & (np.abs(heights - high) < PULL[1] * 0.5 * size[1])
        return got


def route(course, legs):
    """The route ground_anchor.walked() gives, every EVERY of it: (its part, the length it stands for, the point)."""
    treads = list(course[1:-1])
    found = []
    for part, points in zip(PARTS, (list(legs[0]), [legs[0][-1], treads[0]], treads, [treads[-1], legs[1][-1]], list(reversed(legs[1]))), strict=True):
        for a, b in itertools.pairwise(points):
            level = math.hypot(b[0] - a[0], b[2] - a[2])
            count = max(int(math.ceil(level / EVERY)), 1)
            found += [(part, level / count, tuple(between((a[n], b[n]), (k + 0.5) / count) for n in range(3))) for k in range(count)]
    return found


def sweep(course, legs, height_at=None):
    """For each part of the walk: how far of it the body is in rock ("body"), its middle line is ("middle"), and rock no higher than the hip stands
    before it ("low"); the most that low rock stands over the feet ("top"), and the most the land does ("land")."""
    rock, walked = Rock(course, legs), route(course, legs)
    feet = np.array([rock.plane(p) for _part, _level, p in walked])
    across, out = ((feet[:, n, None] + BODY[None, :, n]).ravel() for n in (0, 1))
    hit = rock.holds(across, out, np.repeat(feet[:, 2], len(BODY))[:, None] + HEIGHTS[None]).reshape(len(walked), len(BODY), len(HEIGHTS))
    low = np.cumprod(hit, axis=2).sum(2).max(1)
    level, part = np.array([row[1] for row in walked]), np.array([row[0] for row in walked])
    land = np.array([height_at(p[0], p[2]) - p[1] for _part, _level, p in walked]) if height_at else np.zeros(len(walked))
    found = {}
    for name in PARTS:
        its = part == name
        found[name] = {"body": float(level[its & hit.any((1, 2))].sum()), "middle": float(level[its & hit[:, 0].any(1)].sum()),
                       "low": float(level[its & (low > 0)].sum()), "top": float((STEP + 0.06 * (low[its].max() - 1)) if its.any() and low[its].max() else 0.0),
                       "land": float(land[its].max()) if its.any() else 0.0}
    return found


def ledges_of(folder):
    from bake.ways import way_records
    found = {}
    for _room, _direction, end in way_records.ends(way_records.read(way_records.path_in(folder))):
        way = way_records.ground_way(end)
        if way and way.get("piece") == "ledge" and way.get("legs"):
            found["%s|%s" % (way["lo"], way["hi"])] = ([tuple(p) for p in way["course"]], [[tuple(p) for p in leg] for leg in way["legs"]])
    return found


def main(folder):
    from bake.shared import land_samples
    from bake.shared.grid import CELL_UNITS
    fine, held = land_samples.load_fine(folder), land_samples.load_cuts(folder)
    with open(os.path.join(folder, "world.json"), encoding="utf-8") as handle:
        box = json.load(handle)["box"]
    ledges = ledges_of(folder)
    got = {key: sweep(course, legs, lambda x, z: float(land_samples.sample_drawn(fine, held, box, x / CELL_UNITS, -z / CELL_UNITS)))
           for key, (course, legs) in ledges.items()}
    print("%d ledges; in rock from %.2f over the feet to %.2f, %.2f to each side" % (len(got), STEP, TALL, BESIDE))
    for part in PARTS:
        for word in ("body", "middle", "low", "top", "land"):
            rows = sorted(((round(parts[part][word], 2), key) for key, parts in got.items()), reverse=True)
            least = 0.05 if word in ("body", "middle", "low") else STEP
            print("%-9s %-7s %3d ledges, %6.1f in all, most %s" % (part, word, sum(n > least for n, _key in rows), sum(max(n, 0.0) for n, _key in rows), rows[:6]))
    steps = [(math.hypot(b[0] - a[0], b[2] - a[2]), abs(b[1] - a[1]), key) for key, (course, legs) in ledges.items()
             for a, b in itertools.pairwise(list(legs[0]) + course[1:-1] + list(reversed(legs[1])))]
    print("steps: farthest %s, highest %s" % (max(steps), max((high, level, key) for level, high, key in steps)))


if __name__ == "__main__":
    main(sys.argv[1])
