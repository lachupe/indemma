"""A marsh's water from its own words (FEAT.93): how much of a SHALLOW room lies under water, and where.

The user, 2026-10-23, at Soggy Plains 4775: the marshes "used to look not as deep as right now. more like the greeny patches with
some more water in them"; and of the rework: "shallow green marsh, water only where the words say". Each SHALLOW room gets a water
share from its description (reading()): open water, pools, mudholes, or none ("There is no clear water here though, only the
occasional feet-deep mudhole"), a marsh's middling share where the words say nothing. The water lies in patches that wander
(dry(): a two-scale noise over the room's points against the share's quantile), the rest wet ground just over the water. Nothing is
kept at a room's middle, and the share blends over the rooms' sides (share_field()): a pool or an island at every middle, or a room
of more water than its neighbours as a square of its own, reads as a quilt "buttoned in" at the rooms (the user, 2026-10-23), so the
patches wander over the whole marsh as one. water_bake.py and the planes stage (planes_faces.py) both
take it, and list each room's reading in water.json `marsh` for the developer."""
from __future__ import annotations

import json
import math
import os
import re

import numpy as np

from bake.shared import paths as store_paths, vocab, words
from bake.shared.noise import smoothstep, value_noise

# The readings, the first that matches wins: (name, share, the words).
READINGS = (
    ("none", 0.04, re.compile(r"\bno (?:clear |open |standing |real )?water\b|\bdry (?:ground|land|footing)\b", re.I)),
    ("little", 0.12, re.compile(r"\b(?:very |but )?(?:little|hardly any|scarcely any|not much) (?:open |clear |standing |real )?water\b", re.I)),
    ("open", 0.8, re.compile(r"\bopen water\b|\b(?:knee|waist|thigh)[- ]deep\b|\bwad(?:e|es|ing)\b|\bflooded\b|"
                             r"\bwater (?:everywhere|all around)\b|\bcovered (?:by|in|with) (?:water|a sheet of water)\b", re.I)),
    ("pools", 0.45, re.compile(r"\bpools?\b|\bponds?\b|\bpatch(?:es)? of (?:open |still |black )?water\b|\bpockets? of water\b|"
                               r"\b(?:stagnant|standing|black|brackish|still) water\b|\bmere\b", re.I)),
    ("mudholes", 0.14, re.compile(r"\bmud[- ]?holes?\b|\bpuddles?\b|\bsink ?holes?\b", re.I)),
)
NONE_WITH_HOLES = 0.12     # "no clear water ... only the occasional mudhole": a few holes, more than none
DEFAULT = ("marsh", 0.35)  # a marsh whose words say nothing of its water
OFFSETS = ((0, 1), (1, 0), (0, -1), (-1, 0))   # Grid.OFFSETS: north, east, south, west
MARSH_GROUND = 0.12        # units the wet ground stands over the marsh's water
STAND_EASE = 4.0           # points past a marsh room's stand (the planes stage's STAND_DISC round its plate's middle) over which the
                           # ground comes up to MARSH_GROUND: at the stand it lies at the water's level, the room's floor, so the room
                           # reads its drawn floor on the grid (height_invariants_smoke: 212 rooms 0.13 off in the release of 10-23)
REACH = 5                  # points past a marsh room's rect its ground still takes: the gaps between the rects and the channels laid
                           # along the exits between them (left full water, they drew the room grid as straight strips)
BLEND = 3.0                # points (FINE 8 a unit): how far a room's share reaches over its neighbours' (share_field())


MARSH_SHARE = 0.75         # the share of a reach's rooms that are a marsh's for it to be a marsh's water (a muddy pool among them)
MARSH_FROM = 0.5           # a room whose marshiness() is this or more is a marsh's (the words say marsh, or marsh and stream both, or the
                           # shallows crowd round it)
