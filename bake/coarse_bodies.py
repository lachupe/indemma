"""Coarse bodies (borders design §3, slice P1.2, FEAT.67): big bodies over chains of closed sides, before any fine blocker.

The user, 2026-11-03: "we often have 3 rooms, with the side walls going like -|_|-, and that means we could place a whole ridge there instead of
just boulders ... higher level heuristics that take the zone, the local landscape and sets of rooms into consideration and add BIG blockers."

The pass, in the design's order, on the closed edges of data/world/edges.json.gz (bake/steps/bake_edges.gd):
  1. chain      closed sides that share a lattice corner and a storey, split where three or more closed sides meet (a T or a crossing)
  2. shape      straight front, L, stepped (-|_|-), pocket, short chain; a corridor is two facing chains a row or two apart
  3. behind     what lies on the other side, a band 1..REACH_MOST cells deep: empty land, another mapped room, the drop (3D), water, a road
  4. choose     one body for the whole chain, the first that fits (chooser()): hand, town wall, ruin, forest, marsh, escarpment, ridge, none (a ravine: the canyon body's)
  5. fit        edges whose room the body cannot serve (a landmark's rooms plus a cell, a gap under GAP_LEAST, a drop that closes the side by
                itself) are handed to the fine pass with a reason; never left bare
  6. mark       `coarse` on every edge the body closes (the body id), `coarse_why` on the edges handed on

Outputs: land bodies as the surface solve's own constraints (`ridges` records, the shape ridge_areas() takes),
masses (forest and marsh cells, ForestBand's rule moved here, D16) for data/world/masses.json, the coarse marks, the report.

The 3D gap test (the user's remark on D15): between two mapped rooms a body fits only where the gap between their plates is GAP_LEAST or more AND
the floors of the two rooms differ by less than DROP_CLOSES. A side between rooms at very different heights (a cliff, a canyon floor, a tree, a wall,
a building's storey) is closed by the drop itself; no body fills the air between a canyon floor and the rim above, or blocks an upper storey.

Everything is a function of its inputs (a `World` of plain dicts); no room, count or id is named. Deterministic: hashes of cells, no randomness.
Run as `python3 -m bake.coarse_bodies` from the project (it imports the package bake).
"""
from __future__ import annotations

import gzip
import json
import math
import os
import re
import sys
from collections import Counter, defaultdict

from bake import desolation
from bake.land import landform_field
from bake.rooms import drawn_sides
from bake.side_plan import side_stand as sstand
from bake.shared import call_cache, grid
from bake.shared import vocab

from bake.shared.grid import CELL_UNITS as CELL  # noqa: E402  (FIX.800: the one home)
# compass: side name -> (dx, dy) of the cell across, y north; toward = the angle ridge_areas() takes (0 east, 90 north)
SIDES = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
TOWARD = {"east": 0.0, "north": 90.0, "west": 180.0, "south": 270.0}

# --- the rules' numbers (constants, tuned by the report, never by a room) ---------------------------------------------------------------
MIN_ROOMS = 3              # a chain of fewer front rooms is the fine pass's (design §3: 1-2 rooms)
REACH_MOST = 5             # D14: a body reaches up to 5 cells into empty land
REACH_NEAR_WAY = 2         # ... less (this many) where a road or water lies within WAY_NEAR cells of the chain's band
WAY_NEAR = 2
DECK_APART = 4.15          # a wall's height (WallPieces HEIGHT, side_kits.LOOK_SIZE) at full scale: rooms this far apart in floor stand a storey apart (storey_apart())
WAY_APART = 2.0            # floors this far apart: a way of the one runs on another storey than the other's wall (way_apart())
STAND_HALF = 5.0           # a room's plate, half width in units (its stand area and walkable middle), for the gap between two plates
PLATE_HALF = {"CITY": 7.0, "BUILDING": 7.0, "TUNNEL": 6.0, "CAVERN": 6.0}
GAP_LEAST = 6.0            # D15: a body between two mapped rooms only where the gap allows this many units
DROP_CLOSES = 3.0          # D15 3D: floors this far apart close the side by the drop itself (design: escarpment at Δh >= 3)
RAISE = (3.0, 19.0)        # a ridge's crest above the LOCAL floor of the room whose side it is (design §3); never more than RAISE[1] (rise_at())
PROMINENCE = 5.0           # units: a ridge's crest stands at least this over the highest local ground within its width (bake/surface_window.raster_areas); 0 between two mapped rooms
WANDER_KNOT = 3.0          # rooms between the knots the rise wanders between along a run (no flat crest line)
WANDER_ACROSS = 1.5        # units: a land body's line (crest, lip, strip end) moves this far either way across its side (no ruled line on even ground)
WANDER_WAVE = 4.0          # rooms between the knots the sideways offset wanders between (long gentle bends, no zigzag; one offset per room, so under a room is too short)
WANDER_ENDS = 1.5          # rooms over which the offset tapers to 0 at a run's ends (they lie at exits or corners), so it joins its neighbours
ROOM_HALF = 8.0            # half a cell, units: the distance from a room's middle to its side
REACH_IN = 6.0             # D2: a body reaches at most this many units into a room from its side
CLEAR_HALF = 4.0           # D2: the room's middle this many units across stays clear (C2: 3 units round every exit, EXIT_CLEAR, via the taper to 0 at run ends)
EXIT_CLEAR = 3.0
EXIT_GAP = 2.0             # cells: a room's exit side keeps a gap this wide, free of any coarse strip, out to EXIT_GAP_DEEP cells from the room's middle
EXIT_GAP_DEEP = 3.0
SKIRT = 1.0                # cells: a mapped room's plate and this skirt are never lifted by a coarse strip
CAP_CELLS = 2.0            # cells from a mapped room's side within which a coarse crest stands at most RAISE[1] over that room's floor
BANK_REACH = 3             # bake/mountain/field.py BANK_REACH: the cells off a water room that are its bank band; no land body there (D14 "less near rivers")
RAVINE_GAP = 4.0           # units of gap across a ravine-worded chain: the canyon body's (FEAT.227), never a coarse body
TOWN_SHARE = 0.6
FOREST_SHARE = 0.5
HILL_SHARE = 0.5
HALO = 1                   # C5: no body within a landmark's rooms plus this many cells, unless the kinds agree
LONG_FRONT = 6             # a closed front of this many rooms (or LONG_RUN in a row) on open land is a big body's (a forest line or a ridge), never a line of boulders
LONG_RUN = 5               # ... or this many collinear sides in one run (80 units)
EDGE_VOID = 8              # cells: a front with no room this far behind it (for most of its sides) is at the edge of the mapped area
EDGE_SHARE = 0.6
EDGE_RISE = (14.0, 18.0)   # an edge cliff's face above the room's floor (RAISE[1] still caps it)
EDGE_CREST_AT = 0.3        # the face reaches its top this far along the strip (0..1): steep, one-sided
EDGE_HILL_CREST_AT = 0.4   # a ridge at the edge of the mapped area is the zone's border: it rises from the side to its crest this far along the strip
EDGE_HILL_RISE = 8.0       # units: the border hill's crest stands at least this over the room's floor (a hill, not a swell behind the grass)
TOE_SKIRT = 0.0            # cells: a ridge's or escarpment's own front rooms keep no skirt: its toe stands on the side's line and the land IS the
                           # border (the user, 2026-11-07 and 11-11, rooms 5343/5345: "the hills should have been the border, not the rock or wall
                           # line below"; "this hill ridge ... to replace the bushes and be the northern border"); any other room keeps SKIRT
WOOD_NEAR = 4              # cells: forest or brush rooms (any region) this near a long front make it a forest line
FOREST_TERRAINS = ("FOREST", "BRUSH")
HILL_TERRAINS = ("HILLS", "MOUNTAINS")
WET_TERRAINS = ("WATER", "RAPIDS", "UNDERWATER")
ROAD_TERRAINS = ("ROAD",)
MARSH_SHARE = 0.4
VOTERS = ("FIELD", "HILLS", "MOUNTAINS", "CITY")        # ForestBand.VOTERS
FILLER_BAND = 5
LAND_BODIES = ("ridge", "escarpment")
MASS_BODIES = ("forest", "marsh")
RECORD_BODIES = ("town_wall", "ruin")                    # drawn by the pieces slice (P1.5): a wall run on the chain; no land change here

WORD_LISTS = {
    "forest": ("forest", "woods?", "woodland", "trees?", "thicket", "undergrowth", "canopy"),
    "marsh": ("marsh", "marshes", "marshy", "swamp", "bog", "fen", "mire", "reeds?"),
    "ravine": ("ravine", "chasm", "gorge", "canyon", "crevasse", "gully"),
    "cliff": ("cliffs?", "escarpment", "precipice", "sheer", "crag", "crags", "drop"),
    "hills": ("hills?", "mountains?", "ridge", "slopes?", "heights?", "peaks?"),
    "wall": ("walls?", "palisade", "stockade", "rampart", "battlements?"),
    "hedge": ("hedges?", "hedgerows?"),
}
WORDS = {name: re.compile(r"\b(%s)\b" % "|".join(names)) for name, names in WORD_LISTS.items()}
MASS_COLUMNS = ["x", "y", "z", "kind", "distance", "keep", "region", "body"]
DIRECTION_WORDS = {"north": ("north", "northern"), "south": ("south", "southern"), "east": ("east", "eastern"), "west": ("west", "western")}
# a sentence about every side at once ("huge cliff walls on either side of you", "hills all around"): it is every side's, kept whole for each
ALL_SIDES = re.compile(r"\b(?:on (?:either|both|all|every) sides?|(?:either|both|all|every) sides? of|all (?:a)?round|on all hands)\b")


