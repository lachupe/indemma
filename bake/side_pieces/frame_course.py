from __future__ import annotations

import collections
import math
import re

import numpy as np

from bake.land.water_course import WAYS, water_course, words
from bake.land.water_rules import LAKE_NAMES
from bake.shared import crossing_words, grid, surface_rank
from bake.shared import words as word_lists
from bake.shared.common import WATER_TERRAINS
from bake.shared.noise import value_noise
from bake.side_pieces import frame_hill
from bake.water import water_bake

WATER_AND_UNDER = (*WATER_TERRAINS, "UNDERWATER")
PER, UNIT = grid.FINE, grid.UNIT
CELL = float(PER * UNIT)
STREAM, BASIN = "stream", "basin"
RIVER, LAKE = "river", "lake"
SHAPED_KINDS = (RIVER, LAKE)
BELOW = 0.5
FALL_STEP, FALL_MOST = 0.15, 0.6
NARROW = 0.8
BASIN_HALF, BASIN_NECK, BASIN_WANDER, BASIN_SCALE = 6.2, 5.0, 1.1, 4.7
BANK_RUN, SLOPE_RUN = 3.0, 16.0
DEPTH = {STREAM: water_bake.BED_MOST["course"], BASIN: water_bake.BED_MOST["river"]}
DEPTH_RUN = {STREAM: 1.6, BASIN: 3.5}
DEPTH_LEAST = 0.2
SAMPLE = 0.5
SWAY_IN, SWAY_OUT = 0.6, 1.0
BEND = 0.55
DECK_OVER_LEAST = 0.3
FLUSH = 1e-3
LEVEL_SLACK = 0.2
STAND = 1.5
BODIES_MOST = 255
TIP = water_bake.STREAM_HALF * NARROW * 1.2 + 0.4
FALL_REACH = 4.0
FALL_LEAST = 1.0
ROOM_AHEAD, LAND_FALLS, OPEN_END = "room", "falls", ""
SPRING = re.compile(r"\b(?:source|springs?|waterfall)\b", re.I)
RUNS = re.compile(r"\b(?:falls?|waterfalls?|cascades?|infusion|rapids)\b", re.I)
TRIBUTARY = re.compile(r"\btributar(?:y|ies)\b", re.I)
HIGH_BANKS = re.compile(r"\b(?:canyon|gorge|ravine|steep|sheer\w*|cliffs?|tall (?:\w+ )?banks?)\b", re.I)
ORIGIN = re.compile(r"\bfrom (?:the )?(?:\w+ ){0,3}(?:to|in) the (%s)\b" % WAYS, re.I)
NO_FLOW = re.compile(r"\bno (?:water )?(?:flow|current)\b|\bstagnant\b", re.I)
BUILT_NAME = re.compile(r"\b(?:catacombs?|crypts?|cellars?|cisterns?|vaults?|dungeons?|chambers?|halls?)\b", re.I)
BUILT_ROOM = re.compile(r"\bthis (?:\w+ )?(?:catacomb|crypt|cellar|cistern|vault|dungeon|chamber|hall)\b", re.I)
SIDES = {"north": (0.0, 1.0), "east": (1.0, 0.0), "south": (0.0, -1.0), "west": (-1.0, 0.0)}
HEADINGS = {**SIDES, "northeast": (1.0, 1.0), "northwest": (-1.0, 1.0), "southeast": (1.0, -1.0), "southwest": (-1.0, -1.0)}
BACK = {"north": "south", "south": "north", "east": "west", "west": "east"}


def side_of(a, b):
    along_x = min(a[2], b[2]) - max(a[0], b[0])
    along_y = min(a[3], b[3]) - max(a[1], b[1])
    if along_y > 0.1 and abs(b[0] - a[2]) < FLUSH:
        return "east"
    if along_y > 0.1 and abs(b[2] - a[0]) < FLUSH:
        return "west"
    if along_x > 0.1 and abs(b[1] - a[3]) < FLUSH:
        return "north"
    if along_x > 0.1 and abs(b[3] - a[1]) < FLUSH:
        return "south"
    return ""


class Group:
    def __init__(self, water, decks=()):
        self.water, self.decks = list(water), list(decks)


class Plan:
    def __init__(self, groups, shaded, lowered, over, still=()):
        self.still = set(still)
        self.groups, self.shaded, self.lowered, self.over = groups, shaded, lowered, over
        self.rooms = {rid for group in groups for rid in group.water}


def said(facts, rid, field):
    return " ".join(str((facts.get(rid) or {}).get(field) or "").split())


