import copy
import math
import re

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.inputs import side_words
from bake.room_rules.room_facts import words
from bake.shared import side_key, vocab
from bake.shared.grid import CELL_UNITS as CELL
from bake.side_pieces import gap_rule, piece_footing
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_rise as rise
from bake.side_pieces import side_small as small
from bake.side_plan import side_hand

RIM = 0.3
LOOK_OUT = 5.0
DEEPEST = 3.0
OUTMOST = 2.0
STEP = 0.25
BAND = 1.2
SWAY = 0.8
SPARE = 0.2
FOOT = 0.5
TALLEST = 1.4
STOUT = 0.6
SINK = 0.03
LIE = 0.3
AREA = 4.0
AREA_KEEP = 0.4
OPEN_BY = "drop"
WET = frozenset(vocab.table("terrain_kinds")["water_and_under"])
CLIFF_STANDS = {"up": "crag", "down": "boulder_field"}
MOVED = "a cliff's rim"
WALL = {"kind": "lip_crag", "top": 4.5, "sway": 1.0, "step": 1.5, "wide": (4.4, 3.0, 2.0, 1.4), "turn": 0.2}
WALL_OUT = tuple(0.3 * i for i in range(4, -11, -1))
WOOD = r"(?!\s+(?:woods?|woodlands?|trees?|forests?|oaks?|gorges?))"
STANDING = {
    "hedgerow": r"hedges?|hedgerows?",
    "bramble": r"(?:brambles?|thorns?|thorny|tangled?|tangles|thickets?|briars?)" + WOOD,
    "boulder_field": r"boulders?",
    "crag": r"crags?|tors?|outcrops?|pinnacles?",
    "rockfall": r"landslides?|rockfalls?|rock ?slides?|fallen rocks?",
    "deadfall": r"deadfall|fallen (?:trees?|trunks?|logs?)|windfall",
    "fence": r"fences?|palisades?|stockades?|railings?",
    "field_fence": r"fences?|palisades?|stockades?|railings?",
    "palisade": r"palisades?|stockades?",
    "drystone_wall": r"stone ?walls?|dry-?stone|low walls?",
    "ruined_wall": r"(?:ruined|crumbl\w+|tumbled|toppled) (?:\w+ )?walls?",
    "broken_wall": r"broken walls?",
    "forest_edge": r"undergrowth|underbrush|shrubs?",
}
SHUTS = re.compile(r"\b(?:block(?:s|ed|ing)?(?! out)|bar(?:s|red|ring)|prevent\w*|prohibit\w*|inhibit\w*|imped\w*|imp[ae]ss[ai]bl[ey]|impenetrable"
                   r"|impossible|not an option|restrict\w*|obstacle|obstruct\w*|barrier|dead end)\b")
GOES_ROUND = r"(?:surrounds?|encircles?|encloses?|borders?|separates?)"
IS_ROUND = r"(?:surrounded|encircled|enclosed|bordered|separated)"
AWAY = re.compile(r"\b(?:distance|tree-tops|horizon|far (?:north|south|east|west|to|into|below)|can see|can be seen|visible behind|no hedge|beyond)\b")
SINKS = re.compile(r"\b(?:drops?|descend\w*|falls?)\b[^.;]*\binto\b")
PALE = r"(?:white|whitish|pale|chalky|milky)"
STREAKS = re.compile(r"\b%s\s+(?:[a-z-]+\s+)?(?:streaks?|stains?)\b|\b(?:streaks?|stains?)\s+of\s+(?:[a-z-]+\s+)?%s\b|\bstreaked\s+(?:with|in)\s+%s\b" % (PALE, PALE, PALE))
OF_ROCK = re.compile(r"\b(?:rocks?|stones?|cliffs?|crags?|walls?|rock ?faces?)\b")
RISES = re.compile(r"\b(?:hillsides?|hills?|slopes?|ridges?|mountains?|mountainsides?)\b")
EACH = re.compile(r"\b(?:each|every)\b[^.;]*\b" + IS_ROUND)