# =================================================================================================================================
# World
# =================================================================================================================================
def make_world(rooms, filler=None, hand_rooms=(), landmarks=(), indoor=(), land_at=None, regions=None):
    """The inputs of the pass. `rooms`: id -> {"x","y","z","terrain", optional "region","floor","text"}; `filler`: region -> the regions.json `filler`
    block; `hand_rooms`: rooms a hand layer (land_hand ridges, summits, massifs) covers; `landmarks`: [{"id","rooms","kind"}]; `indoor`: rooms under
    a roof (no seeds); `land_at`: optional (x, y) -> the land's height at a cell, for the relief behind; `regions`: region -> biome."""
    at_cell = defaultdict(list)
    for rid, r in rooms.items():
        at_cell[(r["x"], r["y"])].append(rid)
    wet = defaultdict(list)
    for rid, r in rooms.items():
        if r.get("terrain") in WET_TERRAINS:
            wet[(r["x"], r["y"])].append(rid)
    decks_of(rooms)
    return {"rooms": rooms, "at_cell": at_cell, "wet": wet, "filler": filler or {}, "hand_rooms": set(hand_rooms), "landmarks": list(landmarks),
            "indoor": set(indoor), "land_at": land_at, "biomes": regions or {}}


def decks_of(rooms):
    """Marks each room's `deck`: rooms drawn in one cell and storey a storey apart (stacked(one_cell=True): 762 In a Tree-top over 619 Majestic Trees)
    are on decks of their own, 0 the lowest, each with its own sides; rooms nearer than a wall's height share one plan (FIX.411). A room drawn
    on another's rectangle stands on a deck of its own a wall's height OF THAT ROOM'S SCALE over it (FIX.793 r6, the coordinator's rule "two
    storeys keep their own walls": a miniature's storey, Grey Havens 101441 2.3 over 101440 at scale 0.5, Bree 120177 over 120174, Antti's
    cottage 113281 over 113225 at 0.25): each deck's walls stand on its own floor (side_frames.flat_ground()), never the upper room's course
    on the lower floor under it."""
    at = defaultdict(list)
    for rid, r in rooms.items():
        r["deck"] = 0
        if r.get("floor") is not None:
            at[(r["x"], r["y"], r["z"])].append(rid)
    for ids in at.values():
        if len(ids) < 2:
            continue
        deck, on = 0, []
        for rid in sorted(ids, key=lambda i: (float(rooms[i]["floor"]), i)):
            if any(stacked(rooms[q], rooms[rid], one_cell=True) for q in on):
                deck, on = deck + 1, []
            rooms[rid]["deck"] = deck
            on.append(rid)
    return rooms


# --- "these two rooms are one over the other" (fact room.stacked): the one rule every pass asks (decks_of(), side_stretches.drawn_together(),
# side_small.storey_apart(), same_place() and below()). Its levels, each defined once: at one floor (side_stand.FLOOR_AGREE, above()), a way's
# storey (WAY_APART, way_apart()) and a storey apart (a wall's height of the lower room, storey_apart()); a room's drawn rectangle and the one
# overlap test (bake/grid.rects_overlap()) are here only.
def wall_of(room):
    """A room's wall height: DECK_APART at the room's drawn scale (a room drawn smaller than its cell lays its walls at its scale)."""
    return DECK_APART * min(float(room.get("scale") or 1.0), 1.0) - 1e-6


def drawn_rect(room):
    """A room's drawn rectangle (west, south, east, north) on the lattice: its `rect` (a frame row's, drawn_at()'s), else its cell; None for no
    room or a room with no cell."""
    if not room:
        return None
    if room.get("rect"):
        return tuple(room["rect"])
    if "x" not in room or "y" not in room:
        return None
    return (room["x"], room["y"], room["x"] + 1, room["y"] + 1)


def rects_share(p, q, touch=1e-6):
    """Whether two rectangles (west, south, east, north) share an area (bake/grid.rects_overlap(): more than `touch` along each axis); False
    for None."""
    return p is not None and q is not None and grid.rects_overlap((p[0], p[1], p[2] - p[0], p[3] - p[1]), (q[0], q[1], q[2] - q[0], q[3] - q[1]), touch)


def storey_apart(r, q, full=False):
    """Whether rooms `r` and `q` ({floor, scale}) stand a storey apart: the higher's floor a wall's height of the lower room (wall_of(), at its
    drawn scale; `full`: at full scale, DECK_APART) or more over the lower's, so their walls' height ranges do not meet. False where a floor is
    unknown."""
    fr, fq = (r or {}).get("floor"), (q or {}).get("floor")
    if fr is None or fq is None:
        return False
    low, high = (r, q) if float(fr) <= float(fq) else (q, r)
    return float(high["floor"]) - float(low["floor"]) >= wall_of({} if full else low)


def way_apart(r, q):
    """Whether a way of room `q` runs on another storey than a wall of room `r` (or the other way round): their floors stand WAY_APART or more
    apart, a way's own height (side_small.storey_apart() and same_place(): a closed face counts against a way only on the way's own storey,
    the coordinator's rule of 2026-12-03). Not storey_apart(): at a wall's height a thicket of Moria's storey -5 stands in the way of a room
    2-4 units off (T3, FIX.793 r8c). False where a floor is unknown."""
    fr, fq = (r or {}).get("floor"), (q or {}).get("floor")
    return fr is not None and fq is not None and abs(float(fr) - float(fq)) >= WAY_APART


def above(high, low):
    """Whether room `high`'s floor stands over room `low`'s by more than side_stand.FLOOR_AGREE: not at one floor, so a wall at `low`'s floor
    is no wall at `high`'s (side_stand's one rule). False where a floor is unknown."""
    fh, fl = (high or {}).get("floor"), (low or {}).get("floor")
    return fh is not None and fl is not None and float(fh) - float(fl) > sstand.FLOOR_AGREE


def stacked(r, q, one_cell=False):
    """Whether rooms `r` and `q` stand two storeys apart: a storey apart (storey_apart()) and drawn on one rectangle (their drawn rectangles
    share an area), or, `one_cell`, drawn in one cell of the map a full storey apart whether or not their rectangles overlap (decks_of(): two
    miniatures side by side in a cell with a cliff step between keep their own walls, as main laid them; Cities' decision, FIX.793 r8c; side
    by side nearer than a full-scale wall they keep one plan, FIX.411). Each is a deck of its own; rooms nearer share one deck."""
    return storey_apart(r, q) and rects_share(drawn_rect(r), drawn_rect(q)) or one_cell and storey_apart(r, q, full=True)


def apart(r, q):
    """Whether rooms `r` and `q` each keep their own walls on a line they share: a storey apart (storey_apart(): two rooms side by side in one
    cell with a cliff step between, a miniature over its full-cell neighbour) or one over the other on one rectangle not at one floor
    (drawn_apart()). Two sides of such rooms are never twins (side_compose.twin_of())."""
    return storey_apart(r, q) or drawn_apart(r, q)


def drawn_apart(r, q):
    """Whether rooms `r` and `q` stand one over the other at all: drawn on one rectangle, not at one floor (above() either way: a tower's top
    over its inside, a gallery half a storey up). Their sides are two rooms' walls, each at its own floor (side_stretches.drawn_together()),
    though they share one deck while not stacked()."""
    return (above(r, q) or above(q, r)) and rects_share(drawn_rect(r), drawn_rect(q))


def level_of(rooms, e):
    """(storey, deck) of an edge's side: face a's storey, the higher deck of its two rooms (decks_of())."""
    a, b = rooms[e["a"]], rooms.get(e.get("b") or "")
    return a["z"], max(a.get("deck", 0), (b or {}).get("deck", 0))


def is_free(world, cell):
    """ForestBand's cell_free: no room of any storey stands on the cell, and it is not water nor road."""
    return cell not in world["at_cell"]


def plate_half(room):
    return PLATE_HALF.get(room.get("terrain", ""), STAND_HALF)


def cell_hash(x, y, k=0):
    x, y = math.floor(x), math.floor(y)    # a found rect's corner lies inside a cell (the farm court 110450): hashed by its cell
    h = (x * 73856093 ^ y * 19349663 ^ k * 83492791 ^ 0x5F3759DF) & 0xFFFFFFFF
    h ^= h >> 16
    h = (h * 2246822519) & 0xFFFFFFFF
    h ^= h >> 13
    return (h & 0xFFFFFF) / 16777215.0


# =================================================================================================================================
# 1. Chains
# =================================================================================================================================
def corners_of(room, side):
    """The lattice corners of a room's side: the cell (x, y) is [x, x+1] x [y, y+1]; a room of a local frame with a `rect` (bake/side_frames.py:
    [west, south, east, north] on the same lattice) has its own rectangle's sides."""
    if "rect" in room:
        x0, y0, x1, y1 = room["rect"]
        return {"north": ((x0, y1), (x1, y1)), "south": ((x0, y0), (x1, y0)), "east": ((x1, y0), (x1, y1)), "west": ((x0, y0), (x0, y1))}[side]
    x, y = room["x"], room["y"]
    return {"north": ((x, y + 1), (x + 1, y + 1)), "south": ((x, y), (x + 1, y)),
            "east": ((x + 1, y), (x + 1, y + 1)), "west": ((x, y), (x, y + 1))}[side]


