"""The water of the solved surface (render step R4, storage/height-field/design/render.md section 4): the rivers as one shape each, the lakes
as flat bodies, the bed under them, the banks that hold them and the steps between their reaches. Run by tools/surface_bake.py's build() on
the final fine grid (float32, after finish_rivers() and drain_flows()), in place; numpy only. height/bake4 (2026-10-18, the user's "Go on"
on the coordinator's plan: "rivers as one shape", review 2026-10-18 points 1, 14, 16).

  river   a river's rooms (rooms of water side by side that are no lake) are joined by ONE line through their middles in the order they
          lie (a smooth curve: Hermite pieces with Catmull-Rom tangents where a room has two neighbours on it, each middle a little off
          its room's centre across the line), the hand courses (rivers_hand.json) and the rivers under the bridges over a gorge their own
          lines. The water is everything within a half width of the line (by the river's kind, about 0.5 to 0.7 of a cell wide), its
          banks wandered by noise: no room rects, no link strips. Its level falls along the line: each room (or rooms side by side within
          SAME_LEVEL) at its floor round its middle (NODE_HOLD), gentle rapids (steps of about RAPID_STEP) between, one fall where the
          drop is too big for rapids there. Each stretch at one level is a reach; reaches side by side at one level are one.
  lake    the lake rooms side by side (the hand's lakes, 2x2 blocks of water, a room of water alone: a pond) are one flat body at their
          lowest floor: their rects' union blurred and cut at a wandering inset (LAKE_INSET + LAKE_INSET_NOISE), so no square and no
          stepped edge; a block whose floors spread more than LAKE_SPREAD and whose words name no lake is a river's rooms.
  dock    a dock or pier beside the water (by its words): its footprint is the water of the highest reach beside it, the land under it
          the shore and the bed; its deck (water.json `decks`, the game's floor of the room) stands DOCK_OVER over the water; the land under it is the planes
          stage's to let down (bake/water_verdict.decks(): water under the dock but its last units at the land).
  bed     the land under the water is let down to level - depth, the depth growing from SHORE_LEAST at the shore (the signed distance
          to it, so the land meets the water on a curve, never on the lattice's line) to BED_MOST by kind; where reaches meet, the bed
          runs on at the lower one's.
  banks   the land just outside rises from the level along the same signed distance, where free (no other room's plate, no walked
          corridor of a land room; a bridge's deck and a dock's footprint are free: the river runs under the deck), at most LEVEE_MOST;
          where it cannot be held the water is taken back (never off the line's middle).
  open    a side that opens on the sea or open water (D3: sea_sides_hand.json open_sea, land_hand.json open_water_sides; the surface's
          C.open_sides_of) has no shore and no bank: the room's water runs from its middle out over the side, a wandering OPEN_REACH
          past it, and no bank rises within OPEN_APRON of it (bake/open_sides.py; the Gulf of Lhun's strip of land, the user 2026-10-24).
  sea     a reach holding a room of the sea (sea_sides_hand.json open_sea) stands at the sea's level, and so does the water joined to it that
          lies under it (a tidal river); its open sides' water runs SEA_REACH past them and the land beside it stands over the sea
          (sea_reaches(), sea_shore_floors(); River Lhun 104394's earth bank, FIX.271). water.json marks it `sea`: drawn as the sea.
  steps   between two reaches side by side whose levels differ: the upper reach's points along it (its lip), the drop and the kind:
          "foam" under CASCADE_LEAST, "cascade" up to FALL_LEAST, "fall" over it.

Outputs (written by world_bake.write_water()): water.bin, deflated int32 runs [row, first column, length, reach] of every row's
water points (reach >= 1; 0 is dry), and water.json (reaches with level, rooms, course, kind, flow; steps; rooms -> reach; decks; the
checks)."""
from __future__ import annotations

import collections
import json
import math
import os
import re

import numpy as np

from bake import land_codecs, marsh
from bake import surface_bake as S
from bake.mountain import value_noise as mountain_noise
from bake import dock_water, fall_beds, sea_cliffs, valleys, water_verdict, water_ends
from bake import open_sides as OS
from bake.common import WATER_TERRAINS, UnionFind, f16, f16_down, f16_up  # noqa: F401
from bake.water_falls import HAND_FALL, HAND_RISE, fall_pairs, hand_fall_levels  # noqa: F401  (FEAT.137 P3: the falls' rule)
from bake.grid import east_cells, north_cells, shift, side_touch
from bake import water_model  # noqa: E402
from bake.water_grid import N4, N8, _box, _depth_in, _dilate  # noqa: E402,F401
from bake.water_joins import FALL_NAMES, real_fall, water_links  # noqa: F401
from bake.water_pieces import WindowInputs, decode_window, encode_window, reach_record, window_key  # noqa: E402
from bake.water_model import CASCADE_LEAST, FALL_CURTAIN, FALL_LEAST, is_fall, step_kind  # noqa: F401

FINE = S.FINE
UNIT = S.UNIT
## A river's rooms side by side whose floors all lie this close are one reach, at the lowest of them, never a floor the hand holds this far under.
SAME_LEVEL, HELD_SHORT = 0.3, 0.02
## FEAT.517 trial (the user on holding a reach's outcome: "I don't know, really. We shall just try"): a dead band of THRESHOLD +
## DEVIATION_MARGIN (bake/solver.py) round each level rule's limit (SAME_LEVEL, HELD_SHORT, LAKE_SPREAD, BANK_UNDER, BANK_DROP_MOST, the
## sea's level); inside it a fixed rule decides, the same in every run (no history): "key" the lowest room id of the rule's rooms (even:
## the rule holds, odd: it does not), "under" the rule holds. Off (None, today's rules) unless MUME_WATER_DEAD_BAND names a mode.
DEAD_BAND = os.environ.get("MUME_WATER_DEAD_BAND") or None


def _at_most(value, limit, rooms=()):
    """value <= limit, but within the dead band of the limit (DEAD_BAND) the band's fixed rule decides."""
    if DEAD_BAND:
        from bake.solver import DEVIATION_MARGIN, THRESHOLD
        if abs(value - limit) <= THRESHOLD + DEVIATION_MARGIN:
            if DEAD_BAND == "under":
                return True
            if DEAD_BAND == "key":
                return (min(int(r) for r in rooms) % 2 == 0) if rooms else True
            raise ValueError("MUME_WATER_DEAD_BAND: 'key' or 'under', not %r" % DEAD_BAND)
    return value <= limit
## A hand course's water over its bed, the least fall that starts a new stretch, the shortest stretch: bake/water_courses.py.
from bake.water_courses import COURSE_DEPTH, DROP_SPAN, REACH_MIN, STEP_Q, TREAD_MIN, absorb_treads, across_ground, course_stretches, step_rivers  # noqa: E402,F401
## A river's half width (units) by kind (a cell is 16 units: about 0.5 to 0.65 of it wide, swelling by a fifth either way): a room of water
## whose name says river, any other room of water, a stream's (its name), rapids', shallows'. The shore stays off the cell's line.
BIG_RIVER_HALF = 5.2
RIVER_HALF = 4.8
STREAM_HALF = 4.0
RAPIDS_HALF = 4.4
SHALLOW_HALF = 4.0
RIVER_WORDS = re.compile(r"\b(rivers?|anduin|silverlode|celebrant|baranduin|brandywine|gwathl[oó]|greyflood|bruinen|loudwater|hoarwell|mitheithel|isen|entwash|lhun|lune)\b", re.I)
STREAM_WORDS = re.compile(r"\b(streams?|brooks?|creeks?|trickles?|rivulets?|becks?|rills?)\b", re.I)
## How far (units) a room's middle on the line stands off its room's centre across the line, the samples' spacing along it (points).
MEANDER = 1.0
SAMPLE = 0.5
## The line's sway (units) across itself between the middles, by a noise along the map (wavelength about SWAY_SCALE points): a river
## through a straight row of rooms is no straight channel.
SWAY = 3.0
SWAY_SCALE = 13.0
## A hand course's half width (units): a canyon's own half width plus CANYON_EDGE, else COURSE_HALF.
COURSE_HALF = 2.6
CANYON_EDGE = 0.3
## Lakes: a block of water rooms whose floors spread more than this is a river's rooms unless its words name a lake.
LAKE_SPREAD = 4.0
LAKE_NAMES = re.compile(r"\b(lakes?|meres?|mirrormere|pools?|ponds?|tarns?|lochs?|lagoons?)\b", re.I)
## A lake's shore: inset from its rooms' outer sides (units) at the least and the noise on top; the blur's box radius (points, three passes).
LAKE_INSET = 1.5
LAKE_INSET_NOISE = 4.5
LAKE_BLUR = 3
## The banks' wander (units, two scales) and the points' warp before the nearest sample is found (points).
BANK_NOISE0 = 2.2
BANK_NOISE = 2.2
BANK_NOISE2 = 1.2
BANK_NOISE3 = 0.9
WARP = 1.0
## Levels along a line: the stand area round a room's middle at its floor (units), rapids' step, their most, their least spacing (units).
NODE_HOLD = 4.0
RAPID_STEP = 0.25
RAPID_MOST = 0.35
RAPID_SPACING = 2.5
## Where a river's line runs between two rooms at different levels along their walked corridor, its levels follow the corridor's profile in
## steps of at most WALK_STEP (cascades: the swimmer's way is the walk's, no cliff in it); a fall only where the hand or a room's name says so.
WALK_STEP = 0.5
## A walked corridor's point is the water's only where the water's level there lies within WALK_WET of the corridor's profile: carving never
## cuts under a walk (the walked cliffs of bake4 at the lakes' shores), and no bank is raised on a walk (its fins).
WALK_WET = 0.35
## ... and on a way between two rooms of water (swum: the river's own way) within WALK_SWIM: its levels follow the walk already, the line
## beside the corridor reads them a little up or down the stream.
WALK_SWIM = 1.2
## The share of a line's half width round it that is always water (no plate or corridor of land takes it, no drop takes it back).
CORE_SHARE = 0.5
## The dry bank (points) beside a walked corridor of the land: CORRIDOR_BANK at the least, up to CORRIDOR_BANK_MOST by a noise (the
## user, 2026-10-18 at 8199: "The trail also almost breaks down in the water"; a bank of a couple of units, its edge wandering).
CORRIDOR_BANK = 1.0
CORRIDOR_BANK_MOST = 2.5
## How far (points) the water may run into another room's plate from its rim, by a noise between PLATE_GIVE_LEAST and PLATE_GIVE_MOST:
## a plate stops at its cell's line, and the water held off it there would run on the line.
PLATE_GIVE_LEAST = 0.6
PLATE_GIVE_MOST = 2.6
## ... but never its stand: the points within STAND_KEEP (points) of its middle.
STAND_KEEP = 2.0
## Shaping: a line's point outside every room of water on land this far over its level is dry; a bank is raised at most LEVEE_MOST.
SHAPE_OVER = 1.5
## ... and in a room's own rect, where the land rises more than SHAPE_OVER_LEAST to SHAPE_OVER (by a noise) over the level: the water
## stops on the land's contour, not on the rect's line.
SHAPE_OVER_LEAST = 0.5
## ... more by SHAPE_CARVE a unit inside the shape's edge, up to SHAPE_CARVE_MOST: deep in its shape the water carves the land's little
## steps (a slope on the cell's line), so its shore is the shape's.
SHAPE_CARVE = 1.0
SHAPE_CARVE_MOST = 2.5
LEVEE_MOST = 1.0
## How far (units) the points beside a cell's line stand out of the water's shape (its edge off the line).
LINE_PUSH = 0.9
## The bed: BED_EDGE (over BED_LEAST, R8's depth) under the level from the shore to SHORE_BAND units in, then BED_SLOPE a unit to BED_MOST by kind.
SHORE_LEAST = 0.04
SHORE_BAND = 1.5
BED_EDGE = 0.34
BED_LEAST = water_verdict.SHEET_BED       # the one number: the verdict's rule R8 and this bake's bed are the same
BED_SLOPE = 0.22
BED_REACH = 7
BED_MOST = {"river": 1.2, "lake": 2.2, "shallow": 0.35, "course": 1.0}
## The bank's rise a unit off the shore, and how far out (units) it is shaped.
SHORE_K = 0.2
BANK_BAND = 3.0
## How far the shore band's land may move to lie on the signed distance's profile (units).
SHORE_SET = 1.0
## How far over its level the land at a region's edge stands at the least (the checks).
BANK_OVER = 0.12
## A CLOSED side of a room of water (no exit by it, no water room, bridge or dock across it, not an open side, not the sea's: water_verdict.closed_sides()):
## the land holds the water there with a bank about a storey over its level (MAPEDIT.111/113/117, the coordinator, 2026-10-26: water stood
## over the land beside it, ending square on the lattice, or met it on a bank so low a closed side read as walkable). The pass is
## closed_side_banks(), over the final grid after the planes-and-faces tiles (which lay the water's last shape, their carve_and_fill():
## the whole plate of a room of water is water there, to the cell's line): the room's water is taken back off the side by a wandering
## CLOSED_INSET_LEAST + CLOSED_INSET_NOISE units (never the line's middle, never a room's middle disc), then the land rises from the new
## shore over CLOSED_RUN units to water_verdict.CLOSED_BANK over the water, stays there out to
## CLOSED_FLAT units past the side and falls back to the land's own ground over CLOSED_FALL more; inside another room's rect (the room across the side
## excepted: the plane solve holds it CLOSED_BANK over the water already) or a stand it is not touched.
## The bank stands the whole side and fades out past its ends over CLOSED_TAPER units where the river runs on through (so CLOSED_SHARE of the
## side holds it), over CLOSED_ROUND at an end joined to a closed side of its own room or of the room along.
CLOSED_INSET_LEAST = 2.0
CLOSED_INSET_NOISE = 3.0
CLOSED_RUN = 3.0
CLOSED_FLAT = 2.0
CLOSED_FALL = 10.0
CLOSED_TAPER = 3.0
CLOSED_ROUND = 6.0
CLOSED_CUT_OUT, CLOSED_CUT_TAPER, CLOSED_CREST = 8.0, 6.0, 0.5     # (the cut fades in over CLOSED_CUT_TAPER from an end not joined: no step on a corner; the crest wanders CLOSED_CREST of CLOSED_BANK over it: no flat table)
## ... the points beside the water stand at least CLOSED_LIP over it, wherever the zone reaches (the bank fading out at a side's end).
CLOSED_LIP = 0.2
## ... and no bank or lip is raised past the side over land more than DROP_MOST under the water beside it (water_verdict.DROP_MOST; the plates across 7013
## stood 2.2 under); inside the side, in the room's own cell, it is raised however deep (8197, 119089, 119090: a cliff down past the side).
CLOSED_LIP_REACH = 3.0          # points off the water (the probe's window: land two points off lower than the water beside it)
## The line's middle (units either side of the line through the rooms' middles) and a room's middle disc (units) the pass never dries
## and never raises: the room's floor is read there (height_invariants: a room of water reads its drawn floor at its middle; 26d raised
## the dry middles of 56 rooms, 13153 Riverbed of a Tributary 4.4 over its water). The bank rises from them as from the water's shore.
CLOSED_HOLD_LINE = 2.0
CLOSED_HOLD_DISC = 4.0
## Steps: under CASCADE_LEAST only foam, a cascade sheet to FALL_LEAST, a waterfall over; a step across its way FALL_CURTAIN or more is a
## real fall (a curtain, the sheet parted) named or not: water_model.FALL_CURTAIN (MAPEDIT.108). The numbers and the kind are
## bake/water_model.py's (BAKE.3 step 2b).
## The float16 grid's step for heights up to 256 (what the checks allow).
F16_STEP = 0.125
## How far past a room's rect a course's end may stop and still be that room's (cells).
END_REACH = 1.0
WIN = 160
MARGIN = 12
## A dict to keep the windows' protected points in (the trials' inspectors), else None.
DEBUG = None
## Docks and piers (by their words) beside a room of water: the deck over the water, the land under the deck is water_verdict.decks()'s (the planes stage).
## The deck DOCK_OVER over the water: the planks and a margin (land_codecs.DECK_OVER_WATER); the game stands the room there (GroundHeight.baked_floor()).
DOCK_OVER = land_codecs.DECK_OVER_WATER
## The checks: a shore crossing this close (points) to a cell's line, over this many rows or columns, is an edge on the line; a shore this
## straight (points off a line fitted through STRAIGHT_N crossings) is a straight edge; a plank this close (units) to the land under it.
LINE_NEAR = 0.2
LINE_RUN = 4
STRAIGHT_N = 5
STRAIGHT_OFF = 0.06
PLANK_CLEAR = 0.1


## (water_verdict.BRIDGE_GAP and WATER_GAP: a room of water this far off a bridge's side lies beside it; rooms of water joined by a way this far apart are one water: water_links(), the planes stage's channel, planes_faces.carve_and_fill().)


def _hash01(*values):
    h = 2166136261
    for v in values:
        for ch in str(v):
            h = ((h ^ ord(ch)) * 16777619) & 0xFFFFFFFF
    return (h & 0xFFFFFF) / float(0xFFFFFF)


def water_rooms(C):
    """The plated rooms of water on the grid: {id: room}, with the plate's level."""
    out = {}
    for rid, r in C.rooms.items():
        p = C.plate_by_id.get(rid)
        # a marsh (its name says swamp, bog, fen ...) is ground paint, not a sheet (the user's rule, 2026-10-18: 114495's swamp)
        if marsh.is_marshy(r):
            continue
        if r["terrain"] in WATER_TERRAINS and not r["realised"] and p is not None and p.get("kind", "blob") == "blob":
            out[rid] = r
    return out