def says(kind, text, side):
    thing = STANDING.get(kind)
    if thing is None:
        return False
    named = re.compile(r"\b(?:%s)\b" % thing)
    round_it = re.compile(r"\b(?:%s)\b[^.;]*\b%s\b|\b%s\b[^.;]*\b(?:by|with)\b[^.;]*\b(?:%s)\b|\b(?:encircling|surrounding|enclosing) (?:%s)\b"
                          % (thing, GOES_ROUND, IS_ROUND, thing, thing))
    for clause in re.split(r"(?<=[.!?;])\s+", " ".join(sc.sentences_for({"text": text}, side).split())):
        if not named.search(clause) or AWAY.search(clause) or SINKS.search(clause) or EACH.search(clause):
            continue
        sides = [s for s in pw.SIDES if any(re.search(r"\b%s\b" % n, clause) for n in side_words.DIRECTION_WORDS[s])]
        if sides and side not in sides:
            continue
        if SHUTS.search(clause) or round_it.search(clause):
            return True
    return False


def streaked_sides(text):
    meant, found = tuple(pw.SIDES), set()
    for sentence in re.split(r"(?<=[.!?])\s+", " ".join((text or "").lower().split())):
        rock = OF_ROCK.search(sentence)
        if AWAY.search(sentence) or not (rock or RISES.search(sentence)):
            continue
        meant = tuple(s for s in pw.SIDES if any(re.search(r"\b%s\b" % n, sentence) for n in side_words.DIRECTION_WORDS[s])) or meant
        streak = STREAKS.search(sentence)
        if rock and streak and not words.denied(sentence, streak.start(), streak.end()):
            found.update(meant)
    return found


def kind_of(world, rec, room, side):
    if rec.get("rest"):
        return rec["blocker"]
    if rec.get("by") == sc.HAND_BY:
        line = (world.get("hand_sides") or {}).get((room, side))
        if line is None:
            return None
        if line[0] == "cliff_face":
            return CLIFF_STANDS.get((world.get("hand_faces") or {}).get((room, side)))
        return rec["blocker"] if rec.get("blocker") in STANDING else None
    if rec.get("by") != "words" or not says(rec.get("blocker"), world["rooms"][room].get("text"), side):
        return None
    return rec["blocker"]


def meant_to_rise(world, rec, room, side):
    return (rec.get("by") == sc.HAND_BY or bool(rec.get("rest"))) and (world.get("hand_faces") or {}).get((room, side)) == "up"


def climbs(world, edges):
    middle = {rid: _middle(r) for rid, r in world["rooms"].items()}
    return [middle[e["a"]] + middle[e["b"]] for e in edges if e.get("kind") == "vertical" and e.get("a") in middle and e.get("b") in middle]


def _middle(room):
    x0, y0, x1, y1 = pw.drawn_rect(room)
    return (x0 + x1 - 1.0) / 2.0 * CELL, (y0 + y1 - 1.0) / 2.0 * CELL


def crossed(g, lines):
    for x0, y0, x1, y1 in lines:
        (u0, v0), (u1, v1) = g.uv(x0, y0), g.uv(x1, y1)
        if (v0 < 0.0) != (v1 < 0.0) and 0.0 <= u0 + (u1 - u0) * v0 / (v0 - v1) <= g.L:
            return True
    return False


def profile(g, ground, sign, floor, vs):
    U, V = np.meshgrid(places(g), np.asarray(vs) * sign, indexing="ij")
    X, Y = g.xy(U, V)
    return np.asarray(ground.at(X, Y), float) - floor, ground.cut_at(X, Y) if hasattr(ground, "cut_at") else np.zeros(X.shape, bool)


def places(g):
    return np.arange(STEP, g.L, 2.0 * STEP)


def falls(g, ground, sign, floor):
    h, _ = profile(g, ground, sign, floor, np.arange(-1.0, LOOK_OUT + 0.01, 2.0 * STEP))
    return float(np.median(-h.min(axis=1))) >= side_hand.RIM_FALL and float((h.max(axis=1) >= gap_rule.CLOSE_H).mean()) < 0.5