def kind_of(rid, rows, facts):
    name, text = said(facts, rid, "name"), said(facts, rid, "text")
    if TRIBUTARY.search(name) or TRIBUTARY.search(text):
        return STREAM
    if (word_lists.MARSH_ROOM.search(name) and not water_bake.STREAM_WORDS.search(name)) or LAKE_NAMES.search(name):
        return BASIN
    if water_bake.STREAM_WORDS.search(name) or water_bake.RIVER_WORDS.search(name) or RUNS.search(name) or rows[rid][9] == "RAPIDS":
        return STREAM
    return STREAM if water_bake.STREAM_WORDS.search(text) and not LAKE_NAMES.search(text) else BASIN


def flooded_hall(rid, facts):
    return bool(BUILT_NAME.search(said(facts, rid, "name")) or BUILT_ROOM.search(said(facts, rid, "text")))


def decks_beside(rects, water, deck_rooms):
    found = {}
    for rid in deck_rooms:
        beside = {}
        for other in water:
            side = side_of(rects[rid], rects[other])
            if side:
                beside.setdefault(side, []).append(other)
        if beside:
            found[rid] = beside
    return found


def across_its_line(side, dry_sides):
    return side not in dry_sides or BACK[side] not in dry_sides


def select(rows, rects, tops, facts, bodies, kinds, footing, ways, spanned, hill=None):
    in_body = {rid: n for n, (members, _, _) in enumerate(bodies) for rid in members}
    shaped = [n for n in range(len(bodies)) if kinds[n][0] in SHAPED_KINDS and not kinds[n][2]
              and not (kinds[n][0] == LAKE and any(flooded_hall(rid, facts) for rid in bodies[n][0]))]
    ways_of = collections.defaultdict(set)
    for rid, side in ways:
        ways_of[rid].add(side)
    decks = [rid for rid in footing if rid not in in_body and rid not in spanned and crossing_words.on_a_bridge(said(facts, rid, "name"))]
    dry_sides = {}
    for rid in decks:
        dry_sides[rid] = {side for other in footing if other != rid and other not in in_body and abs(tops[other] - tops[rid]) < 1.0
                          and (side := side_of(rects[rid], rects[other]))} | (ways_of[rid] & set(SIDES))
    parent = {n: n for n in shaped}

    def find(n):
        while parent[n] != n:
            n = parent[n]
        return n

    lowered, joined, taken, over = {}, collections.defaultdict(list), set(), set()
    for rid, beside in decks_beside(rects, in_body, decks).items():
        level, sloped = {}, set()
        for other in (other for side, others in beside.items() if across_its_line(side, dry_sides[rid]) for other in others):
            n = in_body[other]
            here, deck = bodies[n][1], tops[rid]
            if hill is not None and other in hill.rooms:
                edge = frame_hill.shared(rects[rid], rects[other])
                here, deck = frame_hill.floor_of(hill, other, tops[other], *edge), max(deck, frame_hill.floor_of(hill, rid, deck, *edge))
                sloped.add(n)
            if here <= deck + FLUSH and kinds[n][0] != "sea":
                level[n] = min(level.get(n, math.inf), here)
        near = sorted(level)
        if not near:
            continue
        taken.add(rid)
        own = [n for n in near if n in parent]
        for n in own[1:]:
            if abs(level[n] - level[own[0]]) < FLUSH or {n, own[0]} <= sloped:
                parent[find(n)] = find(own[0])
        if own:
            joined[own[0]].append(rid)
        for n in near:
            if n not in parent and kinds[n][0] == "river":
                over.add(rid)
            if n not in parent and kinds[n][0] == "river" and tops[rid] - level[n] < DECK_OVER_LEAST:
                lowered[n] = min(lowered.get(n, math.inf), tops[rid] - BELOW)
    groups = collections.defaultdict(lambda: Group([]))
    for n in shaped:
        groups[find(n)].water += bodies[n][0]
        groups[find(n)].decks += joined[n]
    shaded = in_a_shadow(groups, rects, tops, facts)
    made = [group for _, group in sorted(groups.items()) if group.water]
    for rid in decks:
        if rid not in taken and crossing_words.crosses_water(said(facts, rid, "text")):
            made.append(Group([], [rid]))
    still = {rid for n in shaped if kinds[n][0] == LAKE for rid in bodies[n][0]}
    return Plan(made, shaded, lowered, over, still), dry_sides


def in_a_shadow(groups, rects, tops, facts):
    shaded = {}
    for n, group in sorted(groups.items()):
        names = [said(facts, rid, "name") for rid in group.water]
        if not names or not all(crossing_words.under_a_bridge(name) for name in names):
            continue
        for m, other in groups.items():
            if m == n or not other.water:
                continue
            over = {own: rid for rid in [*other.water, *other.decks] for own in group.water
                    if grid.rects_overlap(grid.sized(rects[rid]), grid.sized(rects[own])) and 0.0 < tops[rid] - tops[own] <= grid.LEVEL_HEIGHT + FLUSH}
            if len(over) == len(group.water) and other.decks:
                shaded.update(over)
                group.water = []
                break
    return shaded