def _room_kind_half(r):
    """A river room's half width (units) by its kind: a stream or a shallows narrower than a river (about 0.5 to 0.7 of a cell wide)."""
    if r["terrain"] == "SHALLOW":
        return SHALLOW_HALF
    if r["terrain"] == "RAPIDS":
        return RAPIDS_HALF
    name = r.get("name", "")
    return STREAM_HALF if STREAM_WORDS.search(name) else BIG_RIVER_HALF if RIVER_WORDS.search(name) else RIVER_HALF


def _hermite(A, B, TA, TB, t):
    t = t[:, None]
    t2, t3 = t * t, t * t * t
    return (2 * t3 - 3 * t2 + 1) * A + (t3 - 2 * t2 + t) * TA + (-2 * t3 + 3 * t2) * B + (t3 - t2) * TB


def _profile(hi, lo, length):
    """The levels along a line from its higher end: [(arc from the high end, level)] boundaries, each the level after it. Rapids (steps of
    about RAPID_STEP, at least RAPID_SPACING apart, none over RAPID_MOST) over the line's middle between the two NODE_HOLD stand areas;
    one fall in the middle where the drop is too big for rapids there."""
    drop = hi - lo
    if drop < 0.02:
        return []
    hold = min(NODE_HOLD, length * 0.3)
    middle = max(length - 2 * hold, 0.0)
    room = int(middle // RAPID_SPACING)
    if room >= 1 and drop <= room * RAPID_MOST:
        n = max(1, min(room, int(math.ceil(drop / RAPID_STEP - 1e-6))))
        return [(hold + middle * (k - 0.5) / n, hi - drop * k / n) for k in range(1, n + 1)]
    return [(length * 0.5, lo)]


def _named_fall(rooms, a, b):
    """Whether the water between two rooms falls by their names (FALL_NAMES): one fall there, not cascades along the walk."""
    return any(FALL_NAMES.search(rooms[q].get("name", "")) for q in (a, b) if q in rooms)


def _walk_profile(P, from_hi, hi, lo, rec):
    """The levels along a river's line between two rooms (samples P, points; their arc from the higher end) that follow the walked corridor
    between them (rec: its centre line `seg` and profile `prof`): each sample at the corridor's profile at its place along the way, held between the two levels,
    never rising toward the lower end, in steps of WALK_STEP at the most. Returns _profile()'s [(arc from the high end, level)]."""
    drop = hi - lo
    if drop < 0.02:
        return []
    seg, prof = np.asarray(rec["seg"], np.float64), np.asarray(rec["prof"], np.float64)
    # by the place along the way between the two rooms (both projected on the corridor's chord: its S-bends only sway across it)
    chord = seg[-1] - seg[0]
    L2 = float(np.dot(chord, chord))
    if L2 < 1e-9:
        return _profile(hi, lo, float(from_hi.max()))
    tc = np.maximum.accumulate((seg - seg[0]) @ chord / L2)
    tr = (P - seg[0]) @ chord / L2
    target = np.clip(np.interp(tr, tc, prof), lo, hi)
    order = np.argsort(from_hi, kind="stable")
    target[order] = np.minimum.accumulate(target[order])
    n = max(1, int(math.ceil(drop / WALK_STEP - 1e-6)))
    k = np.clip(np.round((hi - target) / (drop / n)), 0, n).astype(np.int64)
    # each step a sample apart at least (two at one place would be one step of twice the height)
    arcs = np.sort(from_hi)
    gap = float(np.median(np.diff(arcs))) * 1.01 if len(arcs) > 1 else 0.0
    out = []
    last = -np.inf
    for m in range(1, n + 1):
        at = from_hi[k >= m]
        place = max(float(at.min()) if len(at) else float(arcs[-1]), last + gap)
        out.append((place, hi - drop * m / n))
        last = place
    return out


def lake_bodies(rooms, floor, links, hand, held=None):
    """The lakes: the hand's (`hand`, a set of rooms), 2x2 blocks of water, a room of water alone (a pond), joined side by side into one flat body
    each, unless its floors spread more than LAKE_SPREAD and its words name no lake (a wide river down a slope: a river's rooms), or its lowest
    floor lies more than HELD_SHORT under a floor the hand holds (`held`) and no hand names it a lake: a river's rooms then too, which the river
    rule keeps at the hand's floors (FIX.308; MAPEDIT.903: Rivendell's Bruinen stated at 2.8 above its next fall spread 3.2 with the reach
    under it, and the block's lake took the stated rooms down to -0.37). Returns [(members sorted, kind "lake" or "shallow")]; a body's level
    is its lowest floor (room_reaches())."""
    ids = sorted(rooms, key=int)
    nbrs = collections.defaultdict(set)
    for a, b in links:
        nbrs[a].add(b)
        nbrs[b].add(a)
    cand = {m for m in hand if m in rooms}
    cells = {}
    for i in ids:
        cells[(int(math.floor(rooms[i]["cx"] + 0.5)), int(math.floor(rooms[i]["cy"] + 0.5)))] = i
    for (x, y), i in cells.items():
        for dx, dy in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
            if (x + dx, y) in cells and (x, y + dy) in cells and (x + dx, y + dy) in cells:
                cand.add(i)
    cand.update(i for i in ids if not nbrs[i])
    union = UnionFind()
    for i in cand:
        union.find(i)
        for j in nbrs[i]:
            if j in cand:
                union.join(i, j)
    comps = collections.defaultdict(list)
    for i in cand:
        comps[union.find(i)].append(i)
    out = []
    for root in sorted(comps, key=int):
        m = sorted(comps[root], key=int)
        f = [floor[i] for i in m]
        named = any(LAKE_NAMES.search(rooms[i].get("name", "")) for i in m) or any(i in hand for i in m)
        if len(m) > 1 and not _at_most(max(f) - min(f), LAKE_SPREAD, m) and not named:
            continue
        if not any(i in hand for i in m) and any(not _at_most(floor[i] - min(f), HELD_SHORT, (i,)) for i in m if i in (held or ())):
            continue
        out.append((m, "shallow" if all(rooms[i]["terrain"] == "SHALLOW" for i in m) else "lake"))
    return out


## A reach stands at least BANK_UNDER under the floor of every land room beside its rooms (the water never over its bank: 3366,1935 lay 0.25 over
## a coastal room, held off it on the plate's straight edge), when that takes it down by BANK_DROP_MOST at the most (a deeper room beside a
## river on a slope is a drop the water stays off).
BANK_UNDER = 0.1
BANK_DROP_MOST = 1.0


def bank_floors(water, land):
    """{room of water: the lowest floor of the land rooms ({id: {rect, cx, cy, f}}) whose rects share a side with its rect}."""
    index = S.RectIndex(land)
    out = {}
    for i, r in water.items():
        fs = [land[j]["f"] for j in index.near(r["cx"], r["cy"], 1) if side_touch(r["rect"], land[j]["rect"])]
        if fs:
            out[i] = min(fs)
    return out


def land_beside(rooms_all, water):
    """The land rooms a bank is read from: plated rooms that are no room of water, no marsh (marsh.is_marshy), not realised ({id: {rect, cx, cy, f}})."""
    return {i: r for i, r in rooms_all.items() if i not in water and not r.get("realised") and r.get("terrain") not in WATER_TERRAINS + ("UNDERWATER",)
            and not marsh.is_marshy(r)}


def bank_levels(reaches, reach_of, links, banks, floor=None, held=None):
    """The banks (BANK_UNDER, BANK_DROP_MOST), in place on the reaches: a reach is let down to BANK_UNDER under the lowest land room
    beside its rooms (`banks` {room of water: floor}), and every reach downstream of it (joined by `links`, no higher than it was before
    the banks) is let down to it in turn, as hand_fall_levels() lets the reaches below a fall down: the water never rises downstream
    (FIX.316 WB-3: an upstream reach let down alone ended under the reach downstream of it). A reach holding a room of the hand's floors
    (`held`, its floor in `floor`) is never let down more than HELD_SHORT under that floor, by its bank or by a reach upstream: the hand's
    floors, no reach of water takes them down, as room_reaches() joins no reach under them (HS.706: Wet Grasslands 4296, a lone reach
    of shallows the statement kept at 2.96, went to 1.97 under its bank 3484 when the story raised 3484 by 0.5, the statement 0.69 short)."""
    least = [max((floor[i] - HELD_SHORT for i in r["rooms"] if i in (held or ()) and floor and i in floor), default=-math.inf) for r in reaches]
    nbrs = collections.defaultdict(set)
    for a, b in links:
        if a in reach_of and b in reach_of and reach_of[a] != reach_of[b]:
            nbrs[reach_of[a]].add(reach_of[b])
            nbrs[reach_of[b]].add(reach_of[a])
    orig = [r["level"] for r in reaches]
    lowered = []
    for k, r in enumerate(reaches):
        b = min((banks[i] for i in r["rooms"] if i in banks), default=None)
        if (b is not None and not _at_most(r["level"], b - BANK_UNDER, r["rooms"]) and _at_most(r["level"] - (b - BANK_UNDER), BANK_DROP_MOST, r["rooms"])
                and b - BANK_UNDER >= least[k]):
            r["level"] = float(f16_down(b - BANK_UNDER))
            lowered.append(k)
    todo = sorted(lowered, key=lambda k: reaches[k]["level"], reverse=True)
    while todo:
        k = todo.pop()
        for n in sorted(nbrs[k]):
            if orig[n] <= orig[k] and reaches[n]["level"] > reaches[k]["level"] and reaches[k]["level"] >= least[n]:
                reaches[n]["level"] = reaches[k]["level"]
                todo.append(n)


## A reach's key (FEAT.517 water): made of rooms, never of a position in a list, so that one more rapid or one merge renumbers nothing
## stored. The dense number the client reads (water.bin's label, water.json `id`) is number_reaches()'s, at the document step only.
def roomed_key(members):
    """The key of a reach holding rooms of water: "r" and its lowest room id."""
    return "r%s" % min(members, key=int)


def rapid_key(a, b, m):
    """The key of the m-th rapid (counted from the higher end) on the line between nodes a and b (rooms, or bridge nodes "b<id>")."""
    return "s%s-%s.%d" % (a, b, m)


def course_key(course, n):
    """The key of the n-th stretch of a course (a hand course, a gorge's or a step's river) that is no room's reach."""
    return "c%s.%d" % (course, n)


def key_order(key):
    """The sort order of reach keys: by their text, the numbers in it as numbers (r9 before r10)."""
    return tuple(int(t) if n % 2 else t for n, t in enumerate(re.split(r"(\d+)", key)))


def number_reaches(keys):
    """The one owner of the reaches' dense numbers (water.bin's label, water.json `id`): {key: number from 1}, by key_order()."""
    return {k: n + 1 for n, k in enumerate(sorted(set(keys), key=key_order))}


def _steps_slack(drop, walk):
    """How near a line's drop lies to one rapid (cascade) more or less: the distance to the next multiple of its step (RAPID_STEP, or
    WALK_STEP along a walk)."""
    q = WALK_STEP if walk else RAPID_STEP
    x = drop / q
    return abs(x - round(x)) * q if abs(x - round(x)) > 1e-9 else 0.0


def _bank_room(m, banks, level):
    """The room of water whose bank set `level` (its least bank)."""
    return min((i for i in m if i in banks), key=lambda i: (banks[i], int(i)))


def reach_slacks(reaches, reach_of, rooms, floor, links, hand, falls, banks, sea, held):
    """Every yes/no rule that decided a roomed reach, as its slack (the distance of the deciding value from the rule's threshold), in place:
    r["slack"] {rule: least slack} and r["cause"] (the room that sets its level). A small slack is a near tie: one grid step there flips
    the outcome (FEAT.517 water; FABLE-WATER.md: about one flip in 10 000 floor steps, so no hysteresis, only the record).
    same_level: SAME_LEVEL against the spread of the reach's river rooms, and against the spread two river reaches side by side would have
    joined; lake_spread: LAKE_SPREAD against a lake's spread (not named); held: HELD_SHORT against the floors of the hand's rooms in it;
    bank: BANK_UNDER under the bank and BANK_DROP_MOST; sea: the sea's level against the reach's lowest floor."""
    fall_set = {frozenset(tf) for tf in falls}
    lowest = []
    for r in reaches:
        m = r["rooms"]
        f = [floor[i] for i in m]
        lo = min(f)
        lowest.append(lo)
        sl = {}
        if r["kind"] in ("lake", "shallow_lake"):
            named = any(LAKE_NAMES.search(rooms[i].get("name", "")) for i in m) or any(i in hand for i in m)
            if len(m) > 1 and not named:
                sl["lake_spread"] = LAKE_SPREAD - (max(f) - lo)
        else:
            sl["same_level"] = SAME_LEVEL - (max(f) - lo)
        hs = [floor[i] - lo for i in m if i in held]
        if hs:
            sl["held"] = min(abs(HELD_SHORT - v) for v in hs)
        b = min((banks[i] for i in m if i in banks), default=None)
        if b is not None:
            f16_lo = float(f16(lo))
            sl["bank"] = min(abs(f16_lo - (b - BANK_UNDER)), abs(f16_lo - (b - BANK_UNDER) - BANK_DROP_MOST))
        if sea is not None:
            sl["sea"] = abs(lo - float(sea[1]))
        r["slack"] = sl
        low_room = min(m, key=lambda i: (floor[i], int(i)))
        if r["level"] == float(f16(lo)):
            r["cause"] = "floor of %s" % low_room
        else:
            r["cause"] = "the sea" if r.get("sea") else ("its bank %s" % _bank_room(m, banks, r["level"]) if b is not None and abs(
                r["level"] - float(f16_down(b - BANK_UNDER))) < 1e-6 else "a fall or a reach upstream (lowest floor %s)" % low_room)
    for a, b in links:
        ka, kb = reach_of.get(a), reach_of.get(b)
        if ka is None or kb is None or ka == kb or frozenset((a, b)) in fall_set:
            continue
        ra, rb = reaches[ka], reaches[kb]
        if ra["kind"] in ("lake", "shallow_lake") or rb["kind"] in ("lake", "shallow_lake"):
            continue
        f = [floor[i] for i in ra["rooms"] + rb["rooms"]]
        v = abs((max(f) - min(f)) - SAME_LEVEL)
        for r in (ra, rb):
            r["slack"]["same_level"] = min(r["slack"].get("same_level", math.inf), v)
    if sea is not None:
        # only the reaches the sea's rule could reach (joined to a reach of the sea) keep a sea slack
        near = {k for k, r in enumerate(reaches) if r.get("sea")}
        for a, b in links:
            if a in reach_of and b in reach_of and (reach_of[a] in near or reach_of[b] in near):
                near |= {reach_of[a], reach_of[b]}
        for k, r in enumerate(reaches):
            if k not in near:
                r["slack"].pop("sea", None)


def room_reaches(rooms, floor, links, hand, falls, banks=None, sea=None, drops=None, held=None):
    """The reaches of the rooms of water by their floors (one rule for the bake's floors, water_levels(), and the water stage, plan()): every
    lake body (lake_bodies()) one reach at its lowest floor; a river's rooms side by side whose floors all lie within SAME_LEVEL one reach at
    the lowest of them (closest pairs first), never across a fall (`falls`, (top, foot)) nor HELD_SHORT under a hand's floor (`held`, FIX.308);
    then the falls' levels (hand_fall_levels(), each foot `drops` under its top), the banks (BANK_UNDER) and the sea (`sea`: sea_reaches()).
    Returns (reaches [{level, rooms, kind ("shallow_lake" for a lake of shallows), course, flow, sea (the sea's water)}], reach_of)."""
    ids = sorted(rooms, key=int)
    reaches, reach_of = [], {}
    for m, kind in lake_bodies(rooms, floor, links, hand, held):
        reaches.append({"level": float(f16(min(floor[i] for i in m))), "rooms": m, "kind": "shallow_lake" if kind == "shallow" else "lake",
                        "course": None, "flow": np.zeros(2), "key": roomed_key(m)})
        for i in m:
            reach_of[i] = len(reaches) - 1
    river = [i for i in ids if i not in reach_of]
    river_set = set(river)
    union = UnionFind()
    lo, hi = {}, {}
    for i in river:
        union.find(i)
        lo[i] = hi[i] = floor[i]
    rlinks = [ab for ab in links if ab[0] in river_set and ab[1] in river_set]
    river_falls = [(t, f) for t, f in falls if t in river_set and f in river_set]
    members = {i: {i} for i in river}
    for a, b in sorted(rlinks, key=lambda ab: (abs(floor[ab[0]] - floor[ab[1]]), int(ab[0]), int(ab[1]))):
        ra, rb = union.find(a), union.find(b)
        if ra == rb:
            continue
        low, high = min(lo[ra], lo[rb]), max(hi[ra], hi[rb])
        if any((t in members[ra] and f in members[rb]) or (t in members[rb] and f in members[ra]) for t, f in river_falls):
            continue
        if _at_most(high - low, SAME_LEVEL, (a, b)) and not any(not _at_most(floor[i] - low, HELD_SHORT, (i,))
                                                                for i in (members[ra] | members[rb]) & (held or set())):
            union.join(ra, rb)
            r = union.find(ra)
            lo[r], hi[r] = low, high
            members[r] = members[ra] | members[rb]
    groups = collections.defaultdict(list)
    for i in river:
        groups[union.find(i)].append(i)
    for root in sorted(groups, key=int):
        m = sorted(groups[root], key=int)
        kind = "shallow" if all(rooms[i]["terrain"] == "SHALLOW" for i in m) else "river"
        reaches.append({"level": float(f16(min(floor[i] for i in m))), "rooms": m, "kind": kind, "course": None, "flow": np.zeros(2),
                        "key": roomed_key(m)})
        for i in m:
            reach_of[i] = len(reaches) - 1
    hand_fall_levels(river_falls, reaches, reach_of, links, floor, drops, held=held)
    bank_levels(reaches, reach_of, links, banks or {}, floor, held)
    hand_fall_levels(river_falls, reaches, reach_of, links, floor, drops, rise=False, held=held)      # a bank took a top down: its foot keeps the drop
    if sea:
        sea_reaches(reaches, reach_of, links, sea[0], sea[1])
    return reaches, reach_of


## The sea (FIX.271). The bake's heights are world units above the sea (height_fine.bin's units): the sea's level is the height of ME-DEM's
## sea, bake.json heights.height_curve[0] (lift_of(0); world_bake passes it, OS.SEA_LEVEL where it does not), the height the box beyond the
## DEM is filled at. The rooms of the sea are the hand's (sea_sides_hand.json open_sea: their sides open on the sea, MAPEDIT.5; the user's
## answer 18 of 2026-10-15 for River Lhun 104393 and 104394).
## A land room this near (cells between the rects) a room of the sea's water is its shore (sea_shore_floors()).
SEA_SHORE_GAP = 0.25


def sea_reaches(reaches, reach_of, links, sea_rooms, sea_level):
    """The sea's water (FIX.271; the user at River Lhun 104394, 2026-10-25: "It does not look like water. It still has this 'there is a western
    bank of earthwall' on the west"): a reach holding a room of the sea (`sea_rooms`) stands at the sea's level whatever its floors say (the
    gulf's 28 rooms were one lake at their lowest floor, -1.85, under the sea at 0 beyond their open sides, held off it by a slope of land),
    and so does every reach of water joined to one (`links`) that lies under the sea's level, on up the river while it stays under it (a tidal
    river: no water joined to the sea lies under the sea). Marks them `sea`, in place; returns their indexes."""
    level = float(f16(sea_level))
    nbrs = collections.defaultdict(set)
    for a, b in links:
        if a in reach_of and b in reach_of and reach_of[a] != reach_of[b]:
            nbrs[reach_of[a]].add(reach_of[b])
            nbrs[reach_of[b]].add(reach_of[a])
    seen = {reach_of[i] for i in sea_rooms if i in reach_of}
    todo = sorted(seen)
    while todo:
        k = todo.pop()
        for q in sorted(nbrs[k]):
            if q not in seen and not _at_most(level, reaches[q]["level"], reaches[q]["rooms"]):
                seen.add(q)
                todo.append(q)
    for k in seen:
        reaches[k]["level"] = level
        reaches[k]["sea"] = True
    return sorted(seen)


def sea_shore_floors(water, land, sea_water, sea_level, held=()):
    """The shore of the sea's water (FIX.271): every land room ({id: {rect, cx, cy, f}}, land_beside()) within SEA_SHORE_GAP of a room of water
    (`water` {id: {rect, cx, cy}}) in `sea_water` stands at least BANK_UNDER over the sea's level, as every bank stands over its water (the Grey
    Havens' trails at -0.4 to 0 and the island's 104368 at -1.4 beside the gulf lay under the sea); a room in `held` (the hand's floors) is
    never moved. Returns {land room: its floor}, the rooms raised only."""
    least = float(f16_up(sea_level + BANK_UNDER))
    index = S.RectIndex(land)
    out = {}
    for i in sorted(sea_water, key=int):
        r = water.get(i)
        if r is None:
            continue
        w0, s0, ww, hh = r["rect"]
        for j in index.near(r["cx"], r["cy"], 2):
            if j in held or j in out or land[j]["f"] >= least:
                continue
            w1, s1, w2, h2 = land[j]["rect"]
            if max(w1 - (w0 + ww), w0 - (w1 + w2), s1 - (s0 + hh), s0 - (s1 + h2)) <= SEA_SHORE_GAP:
                out[j] = least
    return out


def water_levels(rooms, floor, bridges, hand, falls, land=None, sea=None, sea_out=None, drops=None, held=None):
    """The level of every room of water ({id: {rect, cx, cy, name, terrain}}, floors `floor`): its reach's (room_reaches()). The bake stands each
    room of water no higher than it before the surface is solved (world_bake.water_floors()), so that the plates, the walked corridors and the
    water agree: bake4 let a lake lie at its lowest floor under rooms the solve left up to 10 higher (Mirrormere 16466 at 65.3 in a lake at
    55.75, the Festering Lake 14742 at 63.3 in one at 53.4: walked cliffs at their shores), a river's room 0.3 over its reach, a hand fall's foot
    1.3 under its floor (the Glanduin's 12353). `land`: the land rooms beside ({id: {rect, cx, cy, f}}, land_beside()) for the banks; `sea`
    (rooms of the sea, its level) for sea_reaches(); `sea_out`: a set the sea's rooms of water join; `held`: room_reaches(). Returns {room: level}."""
    links, _, _ = water_links(rooms, bridges)
    reaches, reach_of = room_reaches(rooms, floor, links, hand, falls, bank_floors(rooms, land) if land else None, sea, drops, held)
    if sea_out is not None:
        sea_out.update(i for i, k in reach_of.items() if reaches[k].get("sea"))
    return {i: reaches[k]["level"] for i, k in reach_of.items()}


def _node_order(n):
    """A line's node (a room of water's id, or a bridge node "b<bridge id>") as a sort key: rooms by id, then bridges by id."""
    n = str(n)
    return (1, int(n[1:])) if n.startswith("b") else (0, int(n))


def plan(C, h, say):
    """The water's bodies: the reaches, the rivers' line samples (x, y points, half width units, reach), the lakes' bodies (rects, reach),
    the docks (room -> reach, rect, floor) and the hand courses' reports."""
    rooms = water_rooms(C)
    ids = sorted(rooms, key=int)
    floor = {i: float(C.plate_by_id[i]["f"]) for i in ids}
    links, bridge_links, bridge_nodes = water_links(rooms, C.bridges)
    hand = set()
    for lk in C.lakes.values():
        hand.update(m for m in lk.get("rooms", []) if m in rooms)
    falls, drops = fall_pairs(getattr(C, "falls", None) or [], rooms)
    sea = (set(getattr(C, "sea_rooms", None) or ()), float(getattr(C, "sea_level", OS.SEA_LEVEL)))
    banks = bank_floors(rooms, land_beside(C.rooms, rooms))
    held = set(getattr(C, "water_held", None) or ())
    reaches, reach_of = room_reaches(rooms, floor, links, hand, falls, banks, sea if sea[0] else None, drops, held)
    reach_slacks(reaches, reach_of, rooms, floor, links, hand, falls, banks, sea if sea[0] else None, held)
    bodies = []
    for k, r in enumerate(reaches):
        if r["kind"] not in ("lake", "shallow_lake"):
            continue
        m = r["rooms"]
        rects = [tuple(rooms[i]["rect"]) for i in m]
        # a bridge between two rooms of the body: the water runs on under its deck (12138 Ruined Bridge on the Causeway)
        ms = set(m)
        rects += [tuple(C.bridges[bid]["rect"]) for ab, bid in sorted(bridge_links.items()) if ab[0] in ms and ab[1] in ms]
        bodies.append({"reach": k, "rects": rects, "rooms": m, "middles": [(C.plate_by_id[i]["ci"], C.plate_by_id[i]["cj"]) for i in m]})
    for r in reaches:
        if r["kind"] == "shallow_lake":
            r["kind"] = "shallow"
    lake_rooms = {i for b in bodies for i in b["rooms"]}
    river = [i for i in ids if i not in lake_rooms]
    river_set = set(river)
    # the rivers' lines: through the middles of their rooms (a lake's room at the end of one), smooth (Hermite, Catmull-Rom tangents
    # where a room has two neighbours on the line), each room's middle a little off its room's centre across the line (a meander)
    edges = [ab for ab in links if ab[0] in river_set or ab[1] in river_set]
    base = {i: np.array([C.plate_by_id[i]["ci"], C.plate_by_id[i]["cj"]], np.float64) for i in ids}
    node_half = {}
    for bid, near in sorted(bridge_nodes.items(), key=lambda kv: int(kv[0])):
        nid = "b" + bid
        br = C.bridges[bid]
        base[nid] = np.array(S.pt_of(br["cx"], br["cy"]), np.float64)
        reach_of[nid] = reach_of[min(near, key=lambda j: (reaches[reach_of[j]]["level"], int(j)))]
        node_half[nid] = min(_room_kind_half(rooms[j]) for j in near)
        river_set.add(nid)
        edges += [(nid, j) for j in near]
    line_nbrs = collections.defaultdict(list)
    for a, b in edges:
        line_nbrs[a].append(b)
        line_nbrs[b].append(a)
    pos = dict(base)
    for i in river:
        nb = line_nbrs[i]
        if len(nb) == 2 and all(q in base for q in nb):
            # the side from the pair sorted by id (rooms, then bridge nodes "b<id>"), never from the order the links came in
            lo_, hi_ = sorted(nb, key=_node_order)
            d = base[hi_] - base[lo_]
            L = float(np.hypot(*d))
            if L > 1e-6:
                side = np.array([-d[1], d[0]]) / L
                pos[i] = base[i] + side * (MEANDER * (2.0 * _hash01(i, "meander") - 1.0) / UNIT)
    xs, ys, hw, rk = [], [], [], []
    cor_of = {frozenset((c["a"], c["b"])): c for c in getattr(C, "corridors", None) or [] if c.get("seg") is not None}

    def add(x, y, half, k):
        xs.append(x)
        ys.append(y)
        hw.append(half)
        rk.append(k)

    def tangent(n, toward):
        nb = line_nbrs[n]
        if n in river_set and len(nb) == 2:
            other = nb[0] if nb[1] == toward else nb[1]
            return (pos[toward] - pos[other]) * 0.5
        return pos[toward] - pos[n]
    profiles = 0
    def half_of(n):
        return node_half[n] if n in node_half else _room_kind_half(rooms[n])
    for a, b in sorted(edges, key=lambda ab: (str(ab[0]), str(ab[1]))):
        A, B = pos[a], pos[b]
        TA, TB = tangent(a, b), -tangent(b, a)
        chord = float(np.hypot(*(B - A)))
        n = max(int(math.ceil(chord * 1.3 / SAMPLE)), 4)
        t = np.linspace(0.0, 1.0, n + 1)
        P = _hermite(A, B, TA, TB, t)
        # the sway: across the line by a noise of the place (continuous where two pieces meet at a middle), none at the pieces' ends
        # where a room's middle stands (its stand area keeps its spot)
        dP = np.gradient(P, axis=0)
        nrm = np.stack([-dP[:, 1], dP[:, 0]], 1) / np.maximum(np.hypot(dP[:, 0], dP[:, 1]), 1e-9)[:, None]
        sway = ((mountain_noise(P[:, 0] / SWAY_SCALE + 31.7, P[:, 1] / SWAY_SCALE + 8.3) - 0.5) * 2.0 * SWAY
                + (mountain_noise(P[:, 0] / (SWAY_SCALE * 0.4) + 3.1, P[:, 1] / (SWAY_SCALE * 0.4) + 17.9) - 0.5) * SWAY * 0.6)
        sway = sway * np.sin(np.pi * t) ** 0.5
        P = P + nrm * (sway / UNIT)[:, None]
        seg = np.hypot(*np.diff(P, axis=0).T) * UNIT
        s = np.concatenate([[0.0], np.cumsum(seg)])
        length = float(s[-1])
        ka, kb = reach_of[a], reach_of[b]
        la, lb = reaches[ka]["level"], reaches[kb]["level"]
        ha = half_of(a) if a in river_set else half_of(b)
        hb = half_of(b) if b in river_set else ha
        halves = ha + (hb - ha) * (s / max(length, 1e-6))
        swell = mountain_noise(P[:, 0] / 5.3 + 7.7, P[:, 1] / 5.3 + 1.3)
        halves = halves * (0.8 + 0.4 * swell)
        k_of = np.full(len(s), ka, np.int64)
        if ka != kb:
            up_first = la >= lb
            hi_k, lo_k = (ka, kb) if up_first else (kb, ka)
            hi_l, lo_l = max(la, lb), min(la, lb)
            from_hi = s if up_first else (length - s)
            rec = cor_of.get(frozenset((a, b)))
            follows = rec is not None and not _named_fall(rooms, a, b)
            bounds = _walk_profile(P, from_hi, hi_l, lo_l, rec) if follows else _profile(hi_l, lo_l, length)
            k_of = np.full(len(s), hi_k, np.int64)
            way = (B - A) if up_first else (A - B)
            way = np.array([way[0], -way[1]]) / max(float(np.hypot(*way)), 1e-6)
            for m, (at, level) in enumerate(bounds):
                if m == len(bounds) - 1:
                    k = lo_k
                else:
                    reaches.append({"level": float(f16(level)), "rooms": [], "kind": reaches[hi_k]["kind"] if reaches[hi_k]["kind"] != "lake" else reaches[lo_k]["kind"],
                                    "course": None, "flow": way.copy(), "key": rapid_key(a, b, m), "slack": {"steps": _steps_slack(hi_l - lo_l, follows)},
                                    "cause": "%s-%s" % (a, b)})
                    k = len(reaches) - 1
                k_of[from_hi >= at] = k
            for k in (hi_k, lo_k):
                reaches[k]["flow"] = reaches[k]["flow"] + way
            profiles += 1
        for q in range(len(s)):
            add(P[q, 0], P[q, 1], float(halves[q]), int(k_of[q]))
    # the hand courses (rivers_hand.json), the rivers under the bridges over a gorge (no room of water there) and the steps between two lakes of
    # unlike levels (step_rivers()): their beds' running minimum plus COURSE_DEPTH, never above the room or lake they leave nor DROP_MOST over
    # the ground across them, in stretches stepping down where it falls by more than STEP_Q (course_stretches())
    course_reports = []
    for rv in list(C.rivers) + gorge_rivers(C, h) + step_rivers(C, rooms, links, reach_of, reaches, river_set, bridge_links, falls, COURSE_HALF):
        path = rv["dense"]
        bed = S.bilinear_pts(h, path)
        start_room = _room_at(C, rooms, path[0])
        end_room = _room_at(C, rooms, path[-1])
        cap = np.inf
        if rv.get("from_lake") and rv["from_lake"] in C.lakes:
            members = [m for m in C.lakes[rv["from_lake"]]["rooms"] if m in floor]
            if members:
                cap = min(reaches[reach_of[m]]["level"] for m in members)
                if start_room is None:
                    start_room = min(members, key=lambda m: floor[m])
        if start_room is not None:
            cap = min(cap, reaches[reach_of[start_room]]["level"])
        half = (rv["canyon"]["half"] + CANYON_EDGE) if rv.get("canyon") else rv.get("half", COURSE_HALF)
        share = valleys.course_share(rv, path, half, start_room, end_room, C.up_water, valleys.room_cells_of(C), C.box)        # (an open end narrows into the land: FIX.372)
        floor_end = reaches[reach_of[end_room]]["level"] if end_room is not None else -np.inf
        W, cuts, rose = course_stretches(bed, across_ground(h, path, half + rv.get("reach", water_verdict.BANK_REACH), ends=bool(rv.get("reach", 1.0))), cap, floor_end,
                                        tread=TREAD_MIN if rv.get("reach", 1.0) else 0)
        way = (path[-1] - path[0]) * np.array([1.0, -1.0])
        way = way / max(float(np.hypot(*way)), 1e-6)
        made = []
        for n_cut, (a, b, lv) in enumerate(cuts):
            k = None
            if a == 0 and start_room is not None and abs(lv - reaches[reach_of[start_room]]["level"]) <= SAME_LEVEL:
                k = reach_of[start_room]
            elif b == len(W) and end_room is not None and abs(lv - reaches[reach_of[end_room]]["level"]) <= SAME_LEVEL:
                k = reach_of[end_room]
            if k is None:
                reaches.append({"level": lv, "rooms": [], "kind": "course", "course": rv["id"], "flow": way.copy(), "key": course_key(rv["id"], n_cut)})
                k = len(reaches) - 1
            made.append(k)
            for n in range(a, b, 2):
                inside = _inside_room(rooms, start_room, path[n]) or _inside_room(rooms, end_room, path[n])
                add(path[n][0], path[n][1], half * share[n], reach_of[inside] if inside else k)
        course_reports.append({"id": rv["id"], "reaches": len(made), "level_start": round(float(W[0]), 3), "level_end": round(float(W[-1]), 3),
                               "start_room": start_room, "end_room": end_room, "raised_to_end_room": round(rose, 3)})
    for i in ids:
        for direction, targets, flags in C.rooms[i]["exits"]:
            if "FLOW" in flags and direction in DIRS:
                reaches[reach_of[i]]["flow"] = reaches[reach_of[i]]["flow"] + np.array(DIRS[direction], float)
    # docks and piers beside the water (the client's decks, water_verdict.is_deck_room()): their footprint is the water of the highest reach beside them (its body reaches
    # over the dock's rect and half into the room of water it touches), the land under it the shore and the bed; the deck stands over it
    docks = {}
    body_of_reach = {b["reach"]: b for b in bodies}
    for rid, r in C.rooms.items():
        if rid in rooms or not water_verdict.is_deck_room(r) or rid not in C.plate_by_id:
            continue
        beside = [j for j in C.index.near(r["cx"], r["cy"], 1) if j in rooms and side_touch(r["rect"], rooms[j]["rect"])]
        if not beside:
            continue
        j = dock_water.water_of({q: reaches[reach_of[q]]["level"] for q in beside}, float(C.plate_by_id[rid]["f"]))
        if j is None:
            continue
        k = reach_of[j]
        # (a miniature's dock, 114593: the water to its edge, its planks and ground the miniature's: bake/dock_water.py)
        rects = dock_water.rects(r["rect"], [rooms[q]["rect"] for q in beside if reach_of[q] == k], own=not r.get("realised"))
        level = reaches[k]["level"]
        if not r.get("realised"):
            # the planks DOCK_OVER over the water (the game's floor of the room, water.json `decks`), whatever floor the solve gave the room
            deck = float(f16_up(level + DOCK_OVER))
            docks[rid] = {"reach": k, "rect": tuple(r["rect"]), "floor": deck, "level": level, "water_room": j}
        if k in body_of_reach:
            body_of_reach[k]["rects"].extend(rects)
        else:
            body = {"reach": k, "rects": rects, "rooms": [], "dock": rid}
            bodies.append(body)
    for b in bodies:
        pts = [S.pt_of(w, s_) for w, s_, _, _ in b["rects"]] + [S.pt_of(w + ww, s_ + hh) for w, s_, ww, hh in b["rects"]]
        b["bbox"] = (min(p[0] for p in pts), min(p[1] for p in pts), max(p[0] for p in pts), max(p[1] for p in pts))
    say("  water: %d rooms of water, %d links, %d lake bodies (%d rooms), %d river rooms, %d lines, %d docks, %d reaches, %d samples" % (
        len(ids), len(links), len([b for b in bodies if b["rooms"]]), len(lake_rooms), len(river), profiles, len(docks), len(reaches), len(xs)))
    keys = [r["key"] for r in reaches]
    if len(set(keys)) != len(keys):
        raise ValueError("water: two reaches with one key: %s" % sorted(k for k, n in collections.Counter(keys).items() if n > 1)[:10])
    seeds = {"x": np.array(xs, np.float64), "y": np.array(ys, np.float64), "hw": np.array(hw, np.float64), "reach": np.array(rk, np.int64)}
    under = sorted(set(bridge_links.values()) | set(bridge_nodes), key=int)
    opens = open_zones(C, rooms, reach_of, reaches)
    # (a shallow's middle is waded: its bed there stands just under the water, SHORE_LEAST, the floor its ways start from: 14975 Base of
    # Stairfalls, whose ladder up the falls starts at its floor)
    middles = [(float(C.plate_by_id[i]["ci"]), float(C.plate_by_id[i]["cj"]), reach_of[i], rooms[i]["terrain"] == "SHALLOW") for i in ids
               if i in reach_of]
    return {"rooms": rooms, "reaches": reaches, "reach_of": reach_of, "seeds": seeds, "bodies": bodies, "docks": docks, "middles": middles,
            "courses": course_reports, "links": links, "river": river_set, "under_decks": [tuple(C.bridges[b]["rect"]) for b in under],
            "open_sides": opens, "cliff_feet": sea_cliffs.feet(C, rooms, reach_of, C.box, FINE)}


def open_zones(C, rooms, reach_of, reaches):
    """The open sides of the rooms of water (C.open_sides_of, the surface's open_sides_sets(): {room: [side names]}): [{room, side, reach,
    rect, sea (the sea's water: it runs SEA_REACH past), bbox (points: the strip from the room's middle to its apron's end past the side,
    OS.apron_reach())}], in the rooms' order."""
    out = []
    for rid, sides in sorted((getattr(C, "open_sides_of", None) or {}).items(), key=lambda kv: int(kv[0])):
        if rid not in rooms or rid not in reach_of:
            continue
        rect = tuple(rooms[rid]["rect"])
        for side in sides:
            if side not in OS.SIDES:
                continue
            out.append({"room": rid, "side": side, "reach": reach_of[rid], "rect": rect, "sea": bool(reaches[reach_of[rid]].get("sea")),
                        "bbox": OS.apron_box(rect, side, C.box, FINE, bool(reaches[reach_of[rid]].get("sea")))})
    return out


def _along(I, J, rect, side, box):
    """(units from the side's low end, units from its high end) of the points (I, J), positive inside it: the side's south and north ends
    (west and east sides) or west and east (north and south)."""
    w, s, ww, hh = rect
    if side in ("west", "east"):
        y = north_cells(box, np.asarray(J, np.float64))
        return (y - s) * OS.CELL_UNITS, (s + hh - y) * OS.CELL_UNITS
    x = east_cells(box, np.asarray(I, np.float64))
    return (x - w) * OS.CELL_UNITS, (w + ww - x) * OS.CELL_UNITS


def _near_segments(I, J, segments, reach):
    """Whether each point (I, J) lies within `reach` points of one of the segments ((i0, j0, i1, j1) in points)."""
    near = np.zeros(np.shape(I), bool)
    for a0, b0, a1, b1 in segments:
        dx, dy = a1 - a0, b1 - b0
        L2 = dx * dx + dy * dy
        t = np.clip(((I - a0) * dx + (J - b0) * dy) / L2, 0.0, 1.0) if L2 > 1e-9 else np.zeros(np.shape(I))
        near |= np.hypot(I - (a0 + t * dx), J - (b0 + t * dy)) <= reach
    return near


def closed_side_banks(fine, final, doc, inputs, box, plates, stands, say=print):
    """The closed sides' banks (CLOSED_BANK) over the final grid: `fine` (height, in place), `final` (the water's reach ids by point, in place),
    `doc` (water.json: reaches, rooms), `inputs` (the surface's: map, specs, open_sides, fixed), `plates` (surface.json's: a room's middle `c`),
    `stands` (the dry rooms' stand boxes in points, (i0, i1, j0, j1)). Returns {"sides", "closed": [(room, side)] (every closed side), "banked": [(room, side)] (those the pass changed), "cut", "raised", "lip"}."""
    rooms_all, traps, bridges = S.make_rooms(inputs)
    water = {rid: rooms_all[rid] for rid in doc["rooms"] if rid in rooms_all and rooms_all[rid]["terrain"] in WATER_TERRAINS
             and not marsh.is_marshy(rooms_all[rid]) and 0 < doc["rooms"][rid] <= len(doc["reaches"])}
    reaches, marsh_lab = doc["reaches"], water_ends.marsh_labels(doc["reaches"], rooms_all)
    reach_of = {rid: doc["rooms"][rid] - 1 for rid in water}
    shut = water_verdict.shut_sides(rooms_all, inputs.get("open_sides"))
    opens = [(tuple(rooms_all[rid]["rect"]), side, bool(reaches[reach_of[rid]].get("sea"))) for rid, side in shut
             if rid in water and side in OS.SIDES]
    docks = {rid: r for rid, r in rooms_all.items() if rid not in water and water_verdict.is_deck_room(r)}
    zones = water_verdict.closed_sides(water, {rid for rid in water if reaches[reach_of[rid]].get("sea")}, bridges, docks, shut, water_ends.open_end_facts(rooms_all, traps, bridges, inputs))
    for z in zones:
        z["reach"] = reach_of[z["room"]]
        z["bbox"] = OS.side_bbox(z["rect"], z["side"], box, FINE, CLOSED_CUT_OUT + CLOSED_FLAT + CLOSED_FALL + 2.0)
    out = {"sides": len(zones), "open_corners": water_ends.open_corners(zones), "closed": sorted(((z["room"], z["side"]) for z in zones), key=lambda rs: (int(rs[0]), rs[1])),
           "banked": [], "cut": 0, "raised": 0, "lip": 0}
    if not zones:
        return out
    levels = np.full(len(reaches) + 1, np.nan, np.float32)
    for r in reaches:
        levels[r["id"]] = r["level"]
    rows, columns = fine.shape
    # a room of water's middle, and the line through the rooms' middles (the rooms side by side): never dried. Every room of water's
    # middle, the rooms the pass banks or not (FIX.312: a marsh's room and a room under the water have no banks of their own, but a
    # river's closed side beside them took their middle's water back and stood a lip over it, 14674 and 1174 off their floor)
    centre = {}
    for rid in [r for r, k in doc["rooms"].items() if 0 < k <= len(reaches)]:
        c = (plates.get(rid) or {}).get("c")
        if c:
            centre[rid] = ((c[0] - box["west"] + 0.5) * FINE - 0.5, (box["north"] + 0.5 - c[1]) * FINE - 0.5)
    links = water_links({rid: {"rect": r["rect"], "cx": r["cx"], "cy": r["cy"]} for rid, r in water.items()}, bridges)[0]
    segments = [centre[a] + centre[b] for a, b in sorted(links) if a in centre and b in centre]
    dry_rects = [tuple(r["rect"]) for rid, r in rooms_all.items() if rid not in water] + [tuple(r["rect"]) for r in traps.values()] \
        + [tuple(r["rect"]) for r in bridges.values()]
    banked, dry_arr = set(), np.array([r[:4] for r in dry_rects], np.float64).reshape(-1, 4)     # (dry_arr: OS.over_extent())
    for z in zones:
        i0, j0, i1, j1 = z["bbox"]
        i0, j0, i1, j1 = max(i0 - 2, 0), max(j0 - 2, 0), min(i1 + 3, columns), min(j1 + 3, rows)
        if i0 >= i1 or j0 >= j1:
            continue
        J, I = np.meshgrid(np.arange(j0, j1), np.arange(i0, i1), indexing="ij")
        lab = final[j0:j1, i0:i1]
        land = fine[j0:j1, i0:i1].astype(np.float32)
        wet = lab > 0
        out_u, lat_u, _inw = OS.side_distances(I, J, z["rect"], z["side"], box, FINE)
        out_u = out_u.astype(np.float32)
        d_low, d_high = _along(I, J, z["rect"], z["side"], box)
        ends = lambda f: (np.clip(f(d_low, z["join"][0]), 0.0, 1.0) * np.clip(f(d_high, z["join"][1]), 0.0, 1.0)).astype(np.float32)  # noqa: E731
        taper = ends(lambda d, joined: 1.0 + d / (CLOSED_ROUND if joined else CLOSED_TAPER))
        w_out = np.clip(1.0 - (out_u - CLOSED_FLAT) / CLOSED_FALL, 0.0, 1.0).astype(np.float32)
        weight = w_out * w_out * (3.0 - 2.0 * w_out) * taper
        inset_noise = (0.5 * mountain_noise(I / 3.4 + 5.7, J / 3.4 + 29.3) + 0.5 * mountain_noise(I / 1.7 + 71.1, J / 1.7 + 13.9)).astype(np.float32)
        # (the cut's own taper fades in from an end that is not joined: with the bank's, full past the ends, a river crossing rooms aslant was cut into steps on the cell lines, S7b, 297)
        inset = (CLOSED_INSET_LEAST + CLOSED_INSET_NOISE * inset_noise) * ends(lambda d, joined: 1.0 + d / CLOSED_ROUND if joined else d / CLOSED_CUT_TAPER)
        near_mid = [c for c in centre.values() if i0 - 4 <= c[0] < i1 + 4 and j0 - 4 <= c[1] < j1 + 4]
        hold = np.zeros(I.shape, bool)
        for ci, cj in near_mid:
            hold |= np.hypot(I - ci, J - cj) * UNIT <= CLOSED_HOLD_DISC
        near_seg = [sg for sg in segments if min(sg[0], sg[2]) - 4 <= i1 and max(sg[0], sg[2]) + 4 >= i0 and min(sg[1], sg[3]) - 4 <= j1 and max(sg[1], sg[3]) + 4 >= j0]
        hold |= _near_segments(I, J, near_seg, CLOSED_HOLD_LINE / UNIT)
        # inside another room's rect or a dry room's stand nothing is raised (the bank stands in the water room's own cell, past the side only in free land)
        # (the room across the side itself may take the bank: it stands there CLOSED_BANK over the water, the plane solve's inequality, so the
        # bank eases into its plate and no lip is left at its rect line)
        rect_taken = OS.in_rects(I, J, [dry_rects[k] for k in OS.over_extent(I, J, dry_arr, box, FINE)
                                        if not water_verdict._faces(z["rect"], z["side"], dry_rects[k], water_verdict.WATER_GAP)], box, FINE)
        kept = np.zeros(I.shape, bool)                  # a dry room's stand, an open side's apron: never touched
        for a, b, c_, d_ in stands:
            if a <= i1 and b >= i0 and c_ <= j1 and d_ >= j0:
                kept |= (I >= a - 1) & (I <= b + 1) & (J >= c_ - 1) & (J <= d_ + 1)
        for rect, side, sea in opens:
            kept |= OS.apron(I, J, rect, side, box, FINE, sea)
        taken = rect_taken | kept
        cut = water_ends.closed_cut(lab, z["reach"], out_u, inset, d_low, d_high, hold, CLOSED_CUT_OUT, marsh_lab[0], OS.in_rects(I, J, marsh_lab[1], box, FINE))
        if cut.any():
            lab = np.where(cut, 0, lab)
            wet = lab > 0
            out["cut"] += int(cut.sum())
        # (the held middle and line count as the shore: the bank rises from them, never over them)
        away = _depth_in(~(wet | hold), CLOSED_RUN / UNIT + 1.0)
        run = np.clip((away - 0.5) * UNIT / CLOSED_RUN, 0.0, 1.0).astype(np.float32)
        run = run * run * (3.0 - 2.0 * run)
        near_level = np.where(wet, levels[np.maximum(lab, 0)], -np.inf).astype(np.float32)
        for _ in range(int(CLOSED_RUN / UNIT) + 1):
            grown = near_level.copy()
            for dy, dx in N8:
                grown = np.maximum(grown, shift(near_level, dy, dx, -np.inf))
            near_level = grown
        level = np.where(np.isfinite(near_level), near_level, levels[z["reach"] + 1]).astype(np.float32)
        free = ~wet & ~taken & ~hold
        # (the points beside the water, in a dry room's rect too, stand a lip over it: no water over land lower than it, the plate's rim only)
        free_lip = ~wet & ~kept & ~hold
        target = f16_up(level + water_verdict.CLOSED_BANK * (1.0 + CLOSED_CREST * mountain_noise(I / 6.1 + 44.3, J / 6.1 + 2.7).astype(np.float32)) * run)
        raised = np.where(weight > 0, land + (target - land) * weight, land)
        # (never a hollow deeper than that past the side: a sea's floor, a gorge, a cliff down: its drop is its own; but inside the room's own
        # cell, and wherever the water was taken back (its bed, carved deep by the tiles), the bank stands however deep the bed lay: 8197's
        # water stood on a one-point lip over the cut bed with a 15-unit hollow behind it, 119089 and 119090 the same; its bed past the
        # side, left dry, was a trench ten under the bank)
        shallow = (land > level - water_verdict.DROP_MOST) | (out_u < 0.0) | cut
        m = free & shallow & (out_u >= -8.0) & (weight > 0) & (raised > land + 0.05)
        land = np.where(m, f16_up(raised), land)
        lip = free_lip & shallow & (out_u >= -8.0) & (weight > 0) & (away > 0) & (away <= CLOSED_LIP_REACH) & (land < level + CLOSED_LIP)
        land = np.where(lip, f16_up(level + CLOSED_LIP), land)
        if m.any() or lip.any() or cut.any():
            banked.add((z["room"], z["side"]))
        out["raised"] += int(m.sum())
        out["lip"] += int(lip.sum())
        final[j0:j1, i0:i1] = lab
        fine[j0:j1, i0:i1] = land
    out["banked"] = sorted(banked, key=lambda rs: (int(rs[0]), rs[1]))
    say("  water: %d closed sides, %d banked, %d water points taken back, %d bank points raised, %d lip points" % (
        out["sides"], len(banked), out["cut"], out["raised"], out["lip"]))
    return out


DIRS = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}