def rims(P, world, edges, by_key, sides, geos, ground):
    if world.get("framed"):
        return {}
    lines = climbs(world, edges)
    found = {key: wanted(P, world, by_key.get(key) or {}, sides[key], g, ground, lines) for key, g in sorted(geos.items())}
    return {key: rim for key, rim in found.items() if rim}


def together(world, rims, drawn):
    def one_course(a, b):
        return not ((a["key"] in rims) != (b["key"] in rims) and small.storey_apart(world, a, b)) and drawn(a, b)
    return one_course


def upper(world, e):
    rooms = world["rooms"]
    faces = [(rid, side, sign) for rid, side, sign in ((e.get("a"), e.get("dir_a"), 1.0), (e.get("b"), e.get("dir_b") or pw.OPPOSITE.get(e.get("dir_a")), -1.0))
             if rid in rooms and side in pw.SIDES and rooms[rid].get("floor") is not None]
    return max(faces, key=lambda f: (rooms[f[0]]["floor"], f[2])) if faces else (None, "", 1.0)


def open_sides(P, world, edges, doc, ground):
    if world.get("framed"):
        return []
    from bake.side_pieces import side_frames
    rooms, off, lines = world["rooms"], world.get("off") or (), climbs(world, edges)
    own, along = {}, {}
    for e in edges:
        stretch = pw.stretch_of(rooms, e) if e.get("dir_a") in pw.SIDES else None
        if stretch is None:
            continue
        k = 1 if e["dir_a"] in ("north", "south") else 0
        span = (stretch[0][1 - k], stretch[1][1 - k])
        high = max((rooms[r]["floor"] for r, _ in side_frames.faces(e) if r in rooms and rooms[r].get("floor") is not None), default=None)
        along.setdefault((k, round(stretch[0][k], 4)), []).append((span, high))
        for room, side in side_frames.faces(e):
            if room in rooms and side in pw.SIDES:
                own.setdefault((room, side), []).append((span, e))
    rects = {rid: pw.drawn_rect(room) for rid, room in rooms.items()}
    near = {}
    for rid, rect in rects.items():
        if rect:
            for side, edge in zip(("east", "south", "west", "north"), (rect[0], rect[3], rect[2], rect[1]), strict=True):
                near.setdefault((side, round(edge, 4)), []).append(rid)
    out = []
    for (rid, side), found in sorted(own.items()):
        room = rooms[rid]
        if rid in off or room.get("floor") is None or room.get("scale", 1.0) < pw.FULL or room.get("terrain") in WET | set(sc.KITS):
            continue
        if any(e.get("kind") not in ("closed", "void") or e.get("exit_a") or e.get("exit_b") for _, e in found):
            continue
        p, q = sorted(pw.corners_of(room, side))
        k = 1 if side in ("north", "south") else 0
        beside = along.get((k, round(p[k], 4)), ())
        covered = [span for span, _ in found] + [span for span, high in beside if high is None or room["floor"] - high < gap_rule.CLOSE_H]
        for low, high in gap_rule.gaps(covered, p[1 - k], q[1 - k]):
            if (high - low) * CELL < gap_rule.GAP_MOST:
                continue
            across = [rooms[o] for o in near.get((side, round(p[k], 4)), ())
                      if o != rid and rooms[o].get("z") == room.get("z") and min(rects[o][3 - k], high) - max(rects[o][1 - k], low) > 0.1]
            if any(o.get("terrain") in WET for o in across) or not any(_under(o, room) for o in across):
                continue
            first = [e for _, e in sorted(found, key=lambda f: f[0][0] - f[0][1])]
            kind = material(world, doc["sides"], rid, side, first)
            key = side_key.rest_key(rid, side, sum(1 for e, _ in out if (e["a"], e["dir_a"]) == (rid, side)))
            e = dict(side_frames.rest_edge(key, (k, p[k]), low, high, [(rid, side, first[0])]), rim_only=True)
            rec = open_record(key, kind, (high - low) * CELL)
            if wanted(P, world, e, rec, P.geo_of(world, e, rec, {}), ground, lines):
                out.append((e, rec))
    return out