class Line:
    def __init__(self):
        self.x, self.y, self.half, self.node, self.paths = [], [], [], [], []

    def add(self, points, halves, nodes, runs=0):
        self.paths.append((len(self.x), len(self.x) + len(points), runs))
        self.x += [float(p[0]) for p in points]
        self.y += [float(p[1]) for p in points]
        self.half += [float(h) for h in halves]
        self.node += list(nodes)

    def signed(self, gx, gy):
        best, near = np.full(gx.shape, np.inf), np.zeros(gx.shape, np.int32)
        for x, y, half, node in zip(self.x, self.y, self.half, self.node, strict=True):
            far = np.hypot(gx - x, gy - y) * CELL - half
            closer = far < best
            best = np.where(closer, far, best)
            near = np.where(closer, node, near)
        return best, near


def middle(rect):
    return np.array([(rect[0] + rect[2]) / 2.0, (rect[1] + rect[3]) / 2.0])


def swell(points):
    p = np.asarray(points) * PER
    return value_noise(p[:, 0] / 5.3 + 7.7, p[:, 1] / 5.3 + 1.3)


def sway(points):
    p = np.asarray(points) * PER
    slow = value_noise(p[:, 0] / water_bake.SWAY_SCALE + 31.7, p[:, 1] / water_bake.SWAY_SCALE + 8.3) - 0.5
    quick = value_noise(p[:, 0] / (water_bake.SWAY_SCALE * 0.4) + 3.1, p[:, 1] / (water_bake.SWAY_SCALE * 0.4) + 17.9) - 0.5
    return slow * 2.0 * water_bake.SWAY + quick * water_bake.SWAY * 0.6


def curve(a, b, ta, tb, ease_ends=True):
    count = max(int(math.ceil(math.dist(a, b) * PER * 1.3 / SAMPLE)), 4)
    t = np.linspace(0.0, 1.0, count + 1)
    points = water_bake.hermite(np.asarray(a), np.asarray(b), np.asarray(ta), np.asarray(tb), t)
    way = np.gradient(points, axis=0)
    normal = np.stack([-way[:, 1], way[:, 0]], 1) / np.maximum(np.hypot(way[:, 0], way[:, 1]), 1e-9)[:, None]
    share = np.sin(np.pi * t) ** 0.5 if ease_ends else np.minimum(1.0, t * 3.0)
    return points + normal * (sway(points) * share * (SWAY_IN if ease_ends else SWAY_OUT) / CELL)[:, None], t


def halves_at(points, half):
    return half * NARROW * (0.8 + 0.4 * swell(points))