# The room's own words (words.MARSH_ROOM) against the stream's and the pond's (data/vocab/room_words.json, which the client's pool_shape()
# reads too): the one rule of a SHALLOW room's marsh, moved here from the client (BAKE.5 M1); the bake writes it per room (heights.json
# `marshiness`) and the client reads that.
_WATER_WORDS = {}
# The names of the tokens of the client's built-name list (place_floor.BUILT_NAME) that name no roofed or built place: an open piece of
# ground, a tree, a hole in the ground, a way, a fold or a pen. What is left of the list is a house, a pier, a quay ...: built.
_NOT_BUILT = {"grounds", "descents?", "holes?", "openings?", "trees?", "trunks?", "branches", "inside", "steps", "stairs?", "ferry", "ferries",
              "boats?", "ships?", "rafts?", "well", "ruins?", "ruined", "square", "court", "vault", "throne", "study", "bath", "baths",
              "terraces?", "posts?", "outlook", "roofless", "folds?", "sheepfolds?", "pens?", "floors?", "cells?", "stores?", "market",
              "street", "lane", "alley", "gardens?", "farms?", "shelters?", "gates?"}
# The caves of the client's rock names (local_space_root.ROCK_NAME) and a culvert: a roof of rock or stone over the water.
_ROOFED = ("caves?", "caverns?", "tunnels?", "grottos?", "grottoes", "mines?", "catacombs?")
_BUILT = []


def _tables():
    if not _WATER_WORDS:
        with open(os.path.join(store_paths.ROOT, "data", "vocab", "room_words.json"), encoding="utf-8") as handle:
            table = json.load(handle)
        for key in ("ground_edges.POND_WORDS", "ground_edges.STREAM_WORDS"):
            _WATER_WORDS[key] = re.compile(table[key], re.I)
        tokens = table["place_floor.BUILT_NAME"][len(r"\b(?:"):-len(r")\b")].split("|")
        rock = table["local_space_root.ROCK_NAME"]
        _BUILT.append(re.compile(r"\b(?:" + "|".join([t for t in tokens if t not in _NOT_BUILT] + [t for t in _ROOFED if t in rock] +
                                                    ["culverts?"]) + r")\b", re.I))
    return _WATER_WORDS["ground_edges.POND_WORDS"], _WATER_WORDS["ground_edges.STREAM_WORDS"], _BUILT[0]


def marshiness(rooms):
    """{room id (str): how much of a SHALLOW room is marsh rather than a stream, 0 to 1} for every SHALLOW room of `rooms` (a mapxml room dict:
    terrain, name, desc, x, y, z). The one marsh rule (BAKE.5 M1), the room's own words and nothing round it:
      0.0  a roofed or built place (its name says a cave, a house, a pier: the client's own built names), or open water (a beach or waves in its words, a lake, a tarn or a mere in its
           name, or in the words of a room with no marsh word of its own), or a stream word alone;
      0.2  a lone pond (no water or shallows beside it: the land round its pool), and a room whose words say nothing of wetness;
      1.0  a marsh word and no stream word, in its name first, then its description; 0.5 both. A marsh word that names a neighbour by
           its direction ("the marsh to the south") is not the room's.
    The area and the rooms round a room carry no room to marsh; the rooms beside count only for a pond."""
    pond, stream, built = _tables()
    water = set(vocab.terrain("water"))
    cells = {}
    for rid, room in rooms.items():
        cells.setdefault((room["x"], room["y"], room["z"]), []).append(rid)
    out = {}
    for rid, room in rooms.items():
        if room["terrain"] != "SHALLOW":
            continue
        name = (room.get("name") or "").lower()
        desc = (room.get("desc") or "").lower()
        value = None
        # open water: a lake in the name, or in the words of a room with no marsh word of its own (a marsh on an old lake's floor is a marsh)
        wet = words.MARSH_ROOM.search(name) or words.MARSH_ROOM.search(desc)
        if (built.search(name) or words.SHORE.search(name + " " + desc) or words.OPEN_WATER.search(name)
                or (words.OPEN_WATER.search(desc) and not wet)):
            value = 0.0
        elif pond.search(name) and not stream.search(name):
            around = [cells.get((room["x"] + dx, room["y"] + dy, room["z"]), ()) for dx, dy in OFFSETS]
            if all(rooms[q]["terrain"] not in water for side in around for q in side):
                value = 0.2
        for text in (name, desc) if value is None else ():
            text = words.MARSH_BY_DIRECTION.sub(" ", text)
            marshy, streamy = bool(words.MARSH_ROOM.search(text)), bool(stream.search(text))
            if marshy and not streamy:
                value = 1.0
            elif streamy and not marshy:
                value = 0.0
            elif marshy and streamy:
                value = 0.5
            if value is not None:
                break
        out[str(rid)] = 0.2 if value is None else value
    return dict(sorted(out.items(), key=lambda kv: int(kv[0])))