OPPOSITE = vocab.opposite(4)
LINE_BODIES = ("forest", "marsh", "ridge", "escarpment", "hand")     # the land's bodies and the big planted ones (not a built run: a wall, a ruin)


def on_line(room, e):
    """Room `room` as edge `e` stands on it: a room drawn smaller than its cell (`scale`, FEAT.210) at its cell, not its own rectangle, where `e`
    is a land body's (LINE_BODIES: a forest, a marsh, a ridge, an escarpment, a hand ridge; the edge's `coarse` mark): the land's mass stays on
    the cell's line at full size, beside the small room's own ground (the user, 2026-11-11: the big trees by the Forsaken Inn 117057); a built
    course (a wall, a fence, a hedge, a kit) stands on the small room's own side. `room` itself for any other (None for None)."""
    if room is None or "scale" not in room or str(e.get("coarse") or "").split(":")[0] not in LINE_BODIES:
        return room
    return {k: v for k, v in room.items() if k not in ("rect", "scale")}


def stretch_of(rooms, e):
    """The lattice corners (p, q), p < q, of the stretch edge `e` stands on: the part of room a's side that room b's facing side shares (FIX.417: a
    room wider than a cell met by several rooms across has one edge per room across, each on its own stretch), a's whole side where b is not on
    that line (no b, a long way, b in another place), b's side where a is not in `rooms`; a stretch the edge names itself (`stretch`: a room's
    own wall past its ways, side_frames.rests()) as named. None where neither face has a side in `rooms`. Every bake step reads an edge's line
    here, never a room's whole side."""
    if e.get("stretch"):
        p, q = (tuple(c) for c in e["stretch"])
        return min(p, q), max(p, q)
    a, b = (on_line(rooms.get(e.get(f) or ""), e) for f in ("a", "b"))
    da = e.get("dir_a")
    db = e.get("dir_b") or OPPOSITE.get(da)
    if a is None or da not in SIDES:
        if b is None or db not in SIDES:
            return None
        p, q = corners_of(b, db)
        return min(p, q), max(p, q)
    p, q = corners_of(a, da)
    p, q = min(p, q), max(p, q)
    if b is None or db != OPPOSITE[da]:
        return p, q
    r, t = corners_of(b, db)
    r, t = min(r, t), max(r, t)
    k = 1 if da in ("north", "south") else 0          # the coordinate fixed along the side
    if abs(p[k] - r[k]) > 1e-6:
        # FEAT.210 (S3.4 Q7): the two sides stand apart, a room drawn smaller than its cell inside its cell: its own side, the strip between open.
        # Both drawn smaller: the smaller one's, drawn inside the other's rectangle (FIX.663: Rushey 3176's whole south line carried the River
        # Inn's miniature wall at the inn's scale, across 3176's way, where the inn's own front at 18106's north line is the way's)
        return (r, t) if b.get("scale", 1.0) < a.get("scale", 1.0) else (p, q)
    lo, hi = max(p[1 - k], r[1 - k]), min(q[1 - k], t[1 - k])
    if hi - lo <= 1e-6 or (lo <= p[1 - k] + 1e-6 and hi >= q[1 - k] - 1e-6):
        return p, q
    return ((lo, p[1]), (hi, p[1])) if k == 1 else ((p[0], lo), (p[0], hi))


def segments(world, edges):
    """The closed edges that stand on the world's land, one per lattice segment, storey and deck (decks_of()): {key, a, b, side, p, q, z, deck}. A
    closed edge whose rooms are not both in the world (a local space) is left out."""
    rooms = world["rooms"]
    out = {}
    for e in edges:
        if e.get("kind") != "closed" or e.get("dir_a") not in SIDES:
            continue
        a, b = e["a"], drawn_sides.across(e)        # (a one-faced side a drawn room touches is joined to it, EdgeWay.beside)
        if a not in rooms or (b and b not in rooms):
            continue
        p, q = stretch_of(rooms, e)
        z, deck = level_of(rooms, e)
        key = (p, q, z, deck)
        out.setdefault(key, {"key": e["key"], "a": a, "b": b, "side": e["dir_a"], "p": p, "q": q, "z": z, "deck": deck,
                                         "closures": tuple((e.get(c) or {}).get("kind", "") for c in ("closure_a", "closure_b"))})
    return list(out.values())


def chains_of(segs):
    """Connected closed sides: two share a corner on one storey and deck, and the corner is not a T or a crossing (three or more closed sides meet)."""
    at = defaultdict(list)
    for i, s in enumerate(segs):
        at[(s["p"], s["z"], s.get("deck", 0))].append(i)
        at[(s["q"], s["z"], s.get("deck", 0))].append(i)
    parent = list(range(len(segs)))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i
    for members in at.values():
        if len(members) == 2:
            parent[find(members[0])] = find(members[1])
    groups = defaultdict(list)
    for i in range(len(segs)):
        groups[find(i)].append(segs[i])
    return sorted(groups.values(), key=lambda g: (g[0]["z"], g[0].get("deck", 0), g[0]["p"], g[0]["q"]))


def fronts(chain):
    """The distinct rooms whose side the chain is (the `a` of each edge, and the `b` where a mapped room stands across)."""
    ids = []
    for s in chain:
        for r in (s["a"], s["b"]):
            if r and r not in ids:
                ids.append(r)
    return ids


# =================================================================================================================================
# 2. Shapes
# =================================================================================================================================
def shape_of(chain):
    """short (under MIN_ROOMS front rooms), straight (5 or more collinear, one line), line (a shorter straight run), L (two straight runs),
    stepped (-|_|-: three or more runs alternating the two axes), pocket (the chain closes three sides round rooms: runs on three directions)."""
    if len(fronts_a(chain)) < MIN_ROOMS:
        return "short"
    runs = runs_of(chain)
    dirs = {s["side"] for s in chain}
    if len(runs) == 1:
        return "straight" if len(chain) >= 5 else "line"
    if len(dirs) >= 3:
        return "pocket"
    if len(runs) == 2:
        return "L"
    return "stepped"


def fronts_a(chain):
    return sorted({s["a"] for s in chain})


def axis(s):
    return "h" if s["side"] in ("north", "south") else "v"


def runs_of(chain):
    """Maximal runs of collinear sides with one facing: [[seg...]] sorted along the line."""
    by = defaultdict(list)
    for s in chain:
        line = s["p"][1] if axis(s) == "h" else s["p"][0]
        by[(axis(s), line, s["side"], s["z"], s.get("deck", 0))].append(s)
    runs = []
    for k in sorted(by):
        group = sorted(by[k], key=lambda s: s["p"])
        cur = [group[0]]
        for s in group[1:]:
            if s["p"] == cur[-1]["q"]:
                cur.append(s)
            else:
                runs.append(cur)
                cur = [s]
        runs.append(cur)
    return runs


def corridors_of(chains):
    """Pairs of chain indices that face each other across a row or two of rooms (a valley): a straight run of one faces the opposite side of a
    run of the other, 1-2 cells apart, overlapping 3 or more cells."""
    runs = []
    for ci, chain in enumerate(chains):
        for run in runs_of(chain):
            if len(run) >= 3:
                s = run[0]
                line = s["p"][1] if axis(s) == "h" else s["p"][0]
                lo = min(r["p"][0] if axis(r) == "h" else r["p"][1] for r in run)
                hi = max(r["q"][0] if axis(r) == "h" else r["q"][1] for r in run)
                runs.append((ci, axis(s), line, s["side"], (s["z"], s.get("deck", 0)), lo, hi))
    opposite = {"north": "south", "south": "north", "east": "west", "west": "east"}
    pairs = set()
    for i, (ci, ax, line, side, z, lo, hi) in enumerate(runs):
        for cj, ax2, line2, side2, z2, lo2, hi2 in runs[i + 1:]:
            if ci == cj or ax != ax2 or z != z2 or side2 != opposite[side]:
                continue
            # facing each other: the one facing the other's way stands on the lower line toward it
            toward = SIDES[side][1 if ax == "h" else 0]
            apart = (line2 - line) * toward
            if 1 <= apart <= 3 and min(hi, hi2) - max(lo, lo2) >= 3:
                pairs.add((min(ci, cj), max(ci, cj)))
    return pairs


# =================================================================================================================================
# 3. The read behind
# =================================================================================================================================
def depth_free(world, room, side, most=REACH_MOST):
    """How many cells of empty land lie across `side` of `room` before a room, water or road, at most `most`; and what stopped it."""
    dx, dy = SIDES[side]
    for k in range(1, most + 1):
        c = (room["x"] + dx * k, room["y"] + dy * k)
        if not is_free(world, c):
            return k - 1, "room"
    return most, "land"