def _under(low, room):
    return low.get("floor") is not None and room["floor"] - low["floor"] >= gap_rule.CLOSE_H


def material(world, sides, room, side, edges):
    for e in edges:
        rec = sides.get(e["key"]) or {}
        kind = kind_of(world, rec, room, side) if "blocker" in rec else None
        if kind is None and rec.get("blocker") in STANDING:
            kind = rec["blocker"]
        if kind in STANDING:
            return kind
    terrain = world["rooms"][room].get("terrain")
    table = {k: w for k, w in sc.TERRAIN_KINDS.get(terrain, sc.OTHER_TERRAIN).items() if k in STANDING}
    return max(sorted(table or sc.OTHER_TERRAIN), key=lambda k: ((table or sc.OTHER_TERRAIN)[k], k != "boulder_field"))


def open_record(key, kind, length):
    family, _, land, closing = sc.CATALOGUE[kind]
    return {"at": [0.0, round(length, 3)], "blocker": kind, "by": OPEN_BY, "closing": closing, "family": family, "land": land, "rest": True,
            "depth": {"a": BAND, "b": BAND, "beyond": 0.0, "total": 2.0 * BAND}, "run": "", "forward": True, "plate": False,
            "seed": sc.seed_of(key, kind), "secondary": [], "i": 0, "fallback": False}


class Standing:
    def __init__(self, hidden, pieces):
        self.hidden, self.cells = hidden, {}
        for key, ps in pieces.items():
            self.add(key, ps)

    def add(self, key, ps):
        for p in ps:
            if p.role not in self.hidden and p.role != "small":
                self.cells.setdefault((math.floor(p.x / CELL), math.floor(p.y / CELL)), []).append((key, p))

    def spans(self, key, g, floor):
        ends = [g.xy(0.0, 0.0), g.xy(g.L, 0.0)]
        west, south = (math.floor((min(float(e[k]) for e in ends) - CELL) / CELL) for k in (0, 1))
        east, north = (math.floor((max(float(e[k]) for e in ends) + CELL) / CELL) for k in (0, 1))
        found = []
        for i in range(west, east + 1):
            for j in range(south, north + 1):
                for other, p in self.cells.get((i, j), ()):
                    if other == key or p.z + p.h < floor - RIM:
                        continue
                    u, v = (float(t) for t in g.uv(p.x, p.y))
                    if abs(v) <= DEEPEST and -p.wr < u < g.L + p.wr:
                        found.append((max(u - p.wr, 0.0), min(u + p.wr, g.L)))
        return gap_rule.merge(found)


def lay_open(P, c, key, first, standing, given):
    g = c.geos[key]
    taken = standing.spans(key, g, c.rims[key]["floor"]) if key in c.rims else []
    if taken and gap_rule.widest(gap_rule.gaps(taken, 0.0, g.L)) < gap_rule.GAP_MOST:
        c.pieces[key], c.held[key] = [], "wall"
        del c.rims[key]
        c.counts["open_sides_shut_already"] += 1
        return
    P.commit(c, key, P.candidates(c, key, list(given) + taken) if taken else first)
    standing.add(key, c.pieces.get(key) or ())


def wanted(P, world, e, rec, g, ground, lines):
    if "blocker" not in rec or rec.get("plate") or rec.get("same_as") or e.get("kind") not in ("closed", "void"):
        return None
    rooms = world["rooms"]
    if any(rooms[rid].get("terrain") in WET for rid in (e.get("a"), e.get("b")) if rid in rooms):
        return None
    room, side, sign = upper(world, e)
    if room is None or room in (world.get("off") or ()):
        return None
    if rooms[room].get("scale", 1.0) < pw.FULL:
        return None
    kind = kind_of(world, rec, room, side)
    floor = float(rooms[room]["floor"])
    if kind is None or not falls(g, ground, sign, floor) or crossed(g, lines):
        return None
    rim = {"room": room, "side": side, "sign": sign, "floor": floor, "kind": kind, "middle": _middle(rooms[room]),
           "wall": meant_to_rise(world, rec, room, side)}
    return rim if reached(P, g, ground, rim) else None