# The open land a marsh may lie on besides SHALLOW (FIX.547): a field, a wood, scrub or hill land named for a marsh (Soggy Plains, Swampy Bushes).
MARSH_LAND_TERRAINS = ("FIELD", "FOREST", "BRUSH", "HILLS")


def marsh_rooms(rooms):
    """{room id (str)} of the marshes of `rooms` (mapxml rooms: terrain, name, desc, x, y, z), the one marsh rule for what grows and lies there
    (FIX.547, the user 2026-11-16: "rocks in the marshes"): a SHALLOW room whose marshiness() is MARSH_FROM or more, and a room of the open
    land (MARSH_LAND_TERRAINS) whose own name is a marsh's (words.MARSH_ROOM, not one naming a neighbour by its direction)."""
    out = {rid for rid, value in marshiness(rooms).items() if value >= MARSH_FROM}
    for rid, room in rooms.items():
        if room["terrain"] in MARSH_LAND_TERRAINS and words.MARSH_ROOM.search(words.MARSH_BY_DIRECTION.sub(" ", room.get("name") or "")):
            out.add(str(rid))
    return out


def marsh_land(rooms):
    """The ids of the marshes of `rooms` that are no SHALLOW room (marsh_rooms()), as heights.json `marsh_land` lists them for the client
    (GroundEdges.marsh_land(): no strewn stones on a marsh's floor); a SHALLOW room's marsh is its `marshiness`."""
    return sorted((rid for rid in marsh_rooms(rooms) if rooms[int(rid) if int(rid) in rooms else rid]["terrain"] != "SHALLOW"), key=int)


def with_marshiness(hdoc, map_path):
    """`hdoc` (heights.json) with `marshiness`: marshiness() of every SHALLOW room of the map, and `marsh_land` (marsh_land()), which the
    client reads."""
    from bake.shared import mapxml
    rooms = mapxml.read_map(map_path)
    hdoc["marshiness"] = marshiness(rooms)
    hdoc["marsh_land"] = marsh_land(rooms)
    return hdoc


def is_marshy(room):
    """Whether a room (a surface input's: its "marsh" the marshiness() the stage gave it) is a marsh's."""
    return (room.get("marsh") or 0.0) >= MARSH_FROM


def is_marsh(rooms):
    """Whether a reach of these rooms is a marsh's water (kind "shallow"): MARSH_SHARE of them a marsh's or more."""
    rooms = list(rooms)
    return bool(rooms) and sum(1 for r in rooms if is_marshy(r)) >= MARSH_SHARE * len(rooms)


def reading(room):
    """(share, reading, quote) of a SHALLOW room (a mapxml room: name, desc): the first READINGS that its description (else its
    name) says, its words quoted; a marsh's DEFAULT where nothing does."""
    for text in (room.get("desc") or "", room.get("name") or ""):
        for name, share, words in READINGS:
            found = words.search(text)
            if not found:
                continue
            if name == "none" and READINGS[-1][2].search(text):
                name, share = "mudholes", NONE_WITH_HOLES
            return share, name, sentence(text, found.start())
    return DEFAULT[1], DEFAULT[0], ""