class Bodies:

    def __init__(self, group, rows, rects, tops, facts, dry_sides, parted, sloping=False):
        self.group, self.rows, self.rects, self.tops, self.facts = group, rows, rects, tops, facts
        self.nodes = [*group.water, *group.decks]
        self.kinds = {rid: kind_of(rid, rows, facts) for rid in group.water}
        self.kinds.update(dict.fromkeys(group.decks, STREAM))
        self.near = {rid: {} for rid in self.nodes}
        decks = set(group.decks)
        for a in self.nodes:
            for b in self.nodes:
                side = side_of(rects[a], rects[b]) if a != b else ""
                if not side or (a in decks and b in decks) or (tuple(sorted((a, b))) in parted and STREAM in (self.kinds[a], self.kinds[b])):
                    continue
                deck = a if a in decks else b if b in decks else None
                if deck is None or across_its_line(side if deck == a else BACK[side], dry_sides[deck]):
                    self.near[a][b] = side
        self.down = self.downhill(self.flow()) if sloping else self.flow()
        lands = [tops[rid] for rid in self.nodes]
        self.top = min(lands)
        self.level = self.levels(self.top - BELOW)

    def flow(self):
        if self.stands():
            return set()
        index = {rid: str(n + 1) for n, rid in enumerate(self.nodes)}
        rooms = {index[rid]: {"exits": [(side, [index[other]], ()) for other, side in sorted(self.near[rid].items())],
                              "desc": said(self.facts, rid, "text"), "terrain": self.rows[rid][9] if rid in self.group.water else "WATER"} for rid in self.nodes}
        pairs = water_course(list(rooms), rooms)[0]
        down = {(self.nodes[int(a) - 1], self.nodes[int(b) - 1]) for a, b in pairs}
        heads = [rid for rid in self.nodes if any(a == rid for a, _ in down) and not any(b == rid for _, b in down)]
        springs = [rid for rid in self.nodes if SPRING.search(said(self.facts, rid, "name"))]
        start = [*springs, *heads] or [rid for rid in self.nodes if self.kinds[rid] == STREAM and len(self.near[rid]) <= 1][:1]
        reached, todo = set(start), collections.deque(start)
        while todo:
            a = todo.popleft()
            for b in sorted(self.near[a]):
                if (b, a) not in down and b not in reached and STREAM in (self.kinds[a], self.kinds[b]):
                    down.add((a, b))
                if (a, b) in down and b not in reached:
                    reached.add(b)
                    todo.append(b)
        return down

    def downhill(self, told):
        ground = {rid: self.tops[rid] for rid in self.group.water}
        ground.update({rid: float(np.mean([self.tops[other] for other in self.near[rid]] or [self.tops[rid]])) for rid in self.group.decks})
        falls = {(a, b) for a in self.nodes for b in self.near[a] if ground[a] - ground[b] > FLUSH}
        return falls | {(a, b) for a, b in told if (b, a) not in falls}

    def runs(self, a, b):
        if self.kinds[a] == BASIN and self.kinds[b] == BASIN:
            return 0
        return ((a, b) in self.down) - ((b, a) in self.down)

    def stands(self):
        return all(self.kinds[rid] == BASIN for rid in self.nodes)

    def levels(self, top):
        depth = dict.fromkeys(self.nodes, 0)
        for _ in self.nodes:
            for a, b in self.down:
                falls = self.kinds[a] == STREAM and self.kinds[b] == STREAM
                depth[b] = max(depth[b], depth[a] + falls)
        for _ in self.nodes:
            for a in self.nodes:
                for b in self.near[a]:
                    if BASIN in (self.kinds[a], self.kinds[b]):
                        depth[a] = depth[b] = max(depth[a], depth[b])
        most = max(depth.values(), default=0)
        step = min(FALL_STEP, FALL_MOST / most) if most else 0.0
        return {rid: round(top - step * depth[rid], 3) for rid in self.nodes}

    def ends(self):
        out = []
        for rid in self.nodes:
            if self.kinds[rid] != STREAM or NO_FLOW.search(said(self.facts, rid, "text")):
                continue
            ups, downs = [a for a, b in self.down if b == rid], [b for a, b in self.down if a == rid]
            for role, own, other in (("into", ups, downs), ("out", downs, ups)):
                if own or (role == "into" and SPRING.search(said(self.facts, rid, "name"))):
                    continue
                ways = self.said_ways(rid, role)
                if not ways and other:
                    straight = middle(self.rects[rid]) - middle(self.rects[other[0]])
                    ways = [tuple(straight / np.hypot(*straight))]
                out.append((rid, role, ways))
        return out

    def said_ways(self, rid, role):
        into, out = words(said(self.facts, rid, "text"))
        into = into or set(ORIGIN.findall(said(self.facts, rid, "text").lower()))
        taken = set(self.near[rid].values())
        return [tuple(np.array(HEADINGS[way]) / np.hypot(*HEADINGS[way])) for way in sorted(into if role == "into" else out) if way not in taken]

    def tangent(self, a, b):
        others = [c for c in self.near[a] if c != b and self.kinds[c] == STREAM]
        here, there = middle(self.rects[a]), middle(self.rects[b])
        way = (there - middle(self.rects[others[0]])) * 0.5 if len(others) == 1 and self.kinds[a] == STREAM else there - here
        turn = BEND * (1.0 if self.nodes_along(a) % 2 else -1.0)
        return np.array([way[0] * math.cos(turn) - way[1] * math.sin(turn), way[0] * math.sin(turn) + way[1] * math.cos(turn)])

    def nodes_along(self, rid):
        x, y = middle(self.rects[rid])
        return int(math.floor(x)) + int(math.floor(y))

    def current(self, rid):
        ways = [middle(self.rects[b]) - middle(self.rects[a]) for a, b in self.down if rid in (a, b)]
        if not ways or self.kinds[rid] != STREAM or NO_FLOW.search(said(self.facts, rid, "text")):
            return None
        way = np.sum(ways, axis=0)
        size = float(np.hypot(*way))
        return [round(float(way[0]) / size, 2), round(-float(way[1]) / size, 2)] if size > 1e-6 else None


def drawn(bodies, index):
    line = Line()
    for rid in bodies.nodes:
        at = middle(bodies.rects[rid])[None]
        if bodies.kinds[rid] == BASIN:
            line.add(at, [BASIN_HALF * min(1.0, min(np.subtract(bodies.rects[rid][2:], bodies.rects[rid][:2])))], [index[rid]])
        else:
            line.add(at, halves_at(at, water_bake.STREAM_HALF), [index[rid]])
    for a in bodies.nodes:
        for b in sorted(bodies.near[a]):
            if bodies.nodes.index(b) < bodies.nodes.index(a):
                continue
            here, there = middle(bodies.rects[a]), middle(bodies.rects[b])
            if bodies.kinds[a] == BASIN and bodies.kinds[b] == BASIN:
                t = np.linspace(0.0, 1.0, 2 * PER + 1)
                points, half = here + (there - here) * t[:, None], np.full(len(t), BASIN_NECK * min(1.0, *np.subtract(bodies.rects[a][2:], bodies.rects[a][:2])))
            else:
                points, t = curve(here, there, bodies.tangent(a, b), -bodies.tangent(b, a))
                half = halves_at(points, water_bake.STREAM_HALF)
            side = bodies.near[a][b]
            axis = 0 if side in ("east", "west") else 1
            edge = bodies.rects[a][{"east": 2, "west": 0, "north": 3, "south": 1}[side]]
            past = (points[:, axis] - edge) * (1.0 if side in ("east", "north") else -1.0) > 0.0
            line.add(points, half, np.where(past, index[b], index[a]).tolist(), bodies.runs(a, b))
    corners = collections.defaultdict(list)
    for rid in bodies.nodes:
        if bodies.kinds[rid] == BASIN:
            x0, y0, x1, y1 = bodies.rects[rid]
            for corner in ((x0, y0), (x0, y1), (x1, y0), (x1, y1)):
                corners[corner].append(index[rid])
    for corner, rooms in sorted(corners.items()):
        if len(rooms) == 4:
            line.add(np.array([corner]), [BASIN_HALF], rooms[:1])
    return line