GORGE_WATER_RISE = 1.5


def gorge_rivers(C, h):
    """The river under a bridge over a gorge whose words name the river while no room of water is placed there (8537 A Creaking Bridge: "spans
    the swift river ... you can actually enter the river itself down here"): a course along the gorge body's bed (C.gorges, the memberless
    canyon bodies the surface placed: bake/canyon_gorge.py), from its higher end."""
    out = []
    for bid, g in sorted((getattr(C, "gorges", None) or {}).items(), key=lambda kv: int(kv[0])):
        if not g.get("river"):
            continue
        p0, p1 = np.array(g["p0"], np.float64), np.array(g["p1"], np.float64)
        n = max(int(np.hypot(*(p1 - p0)) * 3), 4)
        t = np.linspace(0.0, 1.0, n + 1)[:, None]
        path = p0 + (p1 - p0) * t
        bed = S.bilinear_pts(h, path)
        # the water lies in the gorge's bed only (not up its ends rising out of it, nor into the land the neighbours hold): the run round
        # the deck's middle whose bed lies within GORGE_WATER_RISE of the bed under the deck
        m = len(bed) // 2
        near = slice(max(m - 9, 0), min(m + 10, len(bed)))
        base = float(bed[near].min())
        low = bed <= base + GORGE_WATER_RISE
        m = int(np.argmin(np.where(np.arange(len(bed)) >= near.start, np.where(np.arange(len(bed)) < near.stop, bed, np.inf), np.inf)))
        a_, b_ = m, m
        while a_ > 0 and low[a_ - 1]:
            a_ -= 1
        while b_ < len(bed) - 1 and low[b_ + 1]:
            b_ += 1
        path, bed = path[a_:b_ + 1], bed[a_:b_ + 1]
        if len(path) < 2:
            continue
        if bed[-1] > bed[0]:
            path = path[::-1]
        out.append({"id": "GB." + bid, "dense": path, "half": g.get("water_half", COURSE_HALF), "reach": 0.0})
    return out