def sentence(text, at):
    """The sentence of `text` round the character `at`, on one line."""
    a = max(text.rfind(".", 0, at), text.rfind("!", 0, at), text.rfind("?", 0, at)) + 1
    ends = [k for k in (text.find(".", at), text.find("!", at), text.find("?", at)) if k >= 0]
    return " ".join(text[a:(min(ends) + 1 if ends else len(text))].split())


def _turned(I, J, a):
    c, s = np.cos(a), np.sin(a)
    return c * I - s * J, s * I + c * J


def noise(I, J):
    """The marsh's patch noise at absolute grid points (arrays): 0 to 1, three scales, each on a lattice turned its own way and all
    over a warped ground, so no patch's edge runs along the room grid (value noise on the grid's own axes cut at a share drew
    straight-edged blocks a cell big: the user's "buttoned in" look again, 2026-10-23); its patches smaller than a room, so they
    never join into a sheet that ends at a room's side."""
    I = I + (value_noise(I / 7.3 + 3.1, J / 7.3 + 8.3) - 0.5) * 4.5
    J = J + (value_noise(I / 7.3 + 41.9, J / 7.3 + 12.7) - 0.5) * 4.5
    a, b = _turned(I, J, 0.61)
    c, d = _turned(I, J, -1.13)
    e, f = _turned(I, J, 2.27)
    return (0.5 * value_noise(a / 4.2 + 17.1, b / 4.2 + 3.7) + 0.33 * value_noise(c / 2.2 + 5.5, d / 2.2 + 29.3)
            + 0.17 * value_noise(e / 1.2 + 9.9, f / 1.2 + 1.3))


def _quantiles():
    J, I = np.mgrid[0:384, 0:384].astype(np.float64)
    return np.quantile(noise(I * 1.7 + 911.0, J * 1.7 + 377.0), np.linspace(0.0, 1.0, 101))


QUANTILES = _quantiles()


def dry(I, J, share):
    """The points (absolute grid indices, arrays) of water share `share` (a number, or an array of the points' shares) that are wet
    ground, not water: those whose noise lies over the share's quantile, so about `share` of a room is water, in patches that wander."""
    t = np.interp(share, np.linspace(0.0, 1.0, 101), QUANTILES)
    return noise(I, J) > t


def reach(I, J, rects, others):
    """The points (absolute grid indices, arrays) a marsh's ground takes: within REACH of a marsh room's rect (`rects`, as
    share_field()'s), never inside another room of water's (`others` [(i0, i1, j0, j1)]: a stream or a pool keeps its water)."""
    m = np.zeros(np.shape(I), bool)
    for i0, i1, j0, j1 in (r[:4] for r in rects):
        m |= (I >= i0 - REACH) & (I < i1 + REACH) & (J >= j0 - REACH) & (J < j1 + REACH)
    for i0, i1, j0, j1 in others:
        m &= ~((I >= i0) & (I < i1) & (J >= j0) & (J < j1))
    return m


POND_NAME = re.compile(r"\b(ponds?|pools?|lakes?|meres?|tarns?|sink ?holes?|mud ?holes?)\b", re.I)   # a pond's, not a stream's
POND_EDGE = 0.8            # a pond's shore in a marsh: how far out of its middle (1 its rect's side) the water reaches, on the average
POND_WANDER = 0.35         # how far the shore wanders in or out of POND_EDGE


def pond_dry(I, J, rect):
    """The points (absolute grid indices, arrays) of a pond's rect (i0, i1, j0, j1: a room of water no marsh's, lying in a marsh) that
    are the marsh's ground round it: out of a rounded shore that wanders, so the pond lies in the marsh as a pool, not as its cell's
    square of water with straight sides (the user, 2026-10-23: the room-centred "buttoned in" look)."""
    i0, i1, j0, j1 = rect
    u = (I - (i0 + i1 - 1) / 2.0) / max((i1 - i0) / 2.0, 1.0)
    v = (J - (j0 + j1 - 1) / 2.0) / max((j1 - j0) / 2.0, 1.0)
    r = (np.abs(u) ** 3 + np.abs(v) ** 3) ** (1.0 / 3.0)
    edge = POND_EDGE + (value_noise(I / 3.7 + 23.3, J / 3.7 + 7.9) - 0.5) * 2.0 * POND_WANDER
    return (I >= i0) & (I < i1) & (J >= j0) & (J < j1) & (r > edge)