class Field:

    def __init__(self, order, owner, px, py, kind, water, height, open_kind, water_kind, hill=None, slope=None):
        self.order, self.owner, self.px, self.py = order, owner, px, py
        self.kind, self.water, self.height = kind, water, height
        self.open_kind, self.water_kind = open_kind, water_kind
        self.gx, self.gy = np.meshgrid(px, py)
        self.hill, self.slope = hill, slope

    def sloping(self, group):
        return self.hill is not None and not self.hill.rooms.isdisjoint(group.water)

    def at(self, x, y):
        i, j = int(math.floor((x - self.px[0]) * PER + 0.5)), int(math.floor((self.py[0] - y) * PER + 0.5))
        return (j, i) if 0 <= i < len(self.px) and 0 <= j < len(self.py) else None


def run_out(field, bodies, rid, way, level, closed, passed=(), slope=None):
    rect = bodies.rects[rid]
    start = middle(rect)
    way = np.asarray(way)
    reach = min((rect[2] - rect[0]) / 2.0 / abs(way[0]) if abs(way[0]) > 1e-9 else math.inf, (rect[3] - rect[1]) / 2.0 / abs(way[1]) if abs(way[1]) > 1e-9 else math.inf)
    far, met, ended = reach, 0, OPEN_END
    clear = water_bake.STREAM_HALF * NARROW / CELL
    aside = np.array([-way[1], way[0]]) * clear
    while True:
        at = [start + way * (far + 0.5 / PER) + aside * k for k in (-1.0, 0.0, 1.0)]
        spots = [field.at(*p) for p in at]
        if spots[1] is None:
            far += 2.0
            break
        inside = [s for s in spots if s is not None]
        wet = [int(field.water[s]) for s in inside if field.water[s]]
        if wet:
            met = wet[0]
            far += 0.5
            break
        if any(field.owner[s] >= 0 and field.owner[s] not in passed for s in inside) or any(holds(rects, p) for rects in closed for p in at):
            ended = ROOM_AHEAD
            break
        if any(field.kind[s] != field.open_kind and field.owner[s] not in passed for s in inside):
            break
        if any(field.height[s] < level - FALL_LEAST * (field.owner[s] in passed) and (slope is None or not slope[s]) for s in inside):
            ended = LAND_FALLS
            break
        far += 1.0 / PER
    if ended == ROOM_AHEAD:
        far -= TIP / CELL / np.abs(way).max()
    if far <= 0.0:
        return None
    end = start + way * far
    points, _ = curve(start, end, (end - start) * 0.9, (end - start) * 0.9, ease_ends=ended == ROOM_AHEAD)
    return Run(points, met, ended)


class Run:
    def __init__(self, points, met, ended):
        self.points, self.met, self.ended = points, met, ended


def holds(rect, point):
    return rect[0] < point[0] < rect[2] and rect[1] < point[1] < rect[3]


def closed_rooms(bodies, rid, parted):
    here = bodies.rects[rid]
    return [rect for other, rect in bodies.rects.items() if other not in bodies.nodes and grid.rects_meet(grid.sized(grow(here)), grid.sized(rect))
            and abs(bodies.tops[other] - bodies.tops[rid]) < grid.LEVEL_HEIGHT / 2.0
            and (bodies.rows[other][9] not in WATER_AND_UNDER or tuple(sorted((rid, other))) in parted)]


def grow(rect):
    return rect[0] - 1.0, rect[1] - 1.0, rect[2] + 1.0, rect[3] + 1.0