def wet_or_road_near(world, room, side, cells=WAY_NEAR):
    """Whether a mapped water or road room stands within `cells` of the band across a side (beside the band as well)."""
    dx, dy = SIDES[side]
    for k in range(1, REACH_MOST + 1):
        for off in range(-cells, cells + 1):
            c = (room["x"] + dx * k + (off if dx == 0 else 0), room["y"] + dy * k + (off if dy == 0 else 0))
            for rid in world["at_cell"].get(c, ()):
                if world["rooms"][rid].get("terrain") in WET_TERRAINS + ROAD_TERRAINS and max(abs(off), k) <= cells + 1:
                    return True
    return False


def gap_units(world, s):
    """The horizontal gap between the plates of the two rooms on a mapped side."""
    ra, rb = world["rooms"][s["a"]], world["rooms"][s["b"]]
    return CELL - plate_half(ra) - plate_half(rb)


def drop_of(world, s):
    """The floors' difference across a mapped side, 0 when a floor is unknown (then only the horizontal gap counts)."""
    ra, rb = world["rooms"][s["a"]], world["rooms"][s["b"]]
    if ra.get("floor") is None or rb.get("floor") is None:
        return 0.0
    return abs(float(ra["floor"]) - float(rb["floor"]))


# a sentence's clauses: split at ';', ', and', ', but' and 'while' (as tools/readings_sides.py reads a side's gate)
CLAUSE_SPLIT = re.compile(r";|,\s*(?:and|but|while)\b|\swhile\s")


def side_sentences(text, side, whole=None):
    """The words of `text` (lower case) about compass side `side`: of each sentence that names it, only the clauses that do, so that "A sturdy
    wooden fence stands to the south, while dense thorny bushes grow in abundance to the north" (Grazing Land 110579) gives its south the fence
    and not the thorns; a sentence `whole` (a compiled pattern) matches is kept whole, and so is one about every side at once (ALL_SIDES: "huge
    cliff walls on either side of you", Nan Duin 297)."""
    names = DIRECTION_WORDS.get(side, ())
    named = [re.compile(r"\b%s\b" % n) for n in names]
    out = []
    for sent in re.split(r"(?<=[.!?])\s+", (text or "").lower()):
        if (whole is not None and whole.search(sent)) or ALL_SIDES.search(sent):
            out.append(sent)
        elif any(rx.search(sent) for rx in named):
            out.extend(c.strip() for c in CLAUSE_SPLIT.split(sent) if any(rx.search(c) for rx in named))
    return " ".join(out)


def side_words(world, s):
    """The words of the front room's description about the side's direction (side_sentences()), lower case."""
    return side_sentences(world["rooms"][s["a"]].get("text"), s["side"])


def read_behind(world, chain):
    """What lies behind a chain: counts over its edges."""
    rooms = world["rooms"]
    n = len(chain)
    free = mapped = drop = 0
    depth = []
    near_way = wet = road = 0
    gaps = []
    for s in chain:
        ra = rooms[s["a"]]
        if s["b"]:
            mapped += 1
            if drop_of(world, s) >= DROP_CLOSES:
                drop += 1
            gaps.append(gap_units(world, s))
            continue
        d, stop = depth_free(world, ra, s["side"])
        depth.append(d)
        if d >= 1:
            free += 1
        if wet_or_road_near(world, ra, s["side"]):
            near_way += 1
        # a water or road room right across (the band stops on it) is water or road behind
        dx, dy = SIDES[s["side"]]
        for rid in world["at_cell"].get((ra["x"] + dx * (d + 1), ra["y"] + dy * (d + 1)), ()):
            t = rooms[rid].get("terrain")
            wet += t in WET_TERRAINS
            road += t in ROAD_TERRAINS
    terr = Counter(rooms[r].get("terrain", "") for r in fronts_a(chain))
    total = max(1, sum(terr.values()))
    words = " ".join(side_words(world, s) for s in chain)
    relief = relief_behind(world, chain)
    return {"edges": n, "free": free, "mapped": mapped, "drop": drop, "depth": sorted(depth), "near_way": near_way, "wet": wet, "road": road,
            "gap_min": min(gaps) if gaps else None, "terrain": dict(terr), "total": total, "words": words, "relief": relief,
            "free_share": free / n, "reach": reach_of(depth, near_way, n)}