def ground_lift(I, J, mids, stand):
    """How high (units) the marsh's ground stands over its water at each point (absolute grid indices, arrays): MARSH_GROUND, easing to
    nothing at the marsh rooms' stands (`mids` [(i, j)] their plates' middles, `stand` points round them), where the room's floor is the
    water's level."""
    d = np.full(np.shape(I), np.inf)
    for ci, cj in mids:
        d = np.minimum(d, np.hypot(I - ci, J - cj))
    return MARSH_GROUND * smoothstep(stand, stand + STAND_EASE, d)


def lone_pond(rect, others):
    """Whether a pond's rect touches no other room of water's (`others` [(i0, i1, j0, j1)]): a lake of several rooms keeps its
    water whole (a pool a room would draw it as a row of buttons)."""
    i0, i1, j0, j1 = rect
    return not any(o != rect and o[0] <= i1 and i0 <= o[1] and o[2] <= j1 and j0 <= o[3] for o in others)


def in_marsh(rect, rects):
    """Whether a room of water's rect (i0, i1, j0, j1) lies by a marsh: touching (within REACH) a marsh room's of `rects`."""
    i0, i1, j0, j1 = rect
    return any(a - REACH <= i1 and i0 <= b + REACH and c - REACH <= j1 and j0 <= d + REACH for a, b, c, d in (r[:4] for r in rects))


def share_field(I, J, rects):
    """Each point's water share (I, J: absolute grid indices, arrays) blended from the marsh rooms' `rects` [(i0, i1, j0, j1, share)]
    (their points, ends open): a room's share weighs 1 inside it, falling off over BLEND beyond, so the share changes smoothly over
    the rooms' sides, never in a step that draws each room as a square of its own (the user, 2026-10-23: the "buttoned in" look).
    NaN where no room reaches."""
    num = np.zeros(np.shape(I))
    den = np.zeros(np.shape(I))
    for i0, i1, j0, j1, share in (r[:5] for r in rects):
        di = np.maximum(np.maximum(i0 - I, I - (i1 - 1)), 0.0)
        dj = np.maximum(np.maximum(j0 - J, J - (j1 - 1)), 0.0)
        w = np.exp(-(di * di + dj * dj) / (BLEND * BLEND))
        w[w < 1e-3] = 0.0
        num += w * share
        den += w
    with np.errstate(invalid="ignore"):
        return np.where(den > 0, num / np.where(den > 0, den, 1.0), np.nan)


def listing(rooms):
    """water.json `marsh`: {room: {"share", "reading", "quote"}} for every marsh room of `rooms` (a surface input's room dict; is_marshy())."""
    out = {}
    for rid, room in sorted(rooms.items(), key=lambda kv: int(kv[0])):
        if is_marshy(room):
            share, name, quote = reading(room)
            out[str(rid)] = {"share": share, "reading": name, "quote": quote}
    return out