def _inside_room(rooms, rid, pt):
    """rid when the point (points) lies in that room's rect, else None."""
    if rid is None:
        return None
    x, y = S.point_cell(pt[0], pt[1])
    w, s, ww, hh = rooms[rid]["rect"]
    return rid if (w <= x <= w + ww and s <= y <= s + hh) else None


def _room_at(C, rooms, pt):
    """The room of water whose rect, grown by END_REACH cells, holds a course's end (the nearest centre of those)."""
    x, y = S.point_cell(pt[0], pt[1])
    best, bd = None, 1e9
    for j in C.index.near(x, y, 2):
        if j in rooms:
            w, s, ww, hh = rooms[j]["rect"]
            if w - END_REACH <= x <= w + ww + END_REACH and s - END_REACH <= y <= s + hh + END_REACH:
                p = C.plate_by_id[j]
                d = math.hypot(p["ci"] - pt[0], p["cj"] - pt[1])
                if d < bd:
                    best, bd = j, d
    return best


def nearest_shapes(seeds, columns, rows):
    """Per point near a line the nearest sample by the warped distance less its half width: arrays pid (sorted), score (units), reach, half."""
    out_pid, out_score, out_reach, out_hw = [], [], [], []
    n = len(seeds["x"])
    if n == 0:
        z = np.zeros(0, np.int64)
        return z, np.zeros(0, np.float32), z, np.zeros(0, np.float32)
    for s0 in range(0, n, 20000):
        sl = slice(s0, s0 + 20000)
        sx, sy, shw, sr = seeds["x"][sl], seeds["y"][sl], seeds["hw"][sl], seeds["reach"][sl]
        R = int(math.ceil((shw.max() + BANK_BAND + BANK_NOISE0 + BANK_NOISE + BANK_NOISE2 + BANK_NOISE3 + 2 * WARP * UNIT + SWAY) / UNIT)) + 1
        off = np.arange(-R, R + 1)
        ox, oy = np.meshgrid(off, off)
        ox, oy = ox.ravel(), oy.ravel()
        qi = np.floor(sx + 0.5).astype(np.int64)[:, None] + ox[None, :]
        qj = np.floor(sy + 0.5).astype(np.int64)[:, None] + oy[None, :]
        ok = (qi >= 0) & (qi < columns) & (qj >= 0) & (qj < rows)
        wx = (mountain_noise(qi / 6.3 + 17.1, qj / 6.3 + 3.7) - 0.5) * 2 * WARP
        wy = (mountain_noise(qi / 6.3 + 5.9, qj / 6.3 + 29.3) - 0.5) * 2 * WARP
        d = np.hypot(qi + wx - sx[:, None], qj + wy - sy[:, None]) * UNIT - shw[:, None]
        keep = ok & (d < BANK_BAND + BANK_NOISE0 + BANK_NOISE + BANK_NOISE2 + BANK_NOISE3)
        out_pid.append((qj * columns + qi)[keep])
        out_score.append(d[keep].astype(np.float32))
        out_reach.append(np.broadcast_to(sr[:, None], d.shape)[keep])
        out_hw.append(np.broadcast_to(shw[:, None], d.shape)[keep].astype(np.float32))
    pid = np.concatenate(out_pid)
    score = np.concatenate(out_score)
    reach = np.concatenate(out_reach)
    hwv = np.concatenate(out_hw)
    order = np.lexsort((score, pid))
    pid, score, reach, hwv = pid[order], score[order], reach[order], hwv[order]
    first = np.ones(len(pid), bool)
    first[1:] = pid[1:] != pid[:-1]
    return pid[first], score[first], reach[first], hwv[first]