def plunge(field, described, lip, level):
    lower = {body["id"]: body["level"] for body in described if body["level"] <= level - FALL_LEAST}
    if not lower:
        return None
    wet = np.isin(field.water, list(lower)) & (np.hypot(field.gx - lip[0], field.gy - lip[1]) <= FALL_REACH)
    rows, columns = np.nonzero(wet)
    far = np.hypot(field.gx[rows, columns] - lip[0], field.gy[rows, columns] - lip[1])
    for n in np.argsort(far, kind="stable"):
        end = np.array([field.gx[rows[n], columns[n]], field.gy[rows[n], columns[n]]])
        body = int(field.water[rows[n], columns[n]])
        steps = lip + (end - lip) * np.linspace(0.0, 1.0, max(int(far[n] * PER * 2), 2))[:, None]
        spots = [field.at(*p) for p in steps]
        if all(field.owner[s] < 0 and field.kind[s] in (field.open_kind, field.water_kind) for s in spots):
            points, _ = curve(lip, end + (end - lip) / max(far[n], 1e-9) * 0.5, end - lip, end - lip)
            return points, body
    return None


def bed_ground(rows, rects, group, footing):
    votes = collections.Counter(rows[other][9] for rid in [*group.water, *group.decks] for other in footing
                                if rows[other][9] not in WATER_TERRAINS and side_of(rects[rid], rects[other]))
    return min(votes, key=lambda name: (-votes[name], name)) if votes else ""


def lay(plan, dry_sides, described, rows, rects, tops, facts, parted, field):
    for group in plan.groups:
        if not group.water and any((field.water[field.owner == field.order.index(rid)] > 0).any() for rid in group.decks):
            continue
        sloping = field.sloping(group)
        bodies = Bodies(group, rows, rects, tops, facts, dry_sides, parted, sloping)
        course = len(described) + 1
        index = {rid: course + n for n, rid in enumerate(bodies.nodes)}
        line = drawn(bodies, index)
        if sloping:
            bodies.level = {rid: round(level + tops[rid] - bodies.top, 3) for rid, level in bodies.level.items()}
        passed = () if group.water else set(np.unique(field.owner[(field.water > 0) & (field.owner >= 0)]).tolist())
        met, longest, joining, falls = 0, [], [], []
        for rid, role, ways in bodies.ends() if group.water else deck_ends(bodies, dry_sides):
            runs = [run for way in ways if (run := run_out(field, bodies, rid, way, bodies.level[rid], closed_rooms(bodies, rid, parted), passed, field.slope if sloping and role == "out" else None))
                    and (group.water or run.ended != ROOM_AHEAD)]
            if not runs:
                continue
            run = max(runs, key=lambda run: (bool(run.met), len(run.points)))
            down = plunge(field, described, run.points[-1], bodies.level[rid]) if run.ended == LAND_FALLS else None
            points = run.points if down or run.ended != LAND_FALLS else short_of(run.points)
            if len(points) > len(longest):
                longest = points
            if run.met and not met:
                met, joining = run.met, points
            line.add(points, halves_at(points, water_bake.STREAM_HALF), [index[rid]] * len(points), -1 if role == "into" else 1)
            if down:
                falls.append((rid, *down))
        if met and not group.water:
            level = next(b["level"] for b in described if b["id"] == met)
            if all(tops[rid] - level >= DECK_OVER_LEAST for rid in group.decks):
                bodies.level = dict.fromkeys(bodies.nodes, level)
        surface = follow(field, bodies, line, index) if sloping else None
        for rid in bodies.nodes:
            level = bodies.level[rid]
            kind = LAKE if rid in plan.still and bodies.kinds[rid] == BASIN else RIVER
            body = {"id": index[rid], "level": level, "storey": int(rows[rid][4]), "kind": kind, "kind_by": "words",
                    "rooms": [rid] if rid in group.water else [], "opens": "", "course": course}
            current = bodies.current(rid) if group.water else heading(joining if met else longest)
            if current:
                body["current"] = current
            described.append(body)
        if sloping:
            part_reaches(described, bodies, line, index, surface, course)
        for _, points, foot in falls:
            below = next(b for b in described if b["id"] == foot)
            described.append({"id": len(described) + 1, "level": below["level"], "storey": below["storey"], "kind": "river", "kind_by": "words",
                              "rooms": [], "opens": "", "course": course})
            current = heading(points)
            if current:
                described[-1]["current"] = current
            line.add(points, halves_at(points, water_bake.STREAM_HALF), [len(described)] * len(points))
        carve(field, bodies, line, index, {body["id"]: body["level"] for body in described[course - 1:]})
    shade(plan, described, rects, field)