def window_dry(rooms, shares, pt_of, x0, x1, y0, y1, Iw, Jw):
    """The marsh's dry ground in a window of the water's shape (bake/water/water_bake.py; FEAT.93): the points of a marsh's reach the noise
    leaves wet ground (dry()), the share blended over the rooms' sides (share_field()), a lone pond in the marsh a pool with a wandering
    shore (pond_dry()). `rooms` the rooms of water ({id: {rect, name}}), `shares` {marsh room: share}, `pt_of` (x, y) cells -> points,
    the window x0..x1, y0..y1 and its points' absolute indices Iw, Jw. Returns (dry mask, marsh room ids, their rects (i0, i1, j0, j1,
    share))."""
    rects, others, ponds, ids = [], [], [], []
    for i, r in rooms.items():
        if "rect" not in r:
            continue
        w, s_, ww, hh = r["rect"][:4]
        (a, d), (b, c) = pt_of(w, s_), pt_of(w + ww, s_ + hh)
        if b < x0 - 4 * BLEND or a > x1 + 4 * BLEND or d < y0 - 4 * BLEND or c > y1 + 4 * BLEND:
            continue
        pts = (math.ceil(a - 1e-6), math.floor(b + 1e-6) + 1, math.ceil(c - 1e-6), math.floor(d + 1e-6) + 1)
        if i in shares:
            rects.append(pts + (shares[i],))
            ids.append(i)
        else:
            others.append(pts)
            if POND_NAME.search(r.get("name") or ""):
                ponds.append(pts)
    out = np.zeros(np.shape(Iw), bool)
    if rects:
        Ig, Jg = Iw.astype(np.float64), Jw.astype(np.float64)
        share = share_field(Ig, Jg, rects)
        out = reach(Ig, Jg, rects, others) & dry(Ig, Jg, np.nan_to_num(share, nan=1.0))
        for pond in ponds:
            if in_marsh(pond, rects) and lone_pond(pond, others):
                out |= pond_dry(Ig, Jg, pond)
    return out, ids, rects


def guard(wet, kw, levw, Iw, Jw, ids, rects, marsh_dry, held, rooms, reach_of, levels, steps_at, steps, core):
    """A marsh room keeps water (2026-11-12: 57 of 351 marsh reaches had none: 12583 Muddy Bushes, 12667 The Sunken Forest, 11902 Path
    through the Wetlands). Where the shape's steps left none of a marsh room's rect wet in the window, the points of its rect the noise
    leaves water (not `marsh_dry`) are its water at its reach's level, but on another room's plate or a walked corridor (`held`): patches
    that wander over the rect as the marsh's do, never a pool round its middle (FEAT.93: no "buttoned in" look). `wet`, `kw`, `levw`
    changed in place. Then each marsh room's points in the window's `core` (j0, j1, i0, i1) left wet after each step (`steps_at` {step:
    mask}, and "guard") are added to `steps` {room: Counter}. Returns the points added."""
    added = np.zeros(wet.shape, bool)
    masks = []
    for rid, (i0, i1, j0, j1, _share) in zip(ids, rects):
        rect = (Iw >= i0) & (Iw < i1) & (Jw >= j0) & (Jw < j1)
        masks.append(rect)
        if rid not in reach_of or not rect.any() or (wet & rect).any():
            continue
        take = rect & ~marsh_dry & ~held & ~wet
        k = reach_of[rid]
        wet |= take
        kw[take] = k
        levw[take] = levels[k]
        added |= take
    c0, c1, c2, c3 = core
    in_core = (Jw >= c0) & (Jw < c1) & (Iw >= c2) & (Iw < c3)
    for rid, rect in zip(ids, masks):
        here = rect & in_core
        if here.any():
            for step, mask in list(steps_at.items()) + [("guard", wet)]:
                steps[rid][step] += int((mask & here).sum())
    return int(added.sum())


## How near its level a wet point of a marsh room's rect stands to be the room's own water (planes_guard()).
OWN_LEVEL = 0.05
## The share of its noise's pools under which a marsh room's own water is topped up to them (planes_guard()).
TOP_UP = 0.5