CLOSE_WIDTH = 2                 # points either way: a dry strip up to 2 * this - 1 wide inside one body's water, along a row or a column, is
CLOSE_DIAGONAL = 1              # that water (M1; ... along a diagonal). Wider (3 and 2, the census's reach) took 17 more fins but straightened
                                # the shores (straight_shores 307 -> 506); unblade_all's fin pass takes the rest (FIN_WAYS)



def protected_window(C, win, rooms, docks):
    """Points of the window the water may not take: other rooms' plates (not a bridge's: the river runs under its deck; not a dock's: its
    footprint is the water's) and the walked corridors of land rooms (not those to a bridge or a dock). Returns (plates, corridors)."""
    idx = S.objects_for_window(C, win)
    B, wet, _ = S.window_B(C, *win)
    owner, _, _, _ = S.raster_plates(C, win, idx["plates"], B, wet)
    prot = np.zeros(owner.shape, bool)
    stand = np.zeros(owner.shape, bool)
    water_plate = np.zeros(owner.shape, bool)
    y0, _, x0, _ = win
    Jw, Iw = np.meshgrid(np.arange(owner.shape[0]) + y0, np.arange(owner.shape[1]) + x0, indexing="ij")
    # a vessel in a cell of water (a ferry, a boat: 111275 Ferry in the Anduin) floats: its plate holds no land, its ways are the water's
    afloat_ids = set()
    for k in np.unique(owner[owner >= 0]):
        p = C.plates[int(k)]
        m = owner == k
        if p["id"] in rooms:
            water_plate |= m
        elif afloat(C, p, rooms):
            afloat_ids.add(p["id"])
        elif p.get("kind") != "bridge" and p["id"] not in docks:
            prot |= m
            # its stand round its middle is never given to the water (a ledge's small plate, 8207)
            stand |= m & (np.hypot(Iw - p["ci"], Jw - p["cj"]) <= STAND_KEEP)
    # (a way into or along the water -- a room of water's own, a ford's, a bridge's, a dock's -- is the water's to cross; every other walked
    # corridor stays dry: the user, 2026-10-18, 8199 Near a Fork: "The trail also almost breaks down in the water")
    free = set(rooms) | set(C.bridges) | set(docks) | afloat_ids
    land_cor = [k for k in idx["corridors"] if C.corridors[k]["a"] not in free and C.corridors[k]["b"] not in free]
    ctarget, _ = S.raster_corridors(C, win, land_cor, np.where(water_plate | prot, -1, owner))
    cor = ~np.isnan(ctarget) & ~water_plate & ~prot
    # every walked corridor but those onto a deck (a bridge's, a dock's, a vessel's: the water runs under them), with its profile: the water
    # takes a point of it only at that height (WALK_WET), and no bank rises on it
    decked = set(C.bridges) | set(docks) | afloat_ids
    walked = [k for k in idx["corridors"] if C.corridors[k]["a"] not in decked and C.corridors[k]["b"] not in decked]
    landed = [k for k in walked if C.corridors[k]["a"] not in rooms or C.corridors[k]["b"] not in rooms]
    walked = landed + [k for k in walked if k not in set(landed)]
    # (a swum way too steep for its kind, a climb, is the river's own: its cascades follow it, the water is not held off it)
    # (and one whose water falls by the rooms' names: the fall is the way)
    swum = [k for k in walked if C.corridors[k]["a"] in rooms and C.corridors[k]["b"] in rooms and not C.corridors[k].get("steep")
            and not _named_fall(rooms, C.corridors[k]["a"], C.corridors[k]["b"])]
    holes = np.where(water_plate | prot, -1, owner)
    walk, _ = S.raster_corridors(C, win, landed, holes)
    swim, _ = S.raster_corridors(C, win, swum, holes)
    tol = np.where(np.isnan(walk), WALK_SWIM, WALK_WET).astype(np.float32)
    walk = np.where(np.isnan(walk), swim, walk)
    walk = np.where(prot, np.nan, walk).astype(np.float32)
    return prot, cor, stand, walk, tol


def protected_digest(C, win, rooms, docks, memo=None):
    """A hash of everything protected_window() reads (FEAT.517 water: a window's piece is stamped with it, so that a window read back
    needs no raster): the window, its land B and wet (window_B()), the whole of each plate, corridor and cut object near it, the river
    courses near it (raster_plates()), and per plate and corridor end what decides its part (a room of water, a dock, a bridge, afloat,
    a named fall). `memo` {(kind, index): digest} keeps each object's hash for the run (an object lies in several windows)."""
    import hashlib
    from bake.surface_pieces import Hasher
    from bake.surface_tile import _value_bytes
    memo = {} if memo is None else memo
    idx = S.objects_for_window(C, win)
    B, wet, _ = S.window_B(C, *win)
    y0, y1, x0, x1 = win
    d = Hasher("protected", tuple(int(v) for v in win))
    put = d.chunk
    d.array(B)
    d.array(wet)
    for kind in ("plates", "corridors", "cuts"):
        objects = getattr(C, kind)
        put(kind.encode())
        for k in idx[kind]:
            got = memo.get((kind, k))
            if got is None:
                got = memo[(kind, k)] = hashlib.sha256(_value_bytes(objects[k])).digest()
            put(got)

    def floats(rid):
        got = memo.get(("afloat", rid))
        if got is None:
            got = memo[("afloat", rid)] = bool(afloat(C, C.plate_by_id[rid], rooms)) if rid in C.plate_by_id else False
        return got
    flags = []
    for k in idx["plates"]:
        p = C.plates[k]
        flags.append((p["id"], p["id"] in rooms, p["id"] in docks, p["id"] in C.bridges, floats(p["id"])))
    for k in idx["corridors"]:
        c = C.corridors[k]
        a, b = c["a"], c["b"]
        flags.append((a, b, a in rooms, b in rooms, a in docks, b in docks, a in C.bridges, b in C.bridges,
                      bool(_named_fall(rooms, a, b)) if a in rooms and b in rooms else False, floats(a), floats(b)))
    put(repr(flags).encode())
    if idx["plates"]:
        for n, rv in enumerate(getattr(C, "rivers", None) or ()):
            if not (rv["bbox"][2] < x0 - 4 or rv["bbox"][0] > x1 + 3 or rv["bbox"][3] < y0 - 4 or rv["bbox"][1] > y1 + 3):
                got = memo.get(("river", n))
                if got is None:
                    got = memo[("river", n)] = hashlib.sha256(_value_bytes(rv)).digest()
                put(got)
    return d.hexdigest()


def _protected_of(C, shared, win):  # (ctx.pmap_shared)
    return protected_window(C, win, shared["rooms"], shared["docks"])

VESSEL_WORDS = re.compile(r"\b(ferry|ferries|boats?|rafts?|ships?|barges?|canoes?|skiffs?|vessels?)\b", re.I)


def afloat(C, p, rooms):
    """Whether a plate is a vessel's standing in a room of water's cell (its words say ferry, boat ...)."""
    r = C.rooms.get(p["id"])
    if r is None or not VESSEL_WORDS.search(r.get("name", "")):
        return False
    return any(j in rooms and abs(C.plate_by_id[j]["ci"] - p["ci"]) < 4.0 and abs(C.plate_by_id[j]["cj"] - p["cj"]) < 4.0
               for j in C.index.near(r["cx"], r["cy"], 1))


def _rect_raster(rects, win):
    """The window's points inside any of the rects (cells w, s, ww, hh)."""
    y0, y1, x0, x1 = win
    m = np.zeros((y1 - y0, x1 - x0), np.float32)
    for w, s_, ww, hh in rects:
        i0, j1 = S.pt_of(w, s_)
        i1, j0 = S.pt_of(w + ww, s_ + hh)
        a, b = max(int(math.ceil(i0 - 1e-6)) - x0, 0), min(int(math.floor(i1 + 1e-6)) + 1 - x0, x1 - x0)
        c, d = max(int(math.ceil(j0 - 1e-6)) - y0, 0), min(int(math.floor(j1 + 1e-6)) + 1 - y0, y1 - y0)
        if a < b and c < d:
            m[c:d, a:b] = 1.0
    return m


LAKE_SIGMA = math.sqrt(3 * ((2 * LAKE_BLUR + 1) ** 2 - 1) / 12.0) * UNIT


def lake_field(body, win):
    """A lake body's signed distance (units, < 0 inside) over the window: its rooms' rects as one mask, blurred (three box passes), the shore
    where the blur reaches the share a step edge has LAKE_INSET plus a wandering LAKE_INSET_NOISE inside it; +inf away from it."""
    y0, y1, x0, x1 = win
    m = _rect_raster(body["rects"], win)
    if not m.any():
        return None
    phi = m
    for _ in range(3):
        phi = _box(phi, LAKE_BLUR)
    J, I = np.meshgrid(np.arange(y0, y1), np.arange(x0, x1), indexing="ij")
    inset = (LAKE_INSET + LAKE_INSET_NOISE * mountain_noise(I / 3.1 + 71.3, J / 3.1 + 5.9)
             + 2 * BANK_NOISE3 * (mountain_noise(I / 1.3 + 8.1, J / 1.3 + 44.2) - 0.5)).astype(np.float32)
    z = inset / LAKE_SIGMA
    c = 1.0 / (1.0 + np.exp(-1.702 * z))
    pdf = np.exp(-0.5 * z * z) / math.sqrt(2 * math.pi)
    sd = (c - phi) * (LAKE_SIGMA / pdf)
    sd = np.where(phi > 1e-3, sd, np.inf)
    # each of its rooms' middles is the lake's, NODE_HOLD round it (a corner room of a small lake, where the blur rounds the shore in)
    for ci, cj in body.get("middles", ()):
        sd = np.minimum(sd, np.hypot(I - ci, J - cj) * UNIT - NODE_HOLD)
    return sd.astype(np.float32)


def _field_arrays(pid, score, reach, hwv, columns):
    """The river lines' field at the points nearest_shapes() gave: (pid, pi, pj, sd_line, core_line, reach). Each point's own arithmetic
    (the banks' wander by its place, less on a narrow line; the line's middle always water), so any part of the map gives the same values."""
    pj, pi = pid // columns, pid % columns
    # the banks' wander (two scales), less on a narrow line
    wander = ((mountain_noise(pi / 11.0 + 9.0, pj / 11.0 + 52.0) - 0.5) * 2 * BANK_NOISE0
              + (mountain_noise(pi / 4.5 + 41.0, pj / 4.5 + 13.0) - 0.5) * 2 * BANK_NOISE
              + (mountain_noise(pi / 2.1 + 3.0, pj / 2.1 + 77.0) - 0.5) * 2 * BANK_NOISE2
              + (mountain_noise(pi / 1.3 + 61.0, pj / 1.3 + 5.0) - 0.5) * 2 * BANK_NOISE3).astype(np.float32)
    wander *= np.minimum(1.0, 0.25 * hwv).astype(np.float32)
    wander = np.clip(wander, -0.6 * hwv, 0.6 * hwv)
    core_line = score <= -CORE_SHARE * hwv
    # the line's middle is always water, whatever the wander
    sd_line = np.where(core_line, np.minimum(score - wander, -0.1), score - wander).astype(np.float32)
    return pid, pi, pj, sd_line, core_line, reach