def reached(P, g, ground, rim):
    h, cut = profile(g, ground, rim["sign"], rim["floor"], np.arange(-DEEPEST, OUTMOST + 0.01, STEP))
    return bool((np.where(cut, -np.inf, h) >= lowest(P, rim["kind"])).any())


def tallest(P, kind):
    closer = P.sparse.closer_of(kind)
    return min(max(TALLEST * P.SPEC[closer][2], gap_rule.CLOSE_H + rise.FALL), rise.limit(rise.on_rim({}, closer), closer))


def lowest(P, kind):
    return gap_rule.CLOSE_H - tallest(P, kind)


def record(rec, rim):
    out = dict(rec, secondary=[], rim=rim["room"])
    if rec["blocker"] != rim["kind"]:
        family, _, land, closing = sc.CATALOGUE[rim["kind"]]
        out.update(blocker=rim["kind"], family=family, closing=closing, land=land, moved=MOVED)
    return out


def line(g, ground, rim, straight, least=0.0):
    vs = np.arange(-DEEPEST, OUTMOST + 0.01, STEP)
    h, cut = profile(g, ground, rim["sign"], rim["floor"], vs)
    k = int(round(FOOT / STEP))
    wide = np.array([cut[:, max(0, i - k):i + k + 1].any(axis=1) for i in range(len(vs))]).T
    firm = np.where(wide, -np.inf, h)
    held = firm >= -RIM
    highest = np.where(firm.max(axis=1) >= least, firm.argmax(axis=1), 0)
    at = np.where(held.any(axis=1), len(vs) - 1 - held[:, ::-1].argmax(axis=1), highest)
    at = np.array([at[max(0, i - 1):i + 2].min() for i in range(len(at))])
    out = vs[at]
    return np.full(len(out), out.min()) if straight else out


def sway(g, ground, rim, least):
    vs = np.arange(-DEEPEST, -DEEPEST + SWAY + 0.01, STEP / 2.0)
    h, cut = profile(g, ground, rim["sign"], rim["floor"], vs)
    return vs[np.logical_and.accumulate((h >= least + SPARE) & ~cut, axis=1).sum(axis=1).clip(1) - 1] + DEEPEST


def bent(P, g, ground, rim, straight):
    return RimGeo(g, ground, rim, straight, lowest(P, rim["kind"]))


class RimGeo:
    def __init__(self, g, ground, rim, straight, least):
        self.__dict__.update(vars(g))
        self.side = g
        self.sign, self.floor, self.middle = rim["sign"], rim["floor"], rim["middle"]
        self.rim_u, self.rim_v = places(g), line(g, ground, rim, straight, least)
        self.sway = np.zeros(len(self.rim_u)) if straight else sway(g, ground, rim, least)
        self.lo, self.hi = (-BAND, 0.0) if self.sign > 0 else (0.0, BAND)
        self.course = dict(g.course, amp=min(g.course["amp"], BAND / 2.0))

    def rim_at(self, u):
        return self.sign * np.interp(u, self.rim_u, self.rim_v)

    def xy(self, u, v):
        out = self.sign * (self.rim_at(u) + v)
        past = np.maximum(-DEEPEST - out, 0.0)
        return self.side.xy(u, self.sign * np.where(past > 0.0, -DEEPEST + past / BAND * np.interp(u, self.rim_u, self.sway), out))

    def uv(self, X, Y):
        u, v = self.side.uv(X, Y)
        return u, v - self.rim_at(u)

    def centre(self, u):
        return type(self.side).centre(self, u)

    def span(self):
        return self.hi - self.lo