def planes_guard(wet, lev, out, I, J, rects, others, levels_at, bed):
    """The planes stage's marsh rule keeps every marsh room some water (the one the shipped water is: water_bake's guard() alone left
    12583 Muddy Bushes and 12667 The Sunken Forest dry, the planes stage drawing its own water; 114 of 328 marsh reaches had none,
    2026-11-12): a marsh room's rect (`rects` (i0, i1, j0, j1, share), absolute point indices I, J) where no `wet` point stands at its level
    (`lev` within OWN_LEVEL: another room's water reaching in is not its own) takes the points
    the marsh's noise leaves water (not dry() at its share), off the other rooms of water's rects (`others`), at the room's level (a rect's
    sixth item; a row without one is skipped), its bed `bed` under it. Wandering patches, as the marsh's own (FEAT.93).
    Returns (wet, lev, out) with the rooms' water added."""
    wet, lev, out = wet.copy(), lev.copy(), out.copy()
    if not rects:
        return wet, lev, out
    off = np.zeros(np.shape(I), bool)
    for i0, i1, j0, j1 in others:
        off |= (I >= i0) & (I < i1) & (J >= j0) & (J < j1)
    for row in rects:
        i0, i1, j0, j1, share = row[:5]
        rect = (I >= i0) & (I < i1) & (J >= j0) & (J < j1)
        if not rect.any():
            continue
        if len(row) < 6:                 # the room's own level (planes_faces: its plane); never another room's (a disc's, a neighbour's)
            continue
        level = float(row[5])
        # (the room has its own water where a wet point of its rect stands at its level; another room's water reaching in, 12163's at -0.25 in
        # 12583's rect at -0.37, is not its own: the planes stage's keep_off had taken its stand, the marsh's noise the rest)
        # ... and a room whose own points are fewer than TOP_UP of its noise's pools, or of its share of the free rect, is topped up to the
        # larger (FIX.474: 12583 kept 3 of its 16 on its cell's west edge, which the closed side's bank cut after the tile; FIX.474 too: where
        # the noise left a rect 0 or 2 points, 11902 Path through the Wetlands, it got none: the quota is the room's share, the points the
        # noise's, then the rect's lowest noise, wandering patches still)
        own = int((wet & rect & (np.abs(np.where(np.isfinite(lev), lev, np.inf) - level) < OWN_LEVEL)).sum())
        free = rect & ~off
        noise_wet = free & ~dry(I, J, share)
        need = max(int(math.ceil(TOP_UP * int(noise_wet.sum()) - 1e-9)), int(math.ceil(TOP_UP * share * int(free.sum()) - 1e-9)))
        if own >= need:
            continue
        take = noise_wet & ~wet
        short = need - own - int(take.sum())
        if short > 0:                    # the noise leaves too few: the rect's lowest-noise points, still free of water
            rest = np.flatnonzero(free & ~wet & ~take)
            if rest.size:
                rank = noise(I, J).ravel()[rest]
                pick = rest[np.argsort(rank, kind="stable")[:short]]
                flat = take.ravel().copy()
                flat[pick] = True
                take = flat.reshape(take.shape)
        wet |= take
        lev = np.where(take, level, lev)
        out = np.where(take, np.minimum(out, level - bed), out)
    return wet, lev, out


def own_points(wet, lev, I, J, rects, label=None):
    """[(room, mask)]: each marsh room's own pools (FIX.474; the user, 2026-11-12, "Keep it"): the `wet` points of its rect (`rects` rows
    (i0, i1, j0, j1, share, level, room), absolute point indices I, J) whose `lev` stands within OWN_LEVEL of its level. They keep the
    room's own reach, even where they touch a neighbouring marsh's water a little higher or lower (12583 Muddy Bushes' pools at -0.37 were
    labelled 12163's reach at -0.25, and its own reach dropped with no point); a small step in the water where two marsh rooms meet.
    With `label` (the planes stage's reach labels, 0 unlabelled), a wet point of the rect no reach has claimed is the room's own too, at its
    level: it would otherwise take the lowest neighbouring reach's level (FIX.474 / RC4: 11898 Wet Path held 3 points at a river's level)."""
    out = []
    lv = np.where(np.isfinite(lev), lev, np.inf)
    for row in rects:
        if len(row) < 7:
            continue
        i0, i1, j0, j1, _share, level, room = row[:7]
        rect = wet & (I >= i0) & (I < i1) & (J >= j0) & (J < j1)
        mask = rect & (np.abs(lv - float(level)) < OWN_LEVEL)
        if label is not None:
            mask |= rect & (label == 0)
        if mask.any():
            out.append((room, mask))
    return out