class LineField:
    """The river lines' nearest-shape field (nearest_shapes(), _field_arrays()), the whole map's at once (`whole`) or a window's from the
    samples that reach it alone (near(): every sample within its band, its half width and the warp of the window, in the samples' order, so
    a tie between two samples falls as over the whole map): the same values either way (FEAT.517 water: a change solves its windows only)."""

    def __init__(self, seeds, columns, rows, whole):
        self.seeds, self.columns, self.rows = seeds, columns, rows
        hw_most = float(seeds["hw"].max()) if len(seeds["x"]) else 0.0
        band = BANK_BAND + BANK_NOISE0 + BANK_NOISE + BANK_NOISE2 + BANK_NOISE3
        self.pad = int(math.ceil((band + hw_most) / UNIT + 2 * WARP)) + 2
        self.whole = _field_arrays(*nearest_shapes(seeds, columns, rows), columns) if whole else None

    def near(self, win):
        """The samples (indices, in order) whose field can reach the rect `win` (y0, y1, x0, x1)."""
        y0, y1, x0, x1 = win
        x, y = self.seeds["x"], self.seeds["y"]
        return np.nonzero((x >= x0 - self.pad) & (x < x1 + self.pad) & (y >= y0 - self.pad) & (y < y1 + self.pad))[0]

    def window(self, win):
        """(ii, jj, sd_line, core_line, reach) of the points of the rect `win` near a line, in the whole map's point order."""
        y0, y1, x0, x1 = win
        if self.whole is not None:
            pid, pi, pj, sd, core, reach = self.whole
            a, b = np.searchsorted(pid, y0 * self.columns), np.searchsorted(pid, y1 * self.columns)
            ii, jj = pi[a:b], pj[a:b]
            m = (ii >= x0) & (ii < x1)
            return ii[m], jj[m], sd[a:b][m], core[a:b][m], reach[a:b][m]
        sub = self.near(win)
        pid, score, reach, hwv = nearest_shapes({k: v[sub] for k, v in self.seeds.items()}, self.columns, self.rows)
        pj, pi = pid // self.columns, pid % self.columns
        m = (pj >= y0) & (pj < y1) & (pi >= x0) & (pi < x1)
        pid, pi, pj, sd, core, reach = _field_arrays(pid[m], score[m], reach[m], hwv[m], self.columns)
        return pi, pj, sd, core, reach

    def candidates(self):
        """The windows (ty, tx) a sample's field reaches (a superset of those whose core holds line water)."""
        x, y = self.seeds["x"], self.seeds["y"]
        out = set()
        for a0, a1, b0, b1 in zip(((y - self.pad) // WIN).astype(int).tolist(), ((y + self.pad) // WIN).astype(int).tolist(),
                                  ((x - self.pad) // WIN).astype(int).tolist(), ((x + self.pad) // WIN).astype(int).tolist()):
            for ty in range(max(a0, 0), a1 + 1):
                for tx in range(max(b0, 0), b1 + 1):
                    out.add((ty, tx))
        return out


def line_windows(lines, rows, columns, pieces, say):
    """The windows whose core holds a point of a river line's water (sd_line < 0): the whole map's field's, or with pieces (kind
    water_lines) each candidate window's flag read back where the samples reaching its core hash the same, else computed from them."""
    if pieces is None:
        pid, pi, pj, sd, _core, _reach = lines.whole
        return set(zip((pj[sd < 0] // WIN).tolist(), (pi[sd < 0] // WIN).tolist()))
    from bake import water_pieces as wp
    kept = pieces.kept(wp.KIND_LINES)
    code = wp.code_of("bake.water_bake")
    out, solved = set(), 0
    for ty, tx in sorted(lines.candidates()):
        core = (ty * WIN, min((ty + 1) * WIN, rows), tx * WIN, min((tx + 1) * WIN, columns))
        if core[0] >= core[1] or core[2] >= core[3]:
            continue
        sub = lines.near(core)
        d = wp.Hasher(wp.VERSION, code, "lines", core)
        for name in ("x", "y", "hw"):
            d.array(lines.seeds[name][sub])
        digest = d.hexdigest()
        key = wp.window_key(ty, tx)
        got = wp.unwrap(kept.get(key), digest)
        if got is None:
            solved += 1
            got = b"1" if (lines.window(core)[2] < 0).any() else b"0"
        pieces.put(wp.KIND_LINES, key, wp.wrap(digest, got))
        if got == b"1":
            out.add((ty, tx))
    say("  water: line windows %d, %d computed, %d read back" % (len(out), solved, len(lines.candidates()) - solved))
    return out


def water_reaches(C, h, say=print, pieces=None):
    """The water stage, in place on h (float32 rows x columns). Returns {"runs" (int32 n x 4), "document" (water.json), "label", "records"
    (the reach records by key), "windows", "change_log"}. `pieces` (bake/surface_pieces.Pieces): the windows, line flags and reach records
    as pieces of the store (bake/water_pieces.py), read back where their inputs hash the same; None: everything computed."""
    rows, columns = h.shape
    P = plan(C, h, say)
    rooms, reaches, reach_of, seeds, bodies, docks = P["rooms"], P["reaches"], P["reach_of"], P["seeds"], P["bodies"], P["docks"]
    if not reaches:
        C.solved_water = {} if pieces is not None else None
        return {"runs": np.zeros((0, 4), np.int32), "document": {"schema": 1, "reaches": [], "steps": [], "rooms": {}}, "records": {}, "windows": [],
                "change_log": []}
    levels = np.array([r["level"] for r in reaches], np.float32)
    kinds = [r["kind"] for r in reaches]
    # the marshes' water shares from their words (FEAT.93)
    marsh_shares = {str(i): v["share"] for i, v in marsh.listing(C.rooms).items()}
    bed_most = np.array([BED_MOST[k] for k in kinds], np.float32)
    from bake import water_pieces as wp
    kept = pieces.kept(wp.KIND_WINDOW) if pieces is not None else None
    # the river lines' field: the whole map's at once without pieces or on an empty store, else each solved window's from its samples
    lines = LineField(seeds, columns, rows, whole=not kept)
    occupied = line_windows(lines, rows, columns, pieces, say)
    for b in bodies:
        i0, j0, i1, j1 = b["bbox"]
        for ty in range(max(int(j0) // WIN, 0), int(j1) // WIN + 1):
            for tx in range(max(int(i0) // WIN, 0), int(i1) // WIN + 1):
                occupied.add((ty, tx))
    for z in P["open_sides"] + P["cliff_feet"]:
        i0, j0, i1, j1 = z["bbox"]
        for ty in range(max(j0 // WIN, 0), j1 // WIN + 1):
            for tx in range(max(i0 // WIN, 0), i1 // WIN + 1):
                occupied.add((ty, tx))
    rect_rooms = [tuple(r["rect"]) for r in rooms.values()] + [d["rect"] for d in docks.values()]
    # every plated room's rect but the rooms of water's (an open side's water never runs into another room)
    other_rects = rect_rooms + [tuple(r["rect"]) for i, r in C.rooms.items() if i not in rooms and "rect" in r and i in C.plate_by_id]; rimmed_rects = OS.rimmed(other_rects)  # noqa: E702
    stats = collections.Counter()
    marsh_steps = collections.defaultdict(collections.Counter)     # per marsh room: its rect's points through the shape's steps (marsh.guard())
    final = np.zeros((rows, columns), np.int32)
    # the open sides' aprons (D3): the land there may lie under the water beside it (the sea's floor; the checks know it)
    P["open_apron"] = np.zeros((rows, columns), bool)
    wins = {(ty, tx): (max(ty * WIN - MARGIN, 0), min((ty + 1) * WIN + MARGIN, rows), max(tx * WIN - MARGIN, 0), min((tx + 1) * WIN + MARGIN, columns))
            for ty, tx in sorted(occupied)}
    # (protected_window() reads no array of this stage: every window's ahead, over the workers)
    if kept:
        # with pieces, a window's protected points are hashed by what they read (protected_digest()) and rastered only where it is solved
        protected = {}
    else:
        protected = dict(zip(wins.values(), S.ctx.pmap_shared(_protected_of, wins.values(), S.ctx.machine_workers(), {"rooms": rooms, "docks": docks})))
    C.solved_water = {} if pieces is not None else None
    inputs_of = WindowInputs(C, P, reaches, levels, bed_most, rooms, marsh_shares, lines, rect_rooms, other_rects, rimmed_rects, columns, MARGIN,
                             marsh.BLEND, S.pt_of) if kept is not None else None
    read_back = 0
    memo = {}

    def solve_window(ty, tx, win, steps_here):
        """One window (WIN points and MARGIN round it) on h as the windows before left it: its core's land, label (handle + 1) and open
        apron, or None (no water in it)."""
        y0, y1, x0, x1 = win
        H, W = y1 - y0, x1 - x0
        land = h[y0:y1, x0:x1].astype(np.float32).copy()
        sdw = np.full((H, W), np.inf, np.float32)
        kw = np.full((H, W), -1, np.int64)
        corew = np.zeros((H, W), bool)
        line_core = corew
        ii, jj, sd_w, core_w, reach_w = lines.window(win)
        if len(ii):
            ii, jj = ii - x0, jj - y0
            sdw[jj, ii] = sd_w
            kw[jj, ii] = reach_w
            corew[jj, ii] = core_w
        # (a river line's own middle: the water's even on a walk)
        line_core = corew.copy()
        Jl, Il = np.meshgrid(np.arange(y0, y1), np.arange(x0, x1), indexing="ij")
        on_line = np.isin(Il % FINE, (FINE - 1, 0)) | np.isin(Jl % FINE, (FINE - 1, 0))
        for body in bodies:
            bi0, bj0, bi1, bj1 = body["bbox"]
            if bi1 < x0 - MARGIN or bi0 > x1 + MARGIN or bj1 < y0 - MARGIN or bj0 > y1 + MARGIN:
                continue
            f = lake_field(body, win)
            if f is None:
                continue
            take = f < sdw
            sdw = np.where(take, f, sdw)
            kw = np.where(take, body["reach"], kw)
            # a lake is one flat body: inside its own rooms the water is the land's master (carved down to its bed), however high the solve
            # left a room of it (Mirrormere: 16465 at 61.2 and 16466 at 65.3 in a lake at 55.75); its shore is the blurred outline
            inner = (_rect_raster([tuple(rooms[i]["rect"]) for i in body["rooms"]], win) > 0) if body.get("rooms") else np.zeros((H, W), bool)
            corew = np.where(take, (f < -3.0) | (inner & (f < -np.where(on_line, 2 * LINE_PUSH, 0.0))), corew)
        # an open side (D3): the room's water from its middle out over the side, a wandering OPEN_REACH past it, never into another room's
        # rect; it is the water's whatever the line or the lake's inset said (no shore, so no strip of land, between the room and the sea)
        open_apron = np.zeros((H, W), bool); sdw, kw, corew = sea_cliffs.foot_water(P["cliff_feet"], (y0, y1, x0, x1), C.box, FINE, sdw, kw, corew, stats)  # noqa: E702  (a sea cliff's foot: no beach)
        sea_apron = np.full((H, W), np.nan, np.float32)        # a sea side's apron: the sea's level there (low land laid under it below)
        zones = [z for z in P["open_sides"] if z["bbox"][2] >= x0 and z["bbox"][0] < x1 and z["bbox"][3] >= y0 and z["bbox"][1] < y1]
        if zones:
            Jz, Iz = np.meshgrid(np.arange(y0, y1), np.arange(x0, x1), indexing="ij")
            wander = mountain_noise(Iz / 3.7 + 17.3, Jz / 3.7 + 91.1)
            reach_out = (OS.OPEN_REACH + OS.OPEN_REACH_NOISE * wander).astype(np.float32)
            # the sea's water runs out over the room's ground's blend on the land past the side (the strip of earth, FIX.271)
            sea_out = OS.sea_reach_units(Iz, Jz)
            others = _rect_raster(other_rects, win) > 0
            for z in zones:
                own = _rect_raster([z["rect"]], win) > 0
                free_z = ~(others & ~own)
                fz = OS.zone_field(Iz, Jz, z["rect"], z["side"], C.box, FINE, sea_out if z["sea"] else reach_out).astype(np.float32)
                fz = np.where(free_z, fz, np.inf)
                take = fz < np.minimum(sdw, 0.0)
                sdw = np.where(take, fz, sdw)
                kw = np.where(take, z["reach"], kw)
                corew |= take & (fz < -1.0)
                apron_z = OS.apron(Iz, Jz, z["rect"], z["side"], C.box, FINE, z["sea"]) & free_z
                open_apron |= apron_z
                if z["sea"]:
                    sea_apron = np.where(apron_z, levels[z["reach"]], sea_apron)
            stats["open_side_points"] += int(open_apron.sum())
        # every swum room of water's middle is its own reach's water, NODE_HOLD round it, whatever line runs by or into it (16466 Mirrormere, where
        # the Dimrill Stair's stream comes in; a river room's middle the next rapid's reach reached): a swimmer stands at its reach's level
        near_mid = [m for m in P["middles"] if x0 - 3 <= m[0] < x1 + 3 and y0 - 3 <= m[1] < y1 + 3]
        waded = np.zeros((H, W), bool)
        if near_mid:
            Jm, Im = np.meshgrid(np.arange(y0, y1), np.arange(x0, x1), indexing="ij")
            for ci, cj, k, shallow in near_mid:
                mid = np.hypot(Im - ci, Jm - cj) * UNIT <= NODE_HOLD
                sdw = np.where(mid, np.minimum(sdw, -NODE_HOLD), sdw)
                kw = np.where(mid, k, kw)
                corew |= mid
                if shallow:
                    waded |= mid
        if not (sdw < 0).any():
            return None
        levw = np.where(kw >= 0, levels[np.maximum(kw, 0)], np.nan).astype(np.float32)
        # the shore never runs on a cell's line: the two rows (columns) of points either side of a line stand LINE_PUSH further out of the
        # water's shape, so its edge crosses there, never lies along it (a river's straight row of rooms: the shape's edge a constant way off
        # the line through their middles, 19 runs on a line in bake4)
        sdw = np.where(on_line & ~corew & (np.abs(sdw) < 2 * LINE_PUSH), sdw + LINE_PUSH, sdw).astype(np.float32)
        prot, cor, stand, walk, walk_tol = protected.pop(win)
        on_walk = ~np.isnan(walk)
        rect_any = _rect_raster(rect_rooms, win) > 0
        # under a bridge's deck over the water the water is the land's master (the deck is the bridge's model over it)
        under_deck = _rect_raster(P["under_decks"], win) > 0
        Jw, Iw = np.meshgrid(np.arange(y0, y1), np.arange(x0, x1), indexing="ij")
        # another room's plate is held but for a wandering rim (its edge on the cell's line is no shore)
        give = PLATE_GIVE_LEAST + (PLATE_GIVE_MOST - PLATE_GIVE_LEAST) * mountain_noise(Iw / 5.3 + 2.9, Jw / 5.3 + 61.7).astype(np.float32)
        prot = prot & ((_depth_in(prot, PLATE_GIVE_MOST + 1.0) > give) | stand)
        # a walked corridor of the land stays dry, with a wandering bank beside it (not over a line's middle)
        bank_w = CORRIDOR_BANK + (CORRIDOR_BANK_MOST - CORRIDOR_BANK) * mountain_noise(Iw / 4.1 + 13.3, Jw / 4.1 + 7.1).astype(np.float32)
        cor_bank = _depth_in(~cor, CORRIDOR_BANK_MOST + 1.0) <= bank_w
        # a walk's point is water only at its own height (a room's middle, its stand, is always its water)
        mid_any = np.zeros((H, W), bool)
        if near_mid:
            for ci, cj, k, shallow in near_mid:
                mid_any |= np.hypot(Iw - ci, Jw - cj) * UNIT <= NODE_HOLD
        off_walk = on_walk & ~mid_any & ~(line_core & (walk_tol > WALK_WET)) & ~(np.abs(levw - np.where(on_walk, walk, 0.0)) <= walk_tol)
        stats["walk_points_kept_dry"] += int((off_walk & (sdw < 0)).sum())
        wet = (sdw < 0) & ~prot & ~cor & ~(cor_bank & ~corew) & ~off_walk
        steps_at = {"shape": sdw < 0, "held_walked": wet.copy()}
        # a line's wander past its rooms onto land standing well over its level is not water (no carving into a cliff); its middle always is
        over = SHAPE_OVER_LEAST + (SHAPE_OVER - SHAPE_OVER_LEAST) * mountain_noise(Iw / 3.7 + 23.9, Jw / 3.7 + 4.1).astype(np.float32)
        over = over + np.clip(-sdw - 0.5, 0.0, SHAPE_CARVE_MOST / SHAPE_CARVE) * SHAPE_CARVE
        high = wet & ~corew & ~under_deck & (land > levw + np.where(rect_any, over, SHAPE_OVER))
        stats["shape_high"] += int(high.sum())
        wet &= ~high
        steps_at["high"] = wet.copy()
        # a marsh's water only where its words say (FEAT.93, bake/marsh.py): the rest of a marsh room is wet ground, in patches that wander
        # over the whole marsh, its middle no different (no "buttoned in" look). Kept out of the closing below, which would fill the
        # ground between its pools.
        marsh_dry, marsh_ids, marsh_rects = marsh.window_dry(rooms, marsh_shares, S.pt_of, x0, x1, y0, y1, Iw, Jw)
        stats["marsh_dry"] = stats.get("marsh_dry", 0) + int((marsh_dry & wet).sum())
        wet &= ~marsh_dry
        steps_at["marsh_noise"] = wet.copy()
        # the water stays off a drop it cannot be held at: where a dry point beside it is another room's ground lower than its level, or free
        # land more than LEVEE_MOST under it, the water points beside it are taken back (never the line's middle)
        for _ in range(6):
            lev = np.where(wet, levw, np.nan)
            need = np.full((H, W), -np.inf, np.float32)
            for dy, dx in N8:
                nl = shift(lev, dy, dx, np.nan)
                need = np.where(~np.isnan(nl), np.maximum(need, nl), need)
            # (a walk's bank rises at most its tolerance over the walk: below)
            held = prot | cor
            walk_lift = np.where(on_walk & ~held, np.where(on_walk, walk, 0.0) + walk_tol, np.inf)
            bad = ~wet & np.isfinite(need) & ((held & (land < need - 0.02)) | (on_walk & ~held & (np.maximum(land, walk_lift) < need - 0.02))
                                              | (~held & ~on_walk & (land < need - LEVEE_MOST)))
            back = _dilate(bad) & wet & ~corew
            if not back.any():
                break
            stats["kept_off_drops"] += int(back.sum())
            wet &= ~back
        steps_at["kept_off_drops"] = wet.copy()
        if marsh_ids:
            stats["marsh_guard"] += marsh.guard(wet, kw, levw, Iw, Jw, marsh_ids, marsh_rects, marsh_dry, prot | cor, rooms, reach_of, levels,
                                                steps_at, steps_here, (ty * WIN, (ty + 1) * WIN, tx * WIN, (tx + 1) * WIN))
        # M1 (TERRAIN-METHOD 5.6): the label closed, so that no dry point stands inside a body: a free dry strip as wide as the census
        # sees (CLOSE_WIDTH), with the same shape's water on both sides of it along a row, a column or a diagonal, is that water (its bed carved
        # below); never a plate, a corridor, a walk or a corridor's bank
        free = ~wet & ~prot & ~cor & ~on_walk & ~(cor_bank & ~corew) & ~marsh_dry
        shut = np.zeros((H, W), bool)
        fill = np.full((H, W), -1, np.int64)
        kwet = np.where(wet, kw, -1)
        for dy, dx, most in ((0, 1, CLOSE_WIDTH), (1, 0, CLOSE_WIDTH), (1, 1, CLOSE_DIAGONAL), (1, -1, CLOSE_DIAGONAL)):
            for k in range(1, 2 * most):
                for a in range(0, k):
                    left_k = shift(kwet, (a + 1) * dy, (a + 1) * dx, -1)
                    right_k = shift(kwet, -(k - a) * dy, -(k - a) * dx, -1)
                    m = free & ~shut & (left_k >= 0) & (left_k == right_k)
                    fill = np.where(m, left_k, fill)
                    shut |= m
        stats["label_closed"] = stats.get("label_closed", 0) + int(shut.sum())
        kw = np.where(shut, fill, kw)
        levw = np.where(shut, levels[np.maximum(fill, 0)], levw).astype(np.float32)
        wet |= shut
        lab = np.where(wet, kw + 1, 0).astype(np.int32)
        lev = np.where(wet, levw, np.nan).astype(np.float32)
        # the bed: deeper with the distance in from the shore (the signed distance near it, the points' own further in), a little blurred
        dist = np.full((H, W), (BED_REACH + 1) * UNIT, np.float32)
        dry = ~wet
        for dy in range(-BED_REACH, BED_REACH + 1):
            for dx in range(-BED_REACH, BED_REACH + 1):
                r = math.hypot(dx, dy)
                if r == 0 or r > BED_REACH:
                    continue
                dist = np.where(wet & shift(dry, dy, dx, False), np.minimum(dist, r * UNIT), dist)
        e = np.maximum(np.where(np.isfinite(sdw), -sdw, 0.0), dist - UNIT)
        e = np.maximum(e, 0.0)
        lk = np.maximum(kw, 0)
        depth = np.maximum(BED_EDGE + BED_SLOPE * (e - SHORE_BAND), BED_EDGE)
        depth = np.minimum(depth, np.maximum(bed_most[lk], BED_EDGE)).astype(np.float32)
        wf = wet.astype(np.float32)
        blurred = depth
        for _ in range(2):
            num = sum(shift(np.where(wet, blurred, 0.0), dy, dx, 0.0) for dy, dx in N8 + ((0, 0),))
            den = sum(shift(wf, dy, dx, 0.0) for dy, dx in N8 + ((0, 0),))
            blurred = np.where(wet, num / np.maximum(den, 1.0), blurred)
        depth = np.where(e < SHORE_BAND, depth, np.maximum(blurred, BED_EDGE)).astype(np.float32)
        target = lev - depth
        # where two reaches meet, the bed runs on at the lower one's (no land poking through the lower water at a fall's foot)
        lower = target.copy()
        for dy, dx in N8:
            nt = shift(target, dy, dx, np.nan)
            nk = shift(lab, dy, dx, 0)
            lower = np.where(wet & (nk > 0) & (nk != lab) & (nt < lower), nt, lower)
        target = np.where(wet, lower, target)
        carved = wet & (land > target)
        stats["carved"] += int(carved.sum())
        land = np.where(wet, np.minimum(land, f16_down(target)), land)
        # the shore band itself follows the signed distance both ways (a bed already deeper, a bank already higher, would keep the old
        # land's line: the solve's straight channel), within SHORE_SET of what it was
        shore_in = wet & (sdw > -SHORE_BAND) & (np.abs(land - f16_down(target)) < SHORE_SET)
        land = np.where(shore_in, f16_down(target), land)
        # a shallow's middle: waded just under its water; a room under the water lies on the bed (fall_beds.under_water_bed(), 110719 Sunken Wreck)
        land = fall_beds.under_water_bed(np.where(waded & wet, f16_down(lev - SHORE_LEAST), land), C, wet, lambda r: _rect_raster(r, win), lev, stats)
        # the banks: the land just outside rises from the level along the signed distance, so the land meets the water on the curve
        # sd = 0 (not on the lattice's line); raised where free, at most LEVEE_MOST (the line's middle beside it: as far as it takes)
        need = np.full((H, W), -np.inf, np.float32)
        near_core = np.zeros((H, W), bool)
        for dy, dx in N8:
            nl = shift(lev, dy, dx, np.nan)
            need = np.where(~np.isnan(nl), np.maximum(need, nl), need)
            near_core |= shift(corew & wet, dy, dx, False)
        need2 = need.copy()
        for dy in range(-2, 3):
            for dx in range(-2, 3):
                nl = shift(lev, dy, dx, np.nan)
                need2 = np.where(~np.isnan(nl), np.maximum(need2, nl), need2)
        band = ~wet & ~prot & ~cor & ~open_apron & np.isfinite(need2) & ((sdw < BANK_BAND) | np.isfinite(need))
        lvl = np.where(np.isfinite(need), need, need2)
        rise = f16_up(lvl + SHORE_LEAST + SHORE_K * np.maximum(np.where(np.isfinite(sdw), sdw, BANK_BAND), 0.25))
        # on a walk the bank only holds the water (just over its level where the walk lies under it: within the walk's tolerance, as the take-back
        # above leaves it but at a line's middle), no sloped levee: the walk keeps its profile
        rise = np.where(band & on_walk, np.where(np.isfinite(need), f16_up(need + 0.02), -np.inf), rise)
        ok = band & ((land > lvl - LEVEE_MOST) | near_core | on_walk)
        stats["levee"] += int((ok & (land < rise)).sum())
        land = np.where(ok, np.maximum(land, rise), land)
        shore_out = ok & ~on_walk & (np.where(np.isfinite(sdw), sdw, BANK_BAND) < SHORE_BAND + UNIT) & (land - rise < SHORE_SET)
        land = np.where(shore_out, rise, land)
        stats["bank_sunk"] += int((~wet & np.isfinite(need) & (prot | cor) & (land < need - 0.02)).sum())
        # past the sea's water in a sea side's apron the low land lies under the sea (OS.SEA_LOW_LAND, SEA_FLOOR_UNDER; 104356, 104361 west: 0.5-0.6
        # over it), and past every room's ground (OS.rimmed(), the check's region) any land: no spit of a raised sea cliff's ground (FIX.617)
        low = ~wet & ~prot & ~cor & np.isfinite(sea_apron) & ((land < sea_apron + OS.SEA_LOW_LAND) | (np.isfinite(sea_apron).any() and ~(_rect_raster(rimmed_rects, win) > 0)))
        stats["sea_apron_let_down"] += int(low.sum())
        land = np.where(low, np.minimum(land, f16_down(sea_apron - OS.SEA_FLOOR_UNDER)), land)
        land = S.unblade(land, prot | cor | on_walk | wet | np.isfinite(need)).astype(np.float32)
        a0, a1 = ty * WIN - y0, min((ty + 1) * WIN, rows) - y0
        b0, b1 = tx * WIN - x0, min((tx + 1) * WIN, columns) - x0
        stats["corridor_points_under_water"] += int((cor & (lab > 0))[a0:a1, b0:b1].sum())
        if DEBUG is not None:
            DEBUG.setdefault("prot", np.zeros((rows, columns), np.uint8))[y0 + a0:y0 + a1, x0 + b0:x0 + b1] = (prot + 2 * cor)[a0:a1, b0:b1]
            DEBUG.setdefault("sd", np.full((rows, columns), np.inf, np.float32))[y0 + a0:y0 + a1, x0 + b0:x0 + b1] = sdw[a0:a1, b0:b1]
            DEBUG.setdefault("walk", np.full((rows, columns), np.nan, np.float32))[y0 + a0:y0 + a1, x0 + b0:x0 + b1] = walk[a0:a1, b0:b1]
            DEBUG.setdefault("levw", np.full((rows, columns), np.nan, np.float32))[y0 + a0:y0 + a1, x0 + b0:x0 + b1] = levw[a0:a1, b0:b1]
        return land[a0:a1, b0:b1].copy(), lab[a0:a1, b0:b1].copy(), open_apron[a0:a1, b0:b1].copy()

    for (ty, tx), win in wins.items():
        digest = inputs_of.digest(ty, tx, win, h, protected_digest(C, win, rooms, docks, memo)) if kept is not None else None
        if digest is not None:
            got = decode_window(wp.unwrap(kept.get(window_key(ty, tx)), digest), win)
            if got is not None:
                out, st, ms = got[0], got[1], got[2]
                if out is not None:
                    out = (out[0], inputs_of.handles(out[1], out[3]), out[2])
                protected.pop(win, None)
                read_back += 1
                pieces.live_key(wp.KIND_WINDOW, window_key(ty, tx))
        if digest is None or got is None:
            before = collections.Counter(stats)
            ms = collections.defaultdict(collections.Counter)
            if win not in protected:
                protected[win] = protected_window(C, win, rooms, docks)
            out = solve_window(ty, tx, win, ms)
            st = {k: v - before.get(k, 0) for k, v in stats.items() if k not in before or v != before[k]}
            if digest is not None:
                C.solved_water[window_key(ty, tx)] = 1
                pieces.put(wp.KIND_WINDOW, window_key(ty, tx), wp.wrap(digest, encode_window(win, out, st, ms, [r["key"] for r in reaches])))
        else:
            for k_, v_ in st.items():
                stats[k_] += v_
        for rid_, c_ in ms.items():
            marsh_steps[rid_].update(c_)
        if out is not None:
            land_c, lab_c, apron_c = out
            a0, a1 = ty * WIN, min((ty + 1) * WIN, rows)
            b0, b1 = tx * WIN, min((tx + 1) * WIN, columns)
            h[a0:a1, b0:b1] = land_c
            final[a0:a1, b0:b1] = lab_c
            P["open_apron"][a0:a1, b0:b1] |= apron_c
    if kept is not None:
        say("  water: %d of %d windows solved, %d read back as pieces" % (len(wins) - read_back, len(wins), read_back))
    records = {r["key"]: reach_record(r) for r in reaches}
    change_log = wp.put_records(pieces, records) if pieces is not None else []
    cores = Cores(wins, rows, columns)
    final, reaches, reach_of, levels, mapping = merge_levels(final, reaches, reach_of, levels, cores)
    P["seed_reach"] = mapping[seeds["reach"] + 1] - 1
    sills = find_steps(final, levels, cores)
    doc = documents(C, h, final, reaches, reach_of, levels, P["courses"], stats, say, sills, P, docks, cores)
    # per marsh room, its rect's points left water after each of the shape's steps (marsh.guard(); the 57 marsh reaches of 0 points, 2026-11-12)
    doc["marsh_steps"] = {rid: dict(sorted(c.items())) for rid, c in sorted(marsh_steps.items(), key=lambda kv: int(kv[0]))}
    stats["sheet_bed_lowered"] = water_verdict.sheet_beds(h, final, doc, pieces=pieces)
    # the open sides (D3) as the bake leaves them here: no land over the room's water along the side (verify reads the final grid again)
    level_of = {r["id"]: r["level"] for r in doc["reaches"]}
    doc["checks"]["open_sides"] = len(P["open_sides"])
    doc["checks"]["sea_apron"] = OS.SEA_APRON
    sided = [(z["room"], z["side"], z["rect"], float(level_of[doc["rooms"][z["room"]]])) for z in P["open_sides"]
             if doc["rooms"].get(z["room"]) in level_of]
    # (and past a side of the sea's water, no land over the sea out to its apron's end: FIX.298's spikes stood 15 units out)
    plated = [tuple(r["rect"])[:4] for i, r in C.rooms.items() if "rect" in r and i in C.plate_by_id]
    doc["checks"]["open_sides_over_water"] = OS.strip_faults(h, C.box, sided, FINE) + OS.sea_faults(
        h, C.box, [item for item, z in zip(sided, [z for z in P["open_sides"] if doc["rooms"].get(z["room"]) in level_of]) if z["sea"]], FINE,
        plated)
    # the sea (FIX.271): every hand's room of the sea in a reach of the sea's water, at the sea's level
    sea_level = float(f16(getattr(C, "sea_level", OS.SEA_LEVEL)))
    sea_of = {r["id"]: r for r in doc["reaches"] if r.get("sea")}
    doc["checks"]["sea_reaches"] = len(sea_of)
    doc["checks"]["sea_rooms_not_at_sea"] = sorted(
        (i for i in getattr(C, "sea_rooms", None) or () if i in doc["rooms"] and (doc["rooms"][i] not in sea_of
                                                                                 or abs(sea_of[doc["rooms"][i]]["level"] - sea_level) > 1e-3)), key=int)
    runs = water_model.runs_of(final)
    say("  water: %d reaches, %d points, %d carved, %d levee points, %d bank points of other rooms under the water, %d steps (%s), checks %s" % (
        len(reaches), int((final > 0).sum()), stats["carved"], stats["levee"], stats["bank_sunk"], len(doc["steps"]),
        dict(collections.Counter(s["kind"] for s in doc["steps"])), json.dumps(doc["checks"])))
    return {"runs": runs, "document": doc, "label": final, "records": records, "windows": [window_key(ty, tx) for ty, tx in wins], "change_log": change_log}


class Cores:
    """The windows' cores the water pass wrote (WIN points square on the grid's own lattice; every water point lies in one): the passes after
    the windows read them, each with a halo, never the whole map (FEAT.517 water: their cost follows the water, not the map). Each
    pair or neighbour of points is read once, from the core of its first point (or of its second where the first lies in no core)."""

    def __init__(self, keys, rows, columns):
        self.keys, self.rows, self.columns = set(keys), rows, columns

    def rects(self):
        for ty, tx in sorted(self.keys):
            a0, a1, b0, b1 = ty * WIN, min((ty + 1) * WIN, self.rows), tx * WIN, min((tx + 1) * WIN, self.columns)
            if a0 < a1 and b0 < b1:
                yield ty, tx, a0, a1, b0, b1

    def has(self, j, i):
        return 0 <= j < self.rows and 0 <= i < self.columns and (j // WIN, i // WIN) in self.keys

    def block(self, arr, a0, a1, b0, b1, fill, halo=1):
        """arr[a0 - halo:a1 + halo, b0 - halo:b1 + halo], `fill` beyond the grid."""
        out = np.full((a1 - a0 + 2 * halo, b1 - b0 + 2 * halo), fill, arr.dtype)
        ya, yb, xa, xb = max(a0 - halo, 0), min(a1 + halo, self.rows), max(b0 - halo, 0), min(b1 + halo, self.columns)
        out[ya - a0 + halo:yb - a0 + halo, xa - b0 + halo:xb - b0 + halo] = arr[ya:yb, xa:xb]
        return out


def merge_levels(final, reaches, reach_of, levels, cores):
    """Reaches side by side at one level are one (two sheets at one height would be drawn over each other). `final` holds this run's
    working handles (index + 1 into `reaches`); the merged reach takes its members' least key (key_order()), and its number is
    number_reaches()'s: nothing here or after reads a handle's place as a number. Returns (final in numbers, reaches in number order, reach_of
    {room: number - 1}, levels, mapping handle -> number)."""
    union = UnionFind()
    for _ty, _tx, a0, a1, b0, b1 in cores.rects():
        B = cores.block(final, a0, a1, b0, b1, 0)
        H, W = a1 - a0, b1 - b0
        p = B[1:1 + H, 1:1 + W]
        for dy, dx in ((0, 1), (1, 0), (1, 1), (1, -1)):
            q = B[1 + dy:1 + dy + H, 1 + dx:1 + dx + W]
            m = (p > 0) & (q > 0) & (p != q)
            if not m.any():
                continue
            for u, v in np.unique(np.stack([p[m], q[m]], 1), axis=0).tolist():
                if levels[u - 1] == levels[v - 1]:
                    union.join(u, v)
    n = len(reaches)
    members = collections.defaultdict(list)
    for k in range(n):
        members[union.find(k + 1)].append(k)
    groups = [sorted(ms, key=lambda k: key_order(reaches[k]["key"])) for ms in members.values()]
    number = number_reaches(reaches[ms[0]]["key"] for ms in groups)
    groups.sort(key=lambda ms: number[reaches[ms[0]]["key"]])
    mapping = np.zeros(n + 1, np.int32)
    out = []
    for ms in groups:
        e = dict(reaches[ms[0]])
        for k in ms:
            mapping[k + 1] = number[e["key"]]
        e["rooms"] = sorted({m for k in ms for m in reaches[k]["rooms"]}, key=int)
        e["flow"] = sum((np.asarray(reaches[k]["flow"], float) for k in ms), np.zeros(2))
        kinds = [reaches[k]["kind"] for k in ms]
        e["kind"] = "lake" if "lake" in kinds else ("river" if "river" in kinds else kinds[0])
        if any(reaches[k].get("sea") for k in ms):
            e["sea"] = True
        courses = [reaches[k]["course"] for k in ms if reaches[k]["course"]]
        e["course"] = courses[0] if courses else None
        e["merged"] = [reaches[k]["key"] for k in ms[1:]]
        out.append(e)
    final = mapping[final]
    reach_of = {rid: int(mapping[k + 1]) - 1 for rid, k in reach_of.items()}
    return final, out, reach_of, np.array([r["level"] for r in out], np.float32), mapping


def find_steps(final, levels, cores):
    """The steps between reaches side by side: (x, y, upper, lower) of the upper reach's points with a lower reach's point among their 8
    (core by core, Cores; in no particular order: documents() sorts what it keeps)."""
    out = []
    for _ty, _tx, a0, a1, b0, b1 in cores.rects():
        a = cores.block(final, a0, a1, b0, b1, 0)
        wet = a > 0
        if not wet.any():
            continue
        lv = np.where(wet, levels[np.maximum(a - 1, 0)], np.nan)
        low_l = np.full(a.shape, np.inf, np.float32)
        low_k = np.zeros(a.shape, np.int32)
        for dy, dx in N8:
            nl = shift(lv, dy, dx, np.nan)
            nk = shift(a, dy, dx, 0)
            take = (nk > 0) & (nl < lv - 0.02) & (nl < low_l)
            low_l = np.where(take, nl, low_l)
            low_k = np.where(take, nk, low_k)
        own = (low_k > 0)[1:-1, 1:-1]
        ys, xs = np.nonzero(own)
        for yy, xx in zip(ys.tolist(), xs.tolist()):
            out.append((b0 + xx, a0 + yy, int(a[1 + yy, 1 + xx]), int(low_k[1 + yy, 1 + xx])))
    return out


def documents(C, h, final, reaches, reach_of, levels, course_reports, stats, say, sills, P, docks, cores):
    rows, columns = final.shape
    parts = [np.nonzero(final[a0:a1, b0:b1]) for _ty, _tx, a0, a1, b0, b1 in cores.rects()]
    offs = [(a0, b0) for _ty, _tx, a0, a1, b0, b1 in cores.rects()]
    js = np.concatenate([p[0] + o[0] for p, o in zip(parts, offs)] or [np.zeros(0, np.int64)])
    is_ = np.concatenate([p[1] + o[1] for p, o in zip(parts, offs)] or [np.zeros(0, np.int64)])
    k = final[js, is_] - 1
    count = np.bincount(k, minlength=len(reaches))
    out_reaches = []
    for n, r in enumerate(reaches):
        e = {"id": n + 1, "key": r["key"], "level": round(float(r["level"]), 4), "kind": r["kind"], "points": int(count[n])}
        if r["rooms"]:
            e["rooms"] = r["rooms"]
            if marsh.is_marsh([C.rooms.get(q) or {} for q in r["rooms"]]):
                e["marsh"] = True       # a marsh's water: drawn shallow and green (FEAT.93, WaterReaches)
        if r.get("sea"):
            e["sea"] = True             # the sea's water (sea_reaches(), FIX.271): at the sea's level, drawn as the sea (WaterReaches)
        if r["course"]:
            e["course"] = r["course"]
        f = np.asarray(r.get("flow", np.zeros(2)), float)
        L = float(np.hypot(*f))
        if L > 1e-6:
            e["flow"] = [round(float(f[0] / L), 3), round(float(f[1] / L), 3)]
        out_reaches.append(e)
    order = np.argsort(k, kind="stable")
    ks, ii, jj = k[order], is_[order], js[order]
    starts = np.searchsorted(ks, np.arange(len(reaches)))
    ends = np.searchsorted(ks, np.arange(len(reaches)), side="right")
    for n in range(len(reaches)):
        if ends[n] > starts[n]:
            sl = slice(starts[n], ends[n])
            out_reaches[n]["bbox"] = [int(ii[sl].min()), int(jj[sl].min()), int(ii[sl].max()), int(jj[sl].max())]
    # steps: the upper reach's points beside a lower one (its lip), each with the lower reach's points beside them (the foot)
    pairs = collections.defaultdict(list)
    for x, y, ku, kl in sills:
        foot = None
        for dy, dx in N8:
            yy, xx = y + dy, x + dx
            if 0 <= yy < rows and 0 <= xx < columns and final[yy, xx] == kl:
                foot = (xx, yy)
                if dx == 0 or dy == 0:
                    break
        if foot is not None and levels[ku - 1] - levels[kl - 1] >= 0.02:
            pairs[(ku - 1, kl - 1)].append(((x, y), foot))
    steps = []
    sx, sy, sr = P["seeds"]["x"], P["seeds"]["y"], P["seed_reach"]
    # the falls that are named (look9, review 2026-10-18 E28: "a real fall only where named"): a hand's fall between two rooms (C.falls), or
    # a room of either reach whose name says falls, cascade or cataract (FALL_NAMES); every other step is the river running down its bed,
    # which is one sloping sheet (water_verdict.sheet_window()), not a curtain
    hand_pairs = {frozenset((str(f["top"]), str(f["foot"]))) for f in getattr(C, "falls", None) or []}

    def named_step(ka, kb):
        return real_fall(reaches[ka]["rooms"], reaches[kb]["rooms"], C.rooms, hand_pairs)
    falls_not_across = []
    for (ka, kb), lst in sorted(pairs.items()):
        drop = water_model.step_drop(levels[ka] - levels[kb])
        lip = sorted({p for p, _ in lst})
        foot = sorted({q for _, q in lst})
        kind = step_kind(drop)
        # the way the water runs over the step: from the upper reach's line samples near its lip to the lower's (a river's line), else
        # from the lip to the foot; `across` when the lip's fall (to its foot) goes that way (a lip along the channel, a pool beside a
        # stream, falls nowhere: WaterReaches draws a fall only across)
        lp, fp = np.array(lip, np.float64), np.array(foot, np.float64)
        c = lp.mean(axis=0)
        near = np.hypot(sx - c[0], sy - c[1]) < 8.0
        up, lo_ = near & (sr == ka), near & (sr == kb)
        down = fp.mean(axis=0) - c
        if up.any() and lo_.any():
            way = np.array([sx[lo_].mean() - sx[up].mean(), sy[lo_].mean() - sy[up].mean()])
        else:
            way = down.copy()
        L, Ld = float(np.hypot(*way)), float(np.hypot(*down))
        way = way / L if L > 1e-6 else np.zeros(2)
        across = bool(Ld > 1e-6 and float(np.dot(down / Ld, way)) >= 0.3)
        step = {"upper": ka + 1, "lower": kb + 1, "drop": drop, "kind": kind, "lip": [list(p) for p in lip], "foot": [list(q) for q in foot],
                "width": round(len(lip) * UNIT, 1), "way": [round(float(way[0]), 3), round(float(-way[1]), 3)], "across": across,
                "named": bool(named_step(ka, kb))}
        steps.append(step)
        if kind == "fall" and not across:
            falls_not_across.append([ka + 1, kb + 1, lip[0]])
    checks = check(h, final, levels, cores, P.get("open_apron"))
    checks["corridor_points_under_water"] = int(stats.get("corridor_points_under_water", 0))
    # every fall the client draws (WaterReaches.build_falls(): a step of drop >= FALL_LEAST, across its way)
    checks["falls"] = sum(1 for st in steps if st["kind"] == "fall")
    # the named falls; the falls drawn as a curtain (water_model.is_fall(): named, or FALL_CURTAIN or more across); the rest slope
    checks["falls_named"] = sum(1 for st in steps if st["kind"] == "fall" and st["named"])
    checks["falls_curtain"] = sum(1 for st in steps if st["kind"] == "fall" and is_fall(st))
    checks["falls_not_across"] = len(falls_not_across)
    checks["falls_not_across_at"] = falls_not_across[:40]
    checks.update(shape_checks(C, h, final, levels, reach_of, P, docks, cores))
    decks = dict(sorted(dict({r: d["floor"] for r, d in docks.items()}, **dock_water.pier_decks(C, final, levels, reach_of, docks, DOCK_OVER)).items(), key=lambda kv: int(kv[0])))
    return {"schema": 1, "tool": "bake/water_bake.py",
            "what": "The water of the solved surface (render.md section 4, R4): reaches (water at one level: a river's stretch between two of its steps, "
                    "a lake, a stretch of a hand course), their points in water.bin (deflated int32 runs [row, first column, length, reach id] of "
                    "height_fine's points), steps between two reaches (lip: the upper reach's points along it, foot: the lower's, [column, row]; kind "
                    "foam < 0.3 <= cascade < 1.2 <= fall), rooms: the reach of each room of water, whose floor is its level (the land under it is the "
                    "bed); decks: the floor of each dock's planks over the water, and of each pier that is a room of water (dock_water.pier_decks()); vessels: the plates afloat (a ferry, a boat: no land under them).",
            "reaches": out_reaches, "steps": steps, "rooms": {i: n + 1 for i, n in sorted(((i, n) for i, n in reach_of.items() if not str(i).startswith("b")), key=lambda kv: int(kv[0]))},
            # each room of water's water body (the rooms of water its exits join, surface_io.water_bodies()): a step between two bodies is a
            # fall (real_fall()); bake/held_over_drops.py reads it back
            "bodies": {i: C.rooms[i]["water_body"] for i in sorted(reach_of, key=lambda q: int(q) if str(q).isdigit() else 0)
                       if not str(i).startswith("b") and i in C.rooms and C.rooms[i].get("water_body") is not None},
            "vessels": sorted((p["id"] for p in C.plates if afloat(C, p, P["rooms"])), key=int),
            # every room the client draws as a deck over water (bake_facts.gd `deck_fronts`, FIX.807): frame_land reads it (with_decks())
            "deck_fronts": dict(C.deck_fronts),
            "decks": decks, "docks": [{"room": rid, **{k_: (round(v, 4) if isinstance(v, float) else v) for k_, v in d.items() if k_ != "rect"}}
                                      for rid, d in sorted(docks.items(), key=lambda kv: int(kv[0]))],
            "courses": course_reports, "stats": dict(sorted(stats.items())), "checks": checks,
            # each marsh's water share and the words it was read from (FEAT.93, bake/marsh.py), for the developer
            "marsh": marsh.listing(C.rooms),
            "constants": {"course_depth": COURSE_DEPTH, "step_q": STEP_Q, "bed_least": BED_LEAST, "bank_over": BANK_OVER, "cascade_least": CASCADE_LEAST,
                          "fall_least": FALL_LEAST, "rapid_step": RAPID_STEP, "dock_over": DOCK_OVER}}


def check(h, final, levels, cores, open_apron=None):
    """render.md 4.6 on the bake's side: the bed under every water point at least BED_LEAST under its level (R8 reads the same number,
    water_verdict.SHEET_BED; the carve in the bed block above gives BED_EDGE at the least; where the land was free), the land beside the water at least its level (no water running out under an edge), but in an open side's apron
    (`open_apron`, D3: the water joins the sea there, whose floor lies under it). Core by core (Cores): every water point lies in one."""
    above = 0
    leak = 0
    for _ty, _tx, a0, a1, b0, b1 in cores.rects():
        lab = cores.block(final, a0, a1, b0, b1, 0)
        hf = f16(cores.block(h, a0, a1, b0, b1, 0.0))
        H, W = a1 - a0, b1 - b0
        grid = np.zeros(lab.shape, bool)
        grid[max(0, 1 - a0):lab.shape[0] - max(0, a1 + 1 - cores.rows), max(0, 1 - b0):lab.shape[1] - max(0, b1 + 1 - cores.columns)] = True
        apron = cores.block(open_apron, a0, a1, b0, b1, False) if open_apron is not None else None
        own = lab[1:1 + H, 1:1 + W]
        wet = own > 0
        if not wet.any():
            continue
        lv = levels[np.maximum(own - 1, 0)]
        above += int((wet & (hf[1:1 + H, 1:1 + W] > lv - 0.02)).sum())
        for dy, dx in N4:
            nb = lab[1 + dy:1 + dy + H, 1 + dx:1 + dx + W]
            m = wet & (nb == 0) & grid[1 + dy:1 + dy + H, 1 + dx:1 + dx + W]
            if apron is not None:
                m &= ~apron[1 + dy:1 + dy + H, 1 + dx:1 + dx + W]
            leak += int((m & (hf[1 + dy:1 + dy + H, 1 + dx:1 + dx + W] < lv - 0.02)).sum())
    return {"water_points_not_under_level": above, "dry_points_beside_water_under_its_level": leak}


def shore_crossings(h, final, levels, cores):
    """Where the shore crosses the lattice: along each row (axis "x": [row, column + t]) and column (axis "y": [column, row + t]) between a water
    point and a dry one, the place the land rises through the water's level (linear between the two points). Core by core (Cores): a pair
    of points is read from the core of its first point, or of its second where the first lies in no core."""
    rows, columns = final.shape
    out = {}
    for axis in ("x", "y"):
        rs, ps = [], []
        for ty, tx, a0, a1, b0, b1 in cores.rects():
            if axis == "x":
                lo, hi, n = b0, b1, columns
                first = b0 - 1 if b0 >= 1 and (ty, tx - 1) not in cores.keys else b0
                a = final[a0:a1, first:min(hi, n - 1) + 1]
                g = h[a0:a1, first:min(hi, n - 1) + 1]
                base_r = a0
            else:
                lo, hi, n = a0, a1, rows
                first = a0 - 1 if a0 >= 1 and (ty - 1, tx) not in cores.keys else a0
                a = final[first:min(hi, n - 1) + 1, b0:b1].T
                g = h[first:min(hi, n - 1) + 1, b0:b1].T
                base_r = b0
            if a.shape[1] < 2:
                continue
            p, q = a[:, :-1], a[:, 1:]
            m = ((p > 0) & (q == 0)) | ((p == 0) & (q > 0))
            r, c = np.nonzero(m)
            k = np.maximum(a[r, c], a[r, c + 1])
            L = levels[k - 1]
            hp, hq = g[r, c].astype(np.float64), g[r, c + 1].astype(np.float64)
            t = np.clip((L - hp) / np.where(np.abs(hq - hp) < 1e-6, 1e-6, hq - hp), 0.0, 1.0)
            rs.append(r + base_r)
            ps.append(c + first + t)
        out[axis] = (np.concatenate(rs) if rs else np.zeros(0, np.int64), np.concatenate(ps) if ps else np.zeros(0))
    return out


def _chains(r, pos):
    """The crossings of consecutive rows joined into edges (the nearest within 1.5 points in the next row): lists of (row, position)."""
    by_row = collections.defaultdict(list)
    for rr, pp in zip(r.tolist(), pos.tolist()):
        by_row[rr].append(pp)
    for v in by_row.values():
        v.sort()
    chains = []
    open_ = {}
    for rr in sorted(by_row):
        nxt = {}
        prev = open_ if all(k_[0] == rr - 1 for k_ in open_) else {}
        used = set()
        for pp in by_row[rr]:
            best, bd = None, 1.5
            for key, ch in prev.items():
                if key in used:
                    continue
                d = abs(ch[-1][1] - pp)
                if d < bd:
                    best, bd = key, d
            if best is not None:
                used.add(best)
                ch = prev[best]
            else:
                ch = []
                chains.append(ch)
            ch.append((rr, pp))
            nxt[(rr, pp)] = ch
        open_ = nxt
    return chains


def edge_lines(h, final, levels, cores):
    """The shore's runs along a cell's line (LINE_RUN crossings in a row within LINE_NEAR of one) and its straight runs (STRAIGHT_N
    crossings within STRAIGHT_OFF of a line through them: 8 units), as [column, row] of their first crossing."""
    on_line, straight = [], []
    for axis, (r, pos) in shore_crossings(h, final, levels, cores).items():
        for ch in _chains(r, pos):
            if len(ch) < min(LINE_RUN, STRAIGHT_N):
                continue
            rr = np.array([c[0] for c in ch], np.float64)
            pp = np.array([c[1] for c in ch], np.float64)
            off = np.abs(((pp + 0.5) / 8.0 - np.round((pp + 0.5) / 8.0)) * 8.0)
            run = 0
            for n in range(len(ch)):
                run = run + 1 if off[n] < LINE_NEAR and (n == 0 or abs(pp[n] - pp[n - 1]) < 0.5) else 0
                if run == LINE_RUN:
                    on_line.append([int(pp[n]), int(rr[n])] if axis == "x" else [int(rr[n]), int(pp[n])])
            last = -STRAIGHT_N
            for n in range(len(ch) - STRAIGHT_N + 1):
                x, y = rr[n:n + STRAIGHT_N], pp[n:n + STRAIGHT_N]
                A = np.stack([x - x.mean(), np.ones_like(x)], 1)
                coef, *_ = np.linalg.lstsq(A, y, rcond=None)
                if np.abs(A @ coef - y).max() < STRAIGHT_OFF and n >= last + STRAIGHT_N:
                    straight.append([int(y[0]), int(x[0])] if axis == "x" else [int(x[0]), int(y[0])])
                    last = n
    return on_line, straight


def shape_checks(C, h, final, levels, reach_of, P, docks, cores):
    """The water's shape (height/bake4): no shore along a cell's line, no straight shore longer than a few units, no break in a river between two
    rooms side by side, water under every bridge over a river, no plank within PLANK_CLEAR of the land."""
    rows, columns = final.shape
    on_line, straight = edge_lines(h, final, levels, cores)
    rooms = P["rooms"]
    # breaks: the water of two river rooms side by side is one (8-connected) between their middles, within their two cells
    breaks = []
    for a, b in sorted(P["links"], key=lambda ab: (int(ab[0]), int(ab[1]))):
        if a not in P["river"] and b not in P["river"]:
            continue
        ra, rb = rooms[a]["rect"], rooms[b]["rect"]
        w, s_ = min(ra[0], rb[0]), min(ra[1], rb[1])
        e, n = max(ra[0] + ra[2], rb[0] + rb[2]), max(ra[1] + ra[3], rb[1] + rb[3])
        i0, j1 = S.pt_of(w, s_)
        i1, j0 = S.pt_of(e, n)
        i0, j0 = max(int(i0) - 2, 0), max(int(j0) - 2, 0)
        i1, j1 = min(int(i1) + 3, columns), min(int(j1) + 3, rows)
        wet = final[j0:j1, i0:i1] > 0
        pa, pb = C.plate_by_id[a], C.plate_by_id[b]
        def wet_near(p):
            # the room's water: the wet point nearest its middle, within PLATE_NEAR points
            cj, ci = p["cj"] - j0, p["ci"] - i0
            ys, xs = np.nonzero(wet)
            if not len(ys):
                return None
            d = np.hypot(ys - cj, xs - ci)
            n = int(d.argmin())
            return (int(ys[n]), int(xs[n])) if d[n] <= 2.5 else None
        A, B = wet_near(pa), wet_near(pb)
        ok = False
        if A is not None and B is not None:
            seen = np.zeros(wet.shape, bool)
            seen[A] = True
            while True:
                grown = _dilate(seen) & wet
                if grown[B]:
                    ok = True
                    break
                if (grown == seen).all():
                    break
                seen = grown
        if not ok:
            breaks.append([a, b])
    # bridges over a river: water under the deck (in the bridge's cell, a fifth of a cell in from its sides)
    dry_bridges, low_planks = [], []
    for bid, br in sorted(C.bridges.items(), key=lambda kv: int(kv[0])):
        text = br["name"] + " " + br.get("desc", "")
        near = [j for j in C.index.near(br["cx"], br["cy"], 1) if j in rooms]
        g = (getattr(C, "gorges", None) or {}).get(str(bid)) or {}
        if not (S.WATERY_WORDS.search(text) and (near or g.get("river"))) or S.MARSH_WORDS.search(text):
            continue
        w, s_, ww, hh = br["rect"]
        i0, j1 = S.pt_of(w + 0.2 * ww, s_ + 0.2 * hh)
        i1, j0 = S.pt_of(w + 0.8 * ww, s_ + 0.8 * hh)
        sub = final[int(math.ceil(j0)):int(j1) + 1, int(math.ceil(i0)):int(i1) + 1]
        if not (sub > 0).any():
            dry_bridges.append(bid)
            continue
        lv = levels[sub[sub > 0] - 1]
        if (lv > br["f"] - PLANK_CLEAR).any():
            low_planks.append(bid)
    for rid, d in sorted(docks.items(), key=lambda kv: int(kv[0])):
        w, s_, ww, hh = d["rect"]
        i0, j1 = S.pt_of(w, s_)
        i1, j0 = S.pt_of(w + ww, s_ + hh)
        sub = h[int(math.ceil(j0)):int(j1) + 1, int(math.ceil(i0)):int(i1) + 1]
        if sub.size and float(f16(sub).max()) > d["floor"] - PLANK_CLEAR:
            low_planks.append(rid)
    return {"shore_on_cell_lines": len(on_line), "shore_on_cell_lines_at": on_line[:40],
            "straight_shores": len(straight), "straight_shores_at": straight[:40],
            "river_breaks": len(breaks), "river_breaks_at": breaks[:40],
            "bridges_over_rivers_dry": len(dry_bridges), "bridges_over_rivers_dry_at": dry_bridges,
            "planks_near_land": len(low_planks), "planks_near_land_at": low_planks}