def grown(P, g, ps, ground):
    if g.floor is None:
        return ps
    for p in ps:
        spec = P.SPEC.get(p.kind)
        if spec is None or p.role in ("small", "join") or p.mesh in P.sparse.MESHES:
            continue
        tall = tallest(P, p.kind)
        round_ = p.mesh in P.ROUND_MESHES
        need = 0.0
        for _ in range(2):
            here, low = under(P, ground, p)
            top = min(max(g.floor, here) + P.FILL_H, max(here + tall, here + (1.0 - p.blo) * p.h), here + p.most)
            need = max((top - here) / (1.0 - p.blo), top - low - SINK)
            p.h = max(p.h, need)
            if round_:
                widen(p, (top - here) * STOUT / 2.0)
        if p.mesh == "log":
            p.yaw = g.dir + LIE * math.remainder(p.yaw - g.dir, 2.0 * math.pi)
        room = room_by(g, p)
        if round_ and p.wr > room > 0.0:
            p.h = max(need, p.h * room / p.wr)
            widen(p, room, least=False)
    return ps


def walled(P, g, rng, ps, ground, rim, ways):
    if not rim["wall"]:
        return ps
    n = math.ceil(g.L / WALL["step"])
    wall = [p for i in range(n) for p in _wall_piece(P, g, rng, ground, rim, ways, g.L * (i + 0.5) / n)]
    return [p for p in ps if p.role == "small"] + wall


def _risen(P, g, rng, ground, rim, u, wide, out):
    p = P.make(g, rng, WALL["kind"], "core", u, wide, rim["sign"] * out)
    p.yaw = math.atan2(-rim["sign"] * g.ny, -rim["sign"] * g.nx) + math.pi / 2.0 + rng.uniform(-WALL["turn"], WALL["turn"])
    p.h = (rim["floor"] + WALL["top"] + rng.uniform(0.0, WALL["sway"]) - under(P, ground, p)[0]) / (1.0 - p.blo)
    return p


def _wall_piece(P, g, rng, ground, rim, ways, u):
    for wide in WALL["wide"]:
        for out in WALL_OUT:
            p = _risen(P, g, rng, ground, rim, u, wide, out)
            if p.wr <= room_by(g, p) and P.stand(ground, [copy.copy(p)])[0] and P.clear_ways([p], ways, ground)[0]:
                return [p]
    return []


def room_by(g, p):
    return float(np.hypot(p.x - g.middle[0], p.y - g.middle[1])) - AREA - AREA_KEEP


def under(P, ground, p):
    if p.mesh in P.ALONG_MESHES:
        land = np.asarray(ground.at(p.x + p.r * piece_footing.RING_X * math.cos(p.yaw), p.y + p.r * piece_footing.RING_X * math.sin(p.yaw)), float)
    else:
        land = np.asarray(ground.at(p.x + p.r * piece_footing.RING_X, p.y + p.r * piece_footing.RING_Y), float)
    return float(land[0]), float(land.min())


def widen(p, wr, least=True):
    if (p.wr < wr) == least:
        k = wr / p.wr
        p.wr, p.ar, p.r = p.wr * k, p.ar * k, p.r * k


def settled(g, ps):
    for p in ps:
        p.u, p.v = (float(t) for t in g.uv(p.x, p.y))
    return ps


def land_over(ground, E_points, steps_u, steps_v, floor):
    U, V = np.meshgrid(steps_u, steps_v, indexing="ij")
    high = ground.at(*E_points(U, V)).max(axis=1) >= floor + gap_rule.CLOSE_H
    half = (steps_u[1] - steps_u[0]) / 2.0 if len(steps_u) > 1 else 0.25
    return gap_rule.merge([(float(u - half), float(u + half)) for u, b in zip(steps_u, high, strict=True) if b])


def face_ways(overlays_dir):
    return {(rid, side): way for rid, side, way, _by, _name in side_hand.face_lines(overlays_dir)[0]}