def reach_of(depth, near_way, n):
    """How far a body reaches: the median free depth, at most REACH_MOST, REACH_NEAR_WAY where a way lies near (D14)."""
    if not depth:
        return 0
    med = depth[len(depth) // 2]
    return min(med, REACH_NEAR_WAY if near_way * 2 >= max(1, n) else REACH_MOST)


def relief_behind(world, chain):
    """rising / falling / flat from the land two cells behind against the front rooms' floors; flat when the land is unknown."""
    land = world.get("land_at")
    if land is None:
        return "flat"
    rooms = world["rooms"]
    delta = []
    for s in chain:
        if s["b"]:
            continue
        ra = rooms[s["a"]]
        if ra.get("floor") is None:
            continue
        dx, dy = SIDES[s["side"]]
        delta.append(float(land((ra["x"] + 2 * dx, ra["y"] + 2 * dy))) - float(ra["floor"]))
    if not delta:
        return "flat"
    m = sum(delta) / len(delta)
    return "rising" if m > 2.0 else "falling" if m < -2.0 else "flat"


def seeds_near(world, chain, cells=3):
    """Forest and brush rooms of a filler region within `cells` of the chain's rooms."""
    rooms = world["rooms"]
    n = 0
    mine = set(fronts_a(chain))
    for rid in mine:
        r = rooms[rid]
        for dy in range(-cells, cells + 1):
            for dx in range(-cells, cells + 1):
                for other in world["at_cell"].get((r["x"] + dx, r["y"] + dy), ()):
                    o = rooms[other]
                    spec = world["filler"].get(o.get("region", ""))
                    if spec and o.get("terrain") in spec.get("seeds", FOREST_TERRAINS) and o["z"] == r["z"]:
                        n += 1
    return n


# =================================================================================================================================
# 4-5. Choose and fit
# =================================================================================================================================
def wood_near(world, chain, cells=WOOD_NEAR):
    """Forest and brush rooms of any region within `cells` of the chain's front rooms (same storey), not on the chain's own far side count too."""
    rooms = world["rooms"]
    mine = set(fronts_a(chain))
    n = 0
    seen = set()
    for rid in mine:
        r = rooms[rid]
        for dy in range(-cells, cells + 1):
            for dx in range(-cells, cells + 1):
                for other in world["at_cell"].get((r["x"] + dx, r["y"] + dy), ()):
                    if other in seen or other in mine:
                        continue
                    o = rooms[other]
                    if o.get("terrain") in FOREST_TERRAINS and o["z"] == r["z"]:
                        seen.add(other)
    return len(seen)


def at_map_edge(world, chain):
    """Whether most front sides of the chain have no room (and no water or road) within EDGE_VOID cells behind: the mapped area ends here."""
    rooms = world["rooms"]
    far = [s for s in chain if not s["b"] and depth_free(world, rooms[s["a"]], s["side"], EDGE_VOID)[0] >= EDGE_VOID]
    return len(far) >= EDGE_SHARE * len(chain)


def is_long(chain):
    """A long closed front: LONG_FRONT rooms, or a straight run of LONG_RUN sides."""
    return len(fronts_a(chain)) >= LONG_FRONT or max((len(r) for r in runs_of(chain)), default=0) >= LONG_RUN


def landmark_halo(world):
    """cell -> [landmark] for each landmark's rooms plus HALO cells."""
    halo = defaultdict(list)
    rooms = world["rooms"]
    for lm in world["landmarks"]:
        for rid in lm.get("rooms", ()):
            r = rooms.get(rid)
            if r is None:
                continue
            for dy in range(-HALO, HALO + 1):
                for dx in range(-HALO, HALO + 1):
                    halo[(r["x"] + dx, r["y"] + dy)].append(lm)
    return halo


# A ravine-worded chain is no coarse body: canyons, gorges and ravines are land_compile's canyon bodies (FEAT.227, tools/land_trench.py;
# bake/land/landform_field.py sinks their floors). The coarse ravine (parked 2026-11-04, water-blind) is deleted.
RAVINE_PARKED = "a canyon body's (FEAT.227)"


def chooser(world, chain, behind, shape):
    """The body for a chain: (kind, why). The first that fits (design §3's table); "none" with the reason when none."""
    if shape == "short":
        return "none", "short chain"
    terr, total, words = behind["terrain"], behind["total"], behind["words"]
    share = lambda names: sum(terr.get(t, 0) for t in names) / total
    hand = [r for r in fronts_a(chain) if r in world["hand_rooms"]]
    if len(hand) * 2 >= len(fronts_a(chain)):
        return "hand", "a hand layer covers the rooms"
    if share(("CITY",)) >= TOWN_SHARE:
        return "town_wall", "city rooms along the chain"
    fronts, states = fronts_a(chain), world.get("desolation")
    if WORDS["wall"].search(words) and any(desolation.ruined(states, r) for r in fronts) \
            and sum(desolation.desolated(states, r) for r in fronts) * 2 >= len(fronts):
        # a wall named along a chain whose rooms are by half or more left to the land or worse and one of them a ruin (FEAT.318): the ancient
        # walls by the Road to Fornost (116926 "an ancient wall", 116932 "ancient rubble and low, weathered stone walls", both overgrown by
        # their readings, beside 116800's "grim ruin") stand as a ruin course; a ruined room alone among kept ones does not make one
        return "ruin", "the desolation record calls the fronts' rooms overgrown or worse, one of them ruined (FEAT.318), and the words name a wall"
    free = behind["free_share"] >= 0.5
    if WORDS["cliff"].search(words) and not WORDS["ravine"].search(words) and (behind["reach"] >= 1 or behind["mapped"] > 0):
        return "escarpment", "cliff words"         # the side's own words name a cliff: it wins over the trees above it (Nan Duin 297)
    forest_signal = (share(FOREST_TERRAINS) >= FOREST_SHARE or WORDS["forest"].search(words) or behind["near_seeds"] > 0
                     or "woodland" in behind.get("biome", "") or "forest" in behind.get("biome", ""))
    if free and forest_signal and behind["reach"] >= 1:
        return "forest", "a wood that way"
    if free and (WORDS["marsh"].search(words) or share(("MARSH", "SWAMP")) >= MARSH_SHARE or behind["wet"] * 2 >= behind["edges"]):
        return "marsh", "wet land behind"
    if (WORDS["ravine"].search(words) or behind["corridor"]) and (behind["reach"] >= 1 or (behind["gap_min"] or 0) >= RAVINE_GAP):
        if share(HILL_TERRAINS) >= HILL_SHARE or WORDS["ravine"].search(words):
            return "none", RAVINE_PARKED
    if behind["drop"] * 2 >= max(1, behind["mapped"]) and behind["mapped"] > 0 or WORDS["cliff"].search(words) or behind["relief"] == "falling":
        if behind["reach"] >= 1 or behind["mapped"] > 0:
            return "escarpment", "a drop across the chain or cliff words"
    if share(HILL_TERRAINS) >= HILL_SHARE or WORDS["hills"].search(words) or behind["relief"] == "rising":
        if behind["reach"] >= 1 or behind["mapped"] > 0:
            return "ridge", "hills or mountains, the relief behind rising or flat"
    # a long closed front on open land (the edge of the mapped area): a big body reads, a line of boulders does not
    if free and behind["reach"] >= 1 and behind.get("long"):
        if behind.get("near_wood", 0) > 0:
            return "forest", "a long open front with a wood near: a forest line"
        if behind.get("edge"):
            return "escarpment", "a long front at the edge of the mapped area: a cliff line"
        return "ridge", "a long open front: a ridge line"
    return "none", "nothing behind fits"


def wet_near(world, cells, reach=BANK_REACH):
    """The mapped water rooms within `reach` cells (either axis) of any of `cells`."""
    found = set()
    for cx, cy in cells:
        for dx in range(-reach, reach + 1):
            for dy in range(-reach, reach + 1):
                found.update(world["wet"].get((cx + dx, cy + dy), ()))
    return found


def footprint(world, s, behind):
    """The cells a land body on this edge covers: its room, and across the side the band it reaches (the mapped room across, for a side between rooms)."""
    ra = world["rooms"][s["a"]]
    if s["b"]:
        rb = world["rooms"][s["b"]]
        return [(ra["x"], ra["y"]), (rb["x"], rb["y"])]
    dx, dy = SIDES[s["side"]]
    return [(ra["x"] + dx * k, ra["y"] + dy * k) for k in range(0, max(1, behind["reach"]) + 1)]



def both_say_hedge(rooms, a, b, side, kinds=("", "")):
    """Whether BOTH faces (rooms `a` and `b`, `a` on compass `side`) of a side say hedge: each by the words about its own side of it or by its
    closure kind (`kinds`, the edge bake's reading of the face), and at least one in words (those sentences or its room's name), because a closure
    kind alone is the terrain's default look and many sides have it. Then the side is a hedge, whatever body a chain's other rooms (a town's) give
    it and whatever the terrain suggests (the user, 2026-11-11, Tharbad 11214 west). One face saying it changes nothing. The one place the rule lives."""
    opp = OPPOSITE.get(side)
    if not (b and opp and a in rooms and b in rooms):
        return False
    said = [bool(WORDS["hedge"].search(side_sentences(rooms[r].get("text"), d) + " " + (rooms[r].get("name") or "").lower()))
            for r, d in ((a, side), (b, opp))]
    return any(said) and all(said[i] or kinds[i] == "hedge" for i in (0, 1))


def both_name_hedge(world, s):
    """both_say_hedge() for a segment of segments()."""
    return both_say_hedge(world["rooms"], s["a"], s["b"], s["side"], s.get("closures") or ("", ""))


def fit_edge(world, s, kind, behind, halo):
    """Whether a body of `kind` may serve this edge: (True, "") or (False, reason)."""
    rooms = world["rooms"]
    ra = rooms[s["a"]]
    for lm in halo.get((ra["x"], ra["y"]), ()):
        if kind not in lm.get("agrees", ()):
            return False, "landmark"
    if kind == "town_wall" and both_name_hedge(world, s):
        return False, "both rooms name a hedge"         # the user, 2026-11-11 (Tharbad 11214 west): both rooms say hedge (words or closure), so it is a hedge, not a town wall
    if kind in RECORD_BODIES or kind == "hand":
        return True, ""
    if kind in LAND_BODIES:
        # D14 "less near rivers": no land body over a mapped water room, its water apron or its bank band
        if wet_near(world, footprint(world, s, behind)):
            return False, "water bank"
    if s["b"]:
        # between two mapped rooms (D15 + the user's 3D remark)
        if kind in MASS_BODIES:
            return False, "no empty land between mapped rooms"
        if drop_of(world, s) >= DROP_CLOSES:
            return False, "drop"
        if gap_units(world, s) < GAP_LEAST:
            return False, "gap"
        return True, ""
    d, _ = depth_free(world, ra, s["side"])
    if d < 1:
        return False, "no land behind"
    return True, ""


def chain_id(chain):
    s = min(chain, key=lambda s: (s["z"], s.get("deck", 0), s["p"], s["q"]))
    return "%d.%d.%d" % (s["p"][0], s["p"][1], s["z"]) + (".d%d" % s["deck"] if s.get("deck") else "")


def plan(world, edges):
    """The whole pass. Returns {"bodies": [...], "chains": [...], "coarse": {edge key: body id}, "handed": {edge key: reason}, "ridges": [...],
    "masses": [...], "kinds": Counter}."""
    segs = segments(world, edges)
    world["exits"] = {(e[k], e[d]) for e in edges if e.get("kind") != "closed" for k, d, x in (("a", "dir_a", "exit_a"), ("b", "dir_b", "exit_b"))
                      if e.get(k) and e.get(x) and e.get(d) in SIDES}
    chains = chains_of(segs)
    corridor = set()
    for i, j in corridors_of(chains):
        corridor.update((i, j))
    halo = landmark_halo(world)
    bodies, rows, coarse, handed, ridges = [], [], {}, {}, []
    for ci, chain in enumerate(chains):
        shape = shape_of(chain)
        behind = read_behind(world, chain)
        behind["corridor"] = ci in corridor
        behind["near_seeds"] = seeds_near(world, chain) if shape != "short" else 0
        behind["long"] = shape != "short" and is_long(chain)
        behind["near_wood"] = wood_near(world, chain) if behind["long"] else 0
        behind["edge"] = behind["long"] and at_map_edge(world, chain)
        region = world["rooms"][chain[0]["a"]].get("region", "")
        behind["biome"] = world["biomes"].get(region, "")
        kind, why = chooser(world, chain, behind, shape)
        cid = chain_id(chain)
        rows.append({"id": cid, "shape": shape, "kind": kind, "edges": len(chain), "rooms": len(fronts_a(chain)), "why": why, "reach": behind["reach"],
                     "free": behind["free"], "mapped": behind["mapped"], "drop": behind["drop"], "gap_min": behind["gap_min"]})
        if kind == "none":
            for s in chain:
                handed[s["key"]] = why
            continue
        served = []
        for s in chain:
            ok, reason = fit_edge(world, s, kind, behind, halo)
            if ok:
                served.append(s)
                coarse[s["key"]] = "%s:%s" % (kind, cid)
            else:
                handed[s["key"]] = reason
        if kind == "hand" or not served:
            rows[-1]["served"] = len(served)
            continue
        rows[-1]["served"] = len(served)
        body = {"id": "%s:%s" % (kind, cid), "kind": kind, "chain": cid, "shape": shape, "reach": behind["reach"], "edges": [s["key"] for s in served]}
        bodies.append(body)
        if kind in LAND_BODIES:
            ridges.extend(land_records(world, kind, cid, served, behind))
    masses = band_cells(world) if world["filler"] else []
    masses = merge_masses(masses, mass_cells(world, bodies, chains, segs))
    return {"bodies": bodies, "chains": rows, "coarse": coarse, "handed": handed, "ridges": ridges, "masses": masses,
            "kinds": Counter(r["kind"] for r in rows)}


# =================================================================================================================================
# Land bodies as the surface solve's constraints
# =================================================================================================================================
def rise_at(h0, h1, t, factor=1.0):
    """The rise of a crest above the local floor at position `t` rooms along a run: wanders smoothly between hashed knots every WANDER_KNOT rooms,
    RAISE[0]..RAISE[1] (times `factor`), never above RAISE[1]."""
    k = math.floor(t / WANDER_KNOT)
    f = t / WANDER_KNOT - k
    f = f * f * (3.0 - 2.0 * f)
    w = cell_hash(h0, h1, k) * (1.0 - f) + cell_hash(h0, h1, k + 1) * f
    return min(RAISE[1], RAISE[0] + (RAISE[1] - RAISE[0]) * w * factor)


def wander_at(h0, h1, i, n):
    """The sideways offset (units, + outward / - into the room) of a body's line at room `i` of a run of `n`: a smooth hashed bend of WANDER_WAVE rooms,
    at most WANDER_ACROSS either way, tapered to 0 over WANDER_ENDS rooms at both run ends (exits and corners)."""
    k = math.floor(i / WANDER_WAVE)
    f = i / WANDER_WAVE - k
    f = f * f * (3.0 - 2.0 * f)
    w = cell_hash(h0, h1, k + 1000) * (1.0 - f) + cell_hash(h0, h1, k + 1001) * f
    e = min(1.0, max(0.0, min(i, n - 1 - i) / WANDER_ENDS))
    return WANDER_ACROSS * (2.0 * w - 1.0) * e * e * (3.0 - 2.0 * e)


def clamp_wander(off, length):
    """`off` limited to WANDER_ACROSS either way and so that a line `length` units from the room's middle stays out of the clear middle
    (CLEAR_HALF) and no more than REACH_IN into the room (D2)."""
    least = max(CLEAR_HALF, ROOM_HALF - REACH_IN)
    return max(least - length, min(WANDER_ACROSS, max(-WANDER_ACROSS, off)))


_NEAR = {}            # id(rooms dict) -> (the dict, its size, {(z, cell x, cell y): [(order, id)]}): rooms_near()'s index


def rooms_near(world, me, reach):
    """The ids of `world`'s rooms on `me`'s storey whose cell lies within `reach` of it (a square), in the rooms' own order: clear_of()'s
    candidates from an index by storey and cell (made once per rooms dict, again when it changes size), not a scan of every room per call
    (bake-speed 4b: 1357 calls over ~30k rooms took 18 s of the coarse pass). The caller still applies its exact test."""
    rooms = world["rooms"]
    held = _NEAR.get(id(rooms))
    if held is None or held[0] is not rooms or held[1] != len(rooms):
        buckets = defaultdict(list)
        for order, (oid, o) in enumerate(rooms.items()):
            buckets[(o["z"], math.floor(o["x"]), math.floor(o["y"]))].append((order, oid))
        if len(_NEAR) >= 4:
            _NEAR.clear()
        held = _NEAR[id(rooms)] = (rooms, len(rooms), buckets)
    buckets, z, x, y = held[2], me["z"], me["x"], me["y"]
    found = []
    for bx in range(math.floor(x - reach), math.floor(x + reach) + 1):
        for by in range(math.floor(y - reach), math.floor(y + reach) + 1):
            found.extend(buckets.get((z, bx, by), ()))
    return [oid for _order, oid in sorted(found)]


def clear_of(world, rid, cells, skirt=SKIRT, own=()):
    """What a coarse strip from room `rid` keeps clear (cell offsets from the room, y north): `avoid` rects (x0, y0, x1, y1) -- every mapped room of the same
    storey within the strip's reach with its plate and SKIRT, and the gap of every exit side (EXIT_GAP wide, EXIT_GAP_DEEP out from the room's middle) --
    and `caps` (dx, dy, floor): the rooms near which the crest stands at most RAISE[1] over their floor."""
    rooms = world["rooms"]
    me = rooms[rid]
    reach = cells + 2.0 + EXIT_GAP_DEEP
    avoid, caps = [], []
    for oid in rooms_near(world, me, reach):
        o = rooms[oid]
        dx, dy = o["x"] - me["x"], o["y"] - me["y"]
        if o["z"] != me["z"] or max(abs(dx), abs(dy)) > reach:
            continue
        half = 0.5 + (skirt if oid in own else SKIRT)      # the body's own front rooms keep `skirt` (TOE_SKIRT: none), any other room the full one
        avoid.append((dx - half, dy - half, dx + half, dy + half))
        if o.get("floor") is not None:
            caps.append((dx, dy, round(float(o["floor"]), 2)))
        for side, (sx, sy) in SIDES.items():
            if (oid, side) in world.get("exits", ()):
                w = EXIT_GAP / 2.0
                far = EXIT_GAP_DEEP
                x0, x1 = (dx - far, dx) if sx < 0 else (dx, dx + far) if sx > 0 else (dx - w, dx + w)
                y0, y1 = (dy - far, dy) if sy < 0 else (dy, dy + far) if sy > 0 else (dy - w, dy + w)
                if sx:
                    y0, y1 = dy - w, dy + w
                if sy:
                    x0, x1 = dx - w, dx + w
                avoid.append((x0, y0, x1, y1))
    return avoid, caps


def land_records(world, kind, cid, served, behind):
    """`ridges` records (the shape ridge_areas() takes): per straight run, the rooms of the run, `toward` the way across, `cells` how far, `crest`
    the absolute top. An escarpment is a steeper, higher one (`grade` 1.0: a face). A run's rooms are the run's front rooms (a mapped room across is not a start)."""
    rooms = world["rooms"]
    out = []
    fronts = {s["a"] for s in served}       # the chain's own front rooms (a corner's neighbour on the next run too): the toe on their sides' line
    for k, run in enumerate(runs_of(served)):
        rids = sorted({s["a"] for s in run})
        floors = [float(rooms[r]["floor"]) for r in rids if rooms[r].get("floor") is not None]
        top = max(floors) if floors else 0.0
        h = cell_hash(run[0]["p"][0], run[0]["p"][1])
        mapped = all(s["b"] for s in run)
        rec = {"id": "coarse:%s:%s:%d" % (kind, cid, k), "rooms": rids, "toward": TOWARD[run[0]["side"]],
               "cells": 0.75 if mapped else float(max(1, behind["reach"])), "grade": 0.5, "coarse": kind,
               "reason": "FEAT.67 P1.2: a %s over a chain of %d closed sides" % (kind, len(run))}
        pos_a = {}
        for i, sg in enumerate(run):
            pos_a.setdefault(sg["a"], i)
        # the crest follows the run: each room's own floor plus a rise that wanders along the run (never one flat value)
        p0, p1 = run[0]["p"]
        pos = pos_a
        factor = 0.4 if mapped and kind == "ridge" else 1.0
        edge = kind == "escarpment" and behind.get("edge") and not mapped
        border = kind == "ridge" and behind.get("edge") and not mapped      # the zone's border hill: raised, rising from the side
        if kind == "escarpment":
            factor = 0.5 + 0.5 * h
            rec["grade"] = 1.0
        if edge:
            rec["edge"], rec["crest_at"] = True, EDGE_CREST_AT
        if border:
            rec["border"], rec["crest_at"], factor = True, EDGE_HILL_CREST_AT, 1.0
        crests = {}
        for rid in rids:
            f = rooms[rid].get("floor")
            f = float(f) if f is not None else (sum(floors) / len(floors) if floors else 0.0)
            rise = EDGE_RISE[0] + (EDGE_RISE[1] - EDGE_RISE[0]) * cell_hash(p0, p1, pos[rid] + 77) if edge else rise_at(p0, p1, pos[rid], factor)
            crests[rid] = round(f + min(RAISE[1], max(rise, EDGE_HILL_RISE) if border else rise), 1)
        rec["crests"] = crests
        if kind == "ridge" and not mapped:
            rec["proms"] = {rid: PROMINENCE for rid in rids}
        rec["crest"] = max(crests.values())
        # a strip never runs on over a mapped room: each room's strip is as long as the free land across ITS side (the chain's reach is the median)
        if not mapped:
            rec["lengths"] = {rid: float(min(rec["cells"], max(1, depth_free(world, rooms[rid], run[0]["side"])[0]))) for rid in rids}
        # the line wanders across the side by a smooth offset, 0 at the run's ends (surface_features.ridge_areas() moves the strip's end by it)
        length = rec["cells"] * 16.0
        rec["wander"] = {rid: round(clamp_wander(wander_at(run[0]["p"][0], run[0]["p"][1], pos_a[rid], len(run)), length), 2) for rid in rids}
        rec["avoid"], rec["caps"] = {}, {}
        for rid in rids:
            rec["avoid"][rid], rec["caps"][rid] = clear_of(world, rid, rec["cells"], SKIRT if mapped else TOE_SKIRT, fronts)
        out.append(rec)
    return out


# =================================================================================================================================
# Masses (ForestBand's rule moved to the bake, D16)
# =================================================================================================================================
def band_cells(world):
    """ForestBand.light_all(): every seed room (forest and brush of a region with a `filler` block, not indoors) raises a band of cells round it,
    within the block's `band`, on open cells, when the vote holds (no voting room strictly nearer than the seed). {cell: [d, region, z, seed]}."""
    rooms = world["rooms"]
    seeds, voters = {}, set()
    for rid, r in rooms.items():
        spec = world["filler"].get(r.get("region", ""))
        cell = (r["x"], r["y"])
        if spec and r.get("terrain") in spec.get("seeds", FOREST_TERRAINS) and rid not in world["indoor"]:
            seeds.setdefault(cell, [r["region"], r["z"]])
        elif r.get("terrain") in VOTERS and rid not in world["indoor"]:
            voters.add(cell)
    for cell in seeds:
        voters.discard(cell)
    nearest = {}
    for seed, (region, z) in seeds.items():
        reach = min(int(world["filler"][region].get("band", FILLER_BAND)), REACH_MOST)
        for dy in range(-reach, reach + 1):
            for dx in range(-reach, reach + 1):
                cell = (seed[0] + dx, seed[1] + dy)
                if cell in seeds or cell in voters:
                    continue
                d = max(abs(dx), abs(dy))
                was = nearest.get(cell)
                if was is None or (d, region, seed[1], seed[0]) < (was[0], was[1], was[3][1], was[3][0]):
                    nearest[cell] = [d, region, z, seed]
    out = {}
    for cell, (d, region, z, seed) in nearest.items():
        if d < 1 or not is_free(world, cell):
            continue
        if any(max(abs(dx), abs(dy)) == r and (cell[0] + dx, cell[1] + dy) in voters
               for r in range(1, d) for dy in range(-r, r + 1) for dx in range(-r, r + 1)):
            continue
        out[cell] = {"kind": "forest", "d": d, "region": region, "z": z, "seed": list(seed), "by": "band"}
    return out


def mass_cells(world, bodies, chains, segs):
    """The cells of the forest and marsh bodies: for each served edge, the free cells across it up to the body's reach, density falling with the
    distance (the filler's default `keep` curve)."""
    keep = [1.0, 0.9, 0.7, 0.4, 0.2]
    by_key = {s["key"]: s for s in segs}
    out = {}
    for body in bodies:
        if body["kind"] not in MASS_BODIES:
            continue
        for key in body["edges"]:
            s = by_key[key]
            ra = world["rooms"][s["a"]]
            dx, dy = SIDES[s["side"]]
            for k in range(1, body["reach"] + 1):
                cell = (ra["x"] + dx * k, ra["y"] + dy * k)
                if not is_free(world, cell):
                    break
                cur = out.get(cell)
                if cur is None or k < cur["d"]:
                    out[cell] = {"kind": body["kind"], "d": k, "region": ra.get("region", ""), "z": ra["z"], "seed": [ra["x"], ra["y"]],
                                 "by": body["id"], "keep": keep[min(k, len(keep)) - 1]}
    return out


def merge_masses(band, chain_cells):
    """One cell, one mass: a chain's body wins over the band (it closes a chain); the band's cell nearer its seed keeps the lower distance."""
    merged = dict(band)
    merged.update(chain_cells)
    rows = []
    for (x, y), m in sorted(merged.items()):
        rows.append([x, y, m["z"], m["kind"], m["d"], m.get("keep", 1.0), m["region"], m["by"]])
    return rows


# =================================================================================================================================
# Outputs
# =================================================================================================================================
def apply_marks(edges, result):
    """`coarse` on every edge a body closes (its body id); `coarse_why` on an edge handed to the fine pass. Returns the number marked."""
    n = 0
    for e in edges:
        if e.get("kind") != "closed":
            continue
        if e["key"] in result["coarse"]:
            e["coarse"] = result["coarse"][e["key"]]
            n += 1
        elif e["key"] in result["handed"]:
            e["coarse"] = ""
            e["coarse_why"] = result["handed"][e["key"]]
    return n


def unmark_off_land(edges, on_land):
    """Drop the coarse marks of the edges with a face off the land (`on_land`: room ids): side_compose reads such an edge as local_space, and
    no side of it is the bake's. Returns the number unmarked."""
    n = 0
    for e in edges:
        if any(e.get(k) and str(e[k]) not in on_land for k in ("a", "b")) and ("coarse" in e or "coarse_why" in e):
            e.pop("coarse", None)
            e.pop("coarse_why", None)
            n += 1
    return n


def unmark_walls_without_city(edges, rooms):
    """Drop the town_wall mark of the edges of a chain none of whose edges left on the land has a CITY room (`rooms`: load_world()'s). A chain is
    chosen with the rooms of an instance at their MMapper cells (extras()), so the halls' city rooms made a wall of the one land side they
    share a line with: the palisade on 86 S beside the Blue Mountains gate (MAPEDIT.330). Returns the number unmarked."""
    chains = defaultdict(list)
    for e in edges:
        if str(e.get("coarse") or "").startswith("town_wall:"):
            chains[e["coarse"]].append(e)
    n = 0
    for chain in chains.values():
        if any((rooms.get(str(e.get(k) or "")) or {}).get("terrain") == "CITY" for e in chain for k in ("a", "b")):
            continue
        for e in chain:
            e.pop("coarse", None)
            e.pop("coarse_why", None)
            n += 1
    return n


def report_text(result, edges=None):
    """Chains by body kind, with the edges each serves and why the others were handed on."""
    lines = ["coarse bodies (borders design §3, P1.2)", ""]
    by_kind = defaultdict(lambda: [0, 0, 0])
    for r in result["chains"]:
        row = by_kind[r["kind"]]
        row[0] += 1
        row[1] += r["edges"]
        row[2] += r.get("served", 0)
    lines.append("%-12s %7s %9s %9s" % ("body", "chains", "edges", "served"))
    for kind in sorted(by_kind, key=lambda k: -by_kind[k][1]):
        c, e, sv = by_kind[kind]
        lines.append("%-12s %7d %9d %9d" % (kind, c, e, sv))
    lines += ["", "by shape:"]
    shape = Counter(r["shape"] for r in result["chains"])
    for k, v in shape.most_common():
        lines.append("  %-10s %6d chains" % (k, v))
    lines += ["", "edges handed to the fine pass, by reason:"]
    for k, v in Counter(result["handed"].values()).most_common():
        lines.append("  %-34s %6d" % (k, v))
    lines += ["", "edges closed by a body: %d; handed on: %d" % (len(result["coarse"]), len(result["handed"])),
              "land records (ridge, escarpment): %d" % len(result["ridges"]),
              "mass cells: %d (%s)" % (len(result["masses"]), ", ".join("%s %d" % kv for kv in Counter(m[3] for m in result["masses"]).most_common()))]
    if edges is not None:
        closed = sum(1 for e in edges if e.get("kind") == "closed")
        lines.append("closed edges in the table: %d; not in any chain of the world's land (local spaces): %d"
                     % (closed, closed - len(result["coarse"]) - len(result["handed"])))
    return "\n".join(lines) + "\n"


# =================================================================================================================================
# The bake's reader (real inputs)
# =================================================================================================================================
def load_world(map_path, floors, overlays_dir, drawn=None, land_dir=None):
    """The world of the pass from the bake's own files: the MMapper map (cells, terrain, text), `floors` (room id -> floor, and so which rooms
    stand on the world's land: bake/inputs/spaces.py land_floors()), regions.json (region by area, filler, biome), the hand's rooms (land_hand ridges,
    massifs) and the landmarks. `drawn`: the edge bake's `world` (FrameGeometry.world_moved(): the world's rooms the game draws off their MMapper
    cell); such a room stands where it is drawn (drawn_at())."""
    from bake.shared import mapxml
    from bake.inputs import room_reading as rr
    from bake.inputs import sky as room_sky
    skies = room_sky.stamp(rr.load(map_path))       # each room's sky (bake/inputs/sky.py), as the rooms below carry it
    floors = {str(rid): float(f) for rid, f in floors.items()}
    with open(os.path.join(overlays_dir, "regions.json"), encoding="utf-8") as handle:
        regions = json.load(handle)
    area_region = {name: v.get("region", "") for name, v in regions.get("areas", {}).items()}
    filler = {name: v["filler"] for name, v in regions.get("regions", {}).items() if isinstance(v.get("filler"), dict)}
    biomes = {name: v.get("biome", "") for name, v in regions.get("regions", {}).items()}
    rooms = {}
    for m in mapxml.rooms_of(map_path):
        if m.id in floors:
            rooms[m.id] = {"x": m.x, "y": m.y, "z": m.z, "terrain": m.terrain, "name": m.name, "region": area_region.get(m.area, ""),
                           "floor": floors[m.id], "text": m.desc, "sky": room_sky.of_room(skies.get(int(m.id), {})),
                           "deathtrap": "DEATHTRAP" in m.loadflags}      # never drawn (MapLayout.deathtrap()): no floor under it (side_frames.flat_ground())
    for rid, row in (drawn or {}).items():
        if rid in rooms:
            drawn_at(rooms[rid], row)

    from bake.inputs import hand_layers
    hand = set()
    for ridge in hand_layers.read("land").get("ridges") or []:
        hand.update(str(r) for r in ridge.get("rooms", ()))
    for massif in massif_rooms(overlays_dir):
        hand.add(massif)
    landmarks = [{"id": lm["id"], "rooms": [str(r) for r in lm.get("rooms", ())], "kind": lm.get("kind", ""),
                  "agrees": {"ridge": ("ridge", "escarpment"), "settlement": ("town_wall",)}.get(lm.get("kind", ""), ())}
                 for lm in hand_layers.read("landmarks").get("landmarks") or []]
    world = make_world(rooms, filler=filler, hand_rooms=hand, landmarks=landmarks, regions=biomes)
    world["desolation"] = desolation.states(desolation.record(map_path)[0])
    # hill land: the members of land_compile's hill objects (bake/land/landform_field.py; the bake compiles them into its folder `land_dir`)
    world["hill"] = landform_field.hill_rooms(landform_field.load(land_dir or landform_field.WORLD)) & set(rooms)
    # the marshes (bake/marsh.py marsh_rooms(), the one marsh rule): reeds and pools close their sides, not rock (FIX.547)
    from bake import marsh
    world["marsh"] = marsh.marsh_rooms({rid: {"terrain": r["terrain"], "name": r["name"], "desc": r.get("text") or "", "x": r["x"], "y": r["y"],
                                              "z": r["z"]} for rid, r in rooms.items()}) & set(rooms)
    return world


FULL = 0.999                # a rectangle this wide and deep is a cell's full size (bake/side_frames.py FULL)


def drawn_at(room, row):
    """Stands `room` where the game draws it in the world's frame (FIX.411): `row` [west, south, width, height, storey(, scale)] in cells, a cell c
    spanning [c - 0.5, c + 0.5), as FrameGeometry writes it; its cell (x, y) the lattice cell under its rectangle's middle, `rect` on side_compose's
    lattice (corners_of()), `z` its storey. A room drawn smaller than its cell (FEAT.210) has its own rectangle too, and `scale`, what its contents
    are drawn at (MapLayout.scale_of(); a table before FEAT.210 lacks it: the square root of its area): its sides are laid on its rectangle, at it
    (bake/side_small.py)."""
    w, s = float(row[0]) + 0.5, float(row[1]) + 0.5
    rect = (w, s, w + float(row[2]), s + float(row[3]))
    room.update(x=int(math.floor((rect[0] + rect[2]) / 2.0)), y=int(math.floor((rect[1] + rect[3]) / 2.0)), z=int(row[4]), rect=rect)
    scale = float(row[5]) if len(row) > 5 else min(1.0, math.sqrt(float(row[2]) * float(row[3])))
    if float(row[2]) < FULL or float(row[3]) < FULL or scale < FULL:
        room["scale"] = min(scale, 1.0)
    return room


def massif_rooms(overlays_dir):
    """The rooms of data/overlays/massifs.json (the massifs tool's overlay, not a hand layer of hand_layers)."""
    path = os.path.join(overlays_dir, "massifs.json")
    if not os.path.exists(path):
        return []
    with open(path, encoding="utf-8") as handle:
        return [str(r) for m in json.load(handle).get("massifs") or [] for r in m.get("rooms", ())]


def extras(map_path, edges_path, floors, overlays_dir, out_dir):
    """The bake's call (world_bake.fine_field_stage): the pass over the edges table at `edges_path` on the solve's floors. Writes masses.json and the
    table with its `coarse` marks (edges.json.gz) into `out_dir`; returns (ridge records for land_extras, the report text). FIX.397: an edge with a
    face off the world's land (bake/inputs/spaces.py land_floors(), by the table's own `frames`) keeps no mark (the side passes leave it to its frame),
    while the bodies and ridges stay planned on all of `floors`: a room of an instance still holds the land at its cell (avoid, caps), as before
    the fix (pits verify)."""
    from bake.inputs.spaces import land_floors
    world = load_world(map_path, floors, overlays_dir, land_dir=out_dir)
    table = read_edges(edges_path)
    from bake.sockets import gem_fronts
    gem_fronts.apply(table["edges"], gem_fronts.hand_fronts(map_path))      # MAPEDIT.1089: a way into a gem-fronted space keeps no doorway or portal piece
    result = plan(world, table["edges"])
    apply_marks(table["edges"], result)
    unmark_off_land(table["edges"], set(land_floors(floors, table.get("frames"))))
    unmark_walls_without_city(table["edges"], world["rooms"])
    os.makedirs(out_dir, exist_ok=True)
    with open(os.path.join(out_dir, "masses.json"), "w", encoding="utf-8") as handle:
        json.dump({"schema": 1, "columns": MASS_COLUMNS, "cells": result["masses"]}, handle, separators=(",", ":"))
    write_marked(table, os.path.join(out_dir, "edges.json.gz"))
    return result["ridges"], report_text(result, table["edges"])


def write_marked(table, path):
    """The marked edge table (the edge step's table with the coarse marks): the one writer of that file (extras(), carry();
    tests/test_transform_edges.py forbids any other). Never through a link (a preview's links point into data/world)."""
    if os.path.islink(path):
        os.unlink(path)
    temporary = path + ".part"
    with open(temporary, "wb") as raw, gzip.GzipFile(filename=path, mode="wb", fileobj=raw, mtime=0) as handle:   # the header names `path`
        handle.write(json.dumps(table, separators=(",", ":"), sort_keys=True).encode("utf-8"))
    os.replace(temporary, path)


MARKS = ("coarse", "coarse_why")


def carry_marks(base_edges, edges):
    """The base's coarse marks on every closed record of `edges` whose key the base has closed (a preview that does not bake the land
    keeps the shipped land and its bodies; a new closed edge has none: the side pass composes it fine). Returns the number marked."""
    marks = {record["key"]: {k: record[k] for k in MARKS if k in record} for record in base_edges
             if record.get("kind") == "closed" and any(k in record for k in MARKS)}
    n = 0
    for record in edges:
        for k in MARKS:
            record.pop(k, None)
        if record.get("kind") == "closed" and record.get("key") in marks:
            record.update(marks[record["key"]])
            n += 1
    return n


def carry(argv):
    """`carry BASE TABLE OUT`: the marks of the marked table BASE (data/world/edges.json.gz) carried onto the edge step's TABLE, written
    to OUT (tools/preview_bake.sh: an edge step without a land bake). Exit 0 written, 2 usage or an unreadable file."""
    if len(argv) != 3:
        print("usage: python3 -m bake.coarse_bodies carry BASE.json.gz TABLE.json.gz OUT.json.gz", file=sys.stderr)
        return 2
    base_path, table_path, out = argv
    try:
        with gzip.open(base_path, "rt", encoding="utf-8") as handle:
            base = json.load(handle)
        with gzip.open(table_path, "rt", encoding="utf-8") as handle:
            table = json.load(handle)
    except (OSError, ValueError) as error:
        print("coarse_bodies carry: %s" % error, file=sys.stderr)
        return 2
    n = carry_marks(base["edges"], table["edges"])
    write_marked(table, out)
    print("coarse_bodies carry: the coarse marks of %d closed edges carried from %s into %s" % (n, base_path, out))
    return 0


def read_edges(path):
    """The edge file at `path` (data/world/edges.json.gz), its wall kits' table kept where the bake reads it (side_kits.use(): TABLE). The one
    loader of the edge file, so every stage that reads it has the table it was baked with: side_compose's plan (side_kits.record()'s ruined
    kit) read it empty while only the side stage kept it (w7a, FIX.793)."""
    with gzip.open(path, "rt", encoding="utf-8") as handle:
        doc = json.load(handle)
    from bake import side_kits         # (here: side_kits imports this module)
    side_kits.use(doc)
    return doc


def main(argv=None):
    import argparse
    argv = sys.argv[1:] if argv is None else argv
    if argv[:1] == ["carry"]:
        return carry(argv[1:])
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    parser = argparse.ArgumentParser(description="the coarse pass over data/world/edges.json.gz: a report (and, with --masses, masses.json)")
    parser.add_argument("--map", required=True)
    parser.add_argument("--edges", default=os.path.join(here, "data", "world", "edges.json.gz"))
    parser.add_argument("--heights", default=os.path.join(here, "data", "world", "heights.json"))
    parser.add_argument("--overlays", default=os.path.join(here, "data", "overlays"))
    parser.add_argument("--report", default=None)
    parser.add_argument("--masses", default=None)
    args = parser.parse_args(argv)
    with open(args.heights, encoding="utf-8") as handle:
        floors = {rid: r["floor"] for rid, r in json.load(handle)["rooms"].items()}
    world = load_world(args.map, floors, args.overlays)
    table = read_edges(args.edges)
    result = plan(world, table["edges"])
    text = report_text(result, table["edges"])
    print(text)
    if args.report:
        with open(args.report, "w", encoding="utf-8") as handle:
            handle.write(text)
    if args.masses:
        with open(args.masses, "w", encoding="utf-8") as handle:
            json.dump({"schema": 1, "columns": MASS_COLUMNS, "cells": result["masses"]}, handle,
                      separators=(",", ":"))
    return 0


def coarse_plan(map_path, edges_path, floors, overlays_dir, out_dir):
    """extras() (world_bake.fine_field_stage), kept: masses.json and the marked edges.json.gz written into `out_dir`, (ridge
    records, report) returned. Stage 2 plans on stage 1's floors: read back."""
    return call_cache.kept("coarse_bodies", ("bake.coarse_bodies", "bake.inputs.spaces", "bake.land.landform_field", "bake.desolation"), [floors],
                           [map_path, edges_path] + call_cache.files_under(overlays_dir) + landform_field.land_files(out_dir) + desolation.input_files(map_path),
                           [os.path.join(out_dir, "masses.json"), os.path.join(out_dir, "edges.json.gz")],
                           lambda: extras(map_path, edges_path, floors, overlays_dir, out_dir),
                           call_cache.roots(map_path, edges_path, overlays_dir, out_dir))


if __name__ == "__main__":
    raise SystemExit(main())