def follow(field, bodies, line, index):
    points = np.stack([line.x, line.y], 1)
    room_of = {number: rid for rid, number in index.items()}
    flat = {rid: level + bodies.top - bodies.tops[rid] for rid, level in bodies.level.items()}
    ground = (field.water == 0) & ~np.isin(field.owner, [field.order.index(rid) for rid in bodies.group.decks])
    lowest = lowest_beside(field, line, ground)
    wanted = np.full(len(points), np.inf)
    for first, last, _ in line.paths:
        ways = np.gradient(points[first:last], axis=0) if last - first > 1 else np.zeros((last - first, 2))
        for n, way in zip(range(first, last), ways, strict=True):
            if line.node[n] not in room_of:
                continue
            dx, dy = (field.gx - points[n][0]) * CELL, (field.gy - points[n][1]) * CELL
            size = float(np.hypot(*way))
            across = np.hypot(dx, dy) <= line.half[n] + BANK_RUN
            across &= np.abs(dx * way[0] + dy * way[1]) <= UNIT * size if size > 1e-9 else np.hypot(dx, dy) <= line.half[n] + UNIT
            across &= ground
            rid = room_of[line.node[n]]
            low = min(lowest[n], float(field.height[across].min()) if across.any() else math.inf)
            if math.isinf(low) and rid in bodies.group.water:
                low = bodies.tops[rid]
            if math.isfinite(low):
                wanted[n] = flat[rid] + FALL_STEP * math.floor((low - bodies.top) / FALL_STEP + LEVEL_SLACK)
    places = np.full(len(points), -1)
    for rid, number in index.items():
        places[np.hypot(*((points - middle(bodies.rects[rid])) * PER).T) <= STAND] = number
    surface = settled(points, line, {index[rid] for rid in bodies.nodes if bodies.kinds[rid] == BASIN}, places, wanted)
    for rid in bodies.nodes:
        own = [n for n in range(len(points)) if line.node[n] == index[rid]]
        at = min(own, key=lambda n: math.dist(points[n], middle(bodies.rects[rid])))
        bodies.level[rid] = round(float(surface[at]), 3)
    return surface


def lowest_beside(field, line, ground):
    best, near = np.full(field.gx.shape, np.inf), np.zeros(field.gx.shape, np.int32)
    for n, (x, y, half) in enumerate(zip(line.x, line.y, line.half, strict=True)):
        far = np.hypot(field.gx - x, field.gy - y) * CELL - half
        near = np.where(far < best, n, near)
        best = np.minimum(best, far)
    height = around(np.where(ground, field.height, np.inf), np.inf).min(axis=(-2, -1))
    lowest = np.full(len(line.x), np.inf)
    wet = best < BASIN_WANDER
    np.minimum.at(lowest, near[wet], height[wet])
    return lowest


def around(values, outside):
    return np.lib.stride_tricks.sliding_window_view(np.pad(values, 1, constant_values=outside), (3, 3))


def settled(points, line, basins, places, wanted):
    same = list(range(len(points)))

    def find(n):
        while same[n] != n:
            same[n] = same[same[n]]
            n = same[n]
        return n

    held = {}
    for n, point in enumerate(points):
        for key in [(round(float(point[0]), 6), round(float(point[1]), 6)), *([line.node[n]] if line.node[n] in basins else []), *([-int(places[n])] if places[n] >= 0 else [])]:
            same[find(n)] = find(held.setdefault(key, n))
    steps = []
    for first, last, runs in line.paths:
        for n in range(first + 1, last):
            if runs:
                steps.append((n - 1, n) if runs > 0 else (n, n - 1))
            else:
                same[find(n)] = find(n - 1)
    heights = {}
    for n in range(len(points)):
        heights[find(n)] = min(heights.get(find(n), math.inf), float(wanted[n]))
    steps = sorted({(find(a), find(b)) for a, b in steps if find(a) != find(b)})
    backs = True
    while backs:
        backs = False
        for a, b in steps:
            if math.isinf(heights[a]) and math.isfinite(heights[b]):
                heights[a], backs = heights[b], True
    sinks = True
    while sinks:
        sinks = False
        for a, b in steps:
            if heights[b] > heights[a]:
                heights[b], sinks = heights[a], True
    return np.array([heights[find(n)] for n in range(len(points))])


def part_reaches(described, bodies, line, index, surface, course):
    room_of, made = {number: rid for rid, number in index.items()}, {}
    for first, last, runs in line.paths:
        for n in range(first, last):
            rid = room_of.get(line.node[n])
            level = round(float(surface[n]), 3)
            if rid is None or level == bodies.level[rid]:
                continue
            if (rid, level) not in made:
                if len(described) >= BODIES_MOST:
                    raise ValueError("a town's water has more than %d reaches" % BODIES_MOST)
                body = {**next(b for b in described if b["id"] == index[rid]), "id": len(described) + 1, "level": level, "rooms": []}
                stretch = [k for k in range(first, last) if line.node[k] == index[rid] and round(float(surface[k]), 3) == level]
                current = heading([(line.x[k], line.y[k]) for k in (stretch if runs >= 0 else stretch[::-1])]) if runs else None
                if current:
                    body["current"] = current
                described.append(body)
                made[rid, level] = body["id"]
    nodes = {index[rid]: rid for rid in bodies.nodes}
    line.node = [made.get((nodes.get(node), round(float(level), 3)), node) for node, level in zip(line.node, surface, strict=True)]


def floors_away(fixed):
    away = np.full(fixed.shape, math.inf)
    reach = int(math.ceil(BANK_RUN / UNIT)) + 1
    for down in range(-reach, reach + 1):
        for right in range(-reach, reach + 1):
            far = (math.hypot(down, right) - 1.0) * UNIT
            if far >= 0.0:
                away = np.where(grid.shift(fixed, down, right), np.minimum(away, far), away)
    return away


def short_of(points):
    past = np.hypot(*(points - points[-1]).T) * CELL
    return points[past >= TIP] if (past >= TIP).any() else points[:1]


def shade(plan, described, rects, field):
    for own, over in sorted(plan.shaded.items()):
        here = field.at(*middle(rects[own]))
        body = int(field.water[here]) if here else 0
        body = next((b for b in described if b["id"] == body and "course" in b), None) or next((b for b in described if over in b["rooms"]), None)
        if body:
            body["rooms"] = [*body["rooms"], own]


def heading(points):
    if len(points) < 2:
        return None
    way = np.subtract(points[-1], points[0])
    size = float(np.hypot(*way))
    if size <= 1e-6:
        return None
    return [round(float(way[0]) / size, 2), round(-float(way[1]) / size, 2)]


def high_banks(group, facts):
    return any(HIGH_BANKS.search(said(facts, rid, "name") + ". " + said(facts, rid, "text")) for rid in group.water)


def deck_ends(bodies, dry_sides):
    out = []
    for rid in bodies.nodes:
        across = [side for side in SIDES if side not in dry_sides[rid]]
        lines = [pair for pair in (("north", "south"), ("east", "west")) if not set(pair) <= dry_sides[rid]]
        line = min(lines, key=lambda pair: len(dry_sides[rid] & set(pair)), default=()) if across else ()
        out += [(rid, "out", [SIDES[side]]) for side in line]
    return out


def carve(field, bodies, line, index, levels):
    signed, near = line.signed(field.gx, field.gy)
    level = np.zeros(signed.shape)
    basin = np.zeros(signed.shape, bool)
    for body, height in levels.items():
        level[near == body] = height
    for rid in bodies.nodes:
        basin |= (near == index[rid]) & (bodies.kinds[rid] == BASIN)
    ragged = value_noise(field.gx * PER / BASIN_SCALE + 11.3, field.gy * PER / BASIN_SCALE + 5.9) - 0.5
    signed = signed + np.where(basin, ragged * 2.0 * BASIN_WANDER, 0.0)
    on_slope = field.slope if field.sloping(bodies.group) else np.zeros(signed.shape, bool)
    own = np.isin(field.owner, [field.order.index(rid) for rid in bodies.group.water])
    deck = np.isin(field.owner, [field.order.index(rid) for rid in bodies.group.decks])
    for rid in bodies.group.water:
        held = (field.owner == field.order.index(rid)) & (field.water == 0) & ~on_slope
        field.height[held] = np.maximum(field.height[held], bodies.tops[rid])
    free = (field.owner < 0) & (field.kind == field.open_kind)
    beside = np.min([np.hypot(np.maximum(np.maximum(x0 - field.gx, field.gx - x1), 0.0), np.maximum(np.maximum(y0 - field.gy, field.gy - y1), 0.0))
                     for x0, y0, x1, y1 in (bodies.rects[rid] for rid in bodies.nodes)], axis=0) * CELL
    slope = free & (field.water == 0) & (field.height > bodies.top) & (beside < SLOPE_RUN) & ~on_slope
    field.height[slope] = (bodies.top + (field.height - bodies.top) * beside / SLOPE_RUN)[slope]
    wet = (signed < 0.0) & (own | deck | free) & (field.water == 0)
    for kind in (STREAM, BASIN):
        here = wet & (basin == (kind == BASIN))
        depth = np.maximum(DEPTH_LEAST, DEPTH[kind] * np.minimum(1.0, -signed / DEPTH_RUN[kind]))
        field.height[here] = (level - depth)[here]
    field.water[wet] = near[wet]
    field.height[deck & ~wet] += np.where(field.kind[deck & ~wet] == field.open_kind, 0.0, surface_rank.offset("frame_land"))
    field.kind[deck & (field.water == 0)] = field.open_kind
    field.kind[wet] = field.water_kind
    if field.sloping(bodies.group):
        level = np.maximum(level, around(np.where(wet, level, -np.inf), -np.inf).max(axis=(-2, -1)))
    bank = (own | deck | free) & ~wet & (field.water == 0) & (signed < BANK_RUN) & (field.height > level)
    run = np.minimum(BANK_RUN, signed + floors_away(~(own | deck | free) & (field.water == 0) & (field.height > level)))
    share = np.clip((signed + UNIT / 2.0) / (run + UNIT / 2.0), 0.0, 1.0)
    field.height[bank] = (level + (field.height - level) * share)[bank]
