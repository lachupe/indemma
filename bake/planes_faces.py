#!/usr/bin/env python3
"""Planes and faces (TERRAIN-METHOD-2026-10-19 section 5.5): the land of a region solved again from the rooms' planes, faces and water.
Run by tools/planes_faces_stage.py over the map's tiles after tools/world_bake.py has written the world (--planes-faces); the
prototype (storage/height-field/terrain-method/proto/) it came from ran two regions standalone and measured them against the bake;
that mode, its measures and its files went with BAKE.10.

The method (section 5.1 with the user's decisions of 2026-10-19):
  1. planes: every natural or cultivated room of the region gets (h, gx, gy); the ring (the window's rooms outside the region), the built
     rooms and the water are held at today's floors. Walked exits make the two planes meet at the side's middle; up/down exits and the
     words' relations are inequalities (rounds); the words' numbers ("fifty feet" = 15) are equalities; tilt bound by class (cultivated:
     gentle).
  2. side kinds: walked = no face (a ramp); a drop under 2.4 = nothing; else a face with an angle from the words (cliff/sheer/wall/
     escarpment 84, climb/ledge/rock/boulder 60, steep 45), else by the land (a stony unwalked drop 75, elsewhere a steep slope 40).
  3. faces in raster form: the window is shared between the two nearest stand areas (plate signed distances); where that pair is a face,
     a band of width drop/tan(angle) round their bisector carries a gradient target (Poisson). One partition, so corners and ends merge.
     Between natural rooms the band's top wanders off the bisector on the natural face line (bake/face_line.py).
  4. one solve over the region + 3 cells: membrane on r = h - B, stand areas held (Dirichlet, the plane), the window's outer 2 points held
     at today's grid, walks as soft targets (weight 1, 3 on roads), portal faces and trap beds as today's soft areas, eps toward B. PCG with
     an aggregation multigrid V-cycle, to a relative residual of 1e-9 (no iteration cap short of convergence).
  5. carve and fill: one centreline network (segments between neighbouring water rooms, the hand courses), a level along it that is flat
     inside each water room's stand area, linear between, never rising downstream; channel carved min(land, profile), low banks filled to
     the level + 0.15, the label closed (no dry strip between water within 3 points).
  6. style (newstyle): rounded crest and crags as one displacement, 0 on stand areas, walks, face bands and water (+2 units), only a long
     wave of at most 1.5 within a cell of the rooms' cells, full far away.
"""
from __future__ import annotations

import collections
import functools
import hashlib
import json
import math
import os
import pickle
import re
import shutil
import sys
import time

import numpy as np

from bake import exit_rule  # noqa: E402
from bake import abrupt_face, canyon_planes, core_claims, surface_cuts, surface_plates, surface_window  # noqa: E402
from bake.surface_recipe import UNIT  # noqa: E402
from bake.ctx import pt_of  # noqa: E402
from bake.noise import smoothstep  # noqa: E402
from bake import wade, water_joins, water_verdict  # noqa: E402
from bake import side_record  # noqa: E402
from bake import shape_checks as sc  # noqa: E402
from bake import arda_rivers, land_codecs, lexicon, vocab, water_model, words  # noqa: E402
from bake.common import WATER_TERRAINS, UnionFind  # noqa: E402,F401
from bake.grid import FINE, STEP_MAX, TUNING, rects_meet, shift  # noqa: E402
from bake.common import env  # noqa: E402


MARGIN = 3                     # cells round the region solved with it, held at the window's outer edge by today's grid
EDGE_HELD = 2                  # points of the window's edge held at today's grid
SUB_EXTRA = 3                  # cells past the window whose rooms the constraint build sees (their neighbours' drops)

# --- the plane solve -------------------------------------------------------------------------------------------------------------
W_PRIOR = 1.0                  # h toward today's floor
W_TILT = 0.3                   # the tilt toward the base's slope under the room (residual in units over half a cell)
W_MEET = 1.0                   # two walked rooms' planes meet at their side's middle
W_MEET_CLIMB = 0.2             # ... a CLIMB exit: a step is allowed
W_BRIDGE = 50.0                # a bridge's deck and its banks meet at their sides (the banks tilt to it)
W_EQ = 200.0                   # a number from the words (the words win over today's floor)
# round 3: the study's caps for a room people stand in (round 2 had the walk grades 0.4/0.5/0.7/1.0)
TILT_BOUND = {"city": 0.0, "field": 0.25, "forest": 0.3, "hills": 0.4, "mountains": 0.5, "water": 0.0, "rock": 0.5}
TILT_CULTIVATED = 0.15         # a road's, a bridge's or a tower's room: the made thing stays gently graded
from bake.steps import STEP_WORDS, STEP_DEFAULT, STEP_WORDS_NEIGHBOUR, STEP_DEFAULT_NEIGHBOUR  # noqa: E402,F401  (bake/steps.py)

# --- side kinds and faces --------------------------------------------------------------------------------------------------------
FACE_DROP = STEP_MAX            # bake.json heights.step_max: a drop under this across an unwalked side is no feature
FACE80 = words.SHEER
FACE60 = re.compile(r"\b(climb\w*|ledges?|rocks?|rocky|boulders?|crags?|craggy)\b", re.I)
FACE45 = re.compile(r"\b(steep\w*)\b", re.I)
ANGLE_WORD = {80: 84.0, 60: 60.0, 45: 45.0}
ANGLE_STONY = 75.0             # an unwalked drop between stony rooms where a drop does not look strange
ANGLE_SLOPE = 40.0             # elsewhere: a steep natural slope
# FEAT.91 package 7 (the user, 2026-10-23: hills as a barrier "has to be less sloppy. It has to be more of a cliff"): the drop
# over which an unwalked side is a face, by the HIGH room's class (FACE_DROP elsewhere), and the angle of a hill's face where
# no word, fact or stony land gives one: a steep earth cliff (one-sided, cut at 75 and more: letter C), not 40-degree grass.
# Its colour is face_kinds.py's; a hill FACE (a closed side to other land) is rock (bake/abrupt_face.py material()).
FACE_DROP_OF = {"hills": 1.5}
FACE_RAMP = 1.6                # units over FACE_DROP in which a face's band comes in (face_bands_step(): no pop at the threshold)
FACE_RAMP_OF = {"hills": 0.5}  # a hill's earth cliff stands whole from 2 units of drop
ANGLE_EARTH = abrupt_face.ANGLE_EARTH


# FEAT.91 package 8 (the user, 2026-10-25, a photo of an eroded river cut bank: "Hollows, undercuts, hanging roots and scree"): an
# unwalked side between natural land and a room of water is a cut bank, a steep earth face at the water (ANGLE_EARTH, letter C)
# from BANK_FACE_DROP of drop, whole by BANK_FACE_RAMP more, not the 40-degree grass a plain's water side had; its family is
# face_kinds.py's (a cut bank by running water and a low drop, a river cliff of sandstone when high, clay by still water).
BANK_FACE_DROP = 1.2
BANK_FACE_RAMP = 0.5
BANK_LAND = ("forest", "hills", "field")


def cut_bank(hi_room, lo_room, hi_klass):
    """Whether an unwalked side whose higher room is `hi_room` (klass `hi_klass`) and lower `lo_room` is a cut bank (package 8)."""
    return lo_room.get("terrain") in WATER_TERRAINS and hi_klass == "natural" and hi_room.get("cls") in BANK_LAND


def face_drop(cls):
    """The drop over which an unwalked side whose higher room is of class `cls` is a face (package 7)."""
    return FACE_DROP_OF.get(cls, FACE_DROP)


def face_ramp(cls):
    """The drop over face_drop() in which such a face's band comes in whole (package 7)."""
    return FACE_RAMP_OF.get(cls, FACE_RAMP)
FACE_REACH = 14.0              # units past the nearer stand area a face's band may reach into the free land
CORNER_CLEAR = 2.0             # units a third stand area must lie farther than the second for a face's band or top to apply
TOP_REACH = 6.0                # units past the high stand area over which its ground is held soft at its plane
LEDGE_RISE = 4.5                # units a shelf "above" a room stands over its floor at the side (fifteen feet)
LEDGE_DEPTH = 3.0               # units deep into the face, a body's width and more
LEDGE_WALL = 6.0                # the face above the shelf stands at least this over it
LEDGE_PATH_HALF = 1.2           # units: the path's half width
W_LEDGE = 8.0
CORE_KEEP = 3                   # points a side of a natural room's flat core on an axis that carries a face (6 units: a crowd)
STAND_DISC = 2.0                 # points round a room of water's plate middle that are always its water (the stage)
RIVER_THROUGH = 2.0              # units either side of a river's line where a dry core's berth never stops the water (tiles)
DRY_CORE_BERTH = 2              # points a river keeps off a dry room's held core (it narrows round it)
ROCK_R = 6.5                    # (round 5; kept for the partition's cap)
ROCK_RX, ROCK_RY = 11.0, 8.5    # round 5b, the user ("it's too narrow"): a big boulder, 22 x 17 units, long along the escarpment (east-west)
ROCK_WOBBLE = (0.09, 0.05)      # its outline's irregularity (3- and 5-lobed), so it is no perfect oval
ROCK_TOP = 1                    # points either way of the middle: its flat top, 3 x 3 points
ROCK_SHOULDER = 3.0             # units of flat top before the flanks fall
# the hand's edges of a word-rock (data/overlays/land_hand.json `rock_edges`): toward `sheer` the flank falls nearer and as a face, toward
# `gentle` it reaches further out as a slope one can climb; between, as the rock is (ROCK_EDGE_PLAIN). (radius share, the flank's power)
ROCK_EDGE_SHEER = (0.8, 9.0)
ROCK_EDGE_GENTLE = (1.7, 1.1)
ROCK_EDGE_PLAIN = (1.0, 2.5)
COMPASS_ANGLE = {"east": 0.0, "north": 90.0, "west": 180.0, "south": 270.0}
COMPASS_LETTER = vocab.letters(4)
ROCK_EDGE_GENTLE_ANGLE = 45.0   # degrees: the face toward a room on a word-rock's gentle side (a climb, not a cliff)


def rock_edge_shape(theta, spec):
    """(radius share, flank power) of a word-rock toward `theta` (radians from east, counter clockwise) by the hand's `spec` ({"sheer",
    "gentle"}: compass words): ROCK_EDGE_PLAIN where it says nothing, blended toward the named sides over the quarter round each."""
    share = np.full(np.shape(theta), ROCK_EDGE_PLAIN[0], np.float64)
    power = np.full(np.shape(theta), ROCK_EDGE_PLAIN[1], np.float64)
    for key, (s_, p_) in (("sheer", ROCK_EDGE_SHEER), ("gentle", ROCK_EDGE_GENTLE)):
        word = (spec or {}).get(key) or ""
        if word not in COMPASS_ANGLE:
            continue
        w = np.clip(np.cos(np.asarray(theta) - np.radians(COMPASS_ANGLE[word])), 0.0, 1.0) ** 2
        share = share + (s_ - ROCK_EDGE_PLAIN[0]) * w
        power = power + (p_ - ROCK_EDGE_PLAIN[1]) * w
    return share, power


def load_rock_edges(path):
    """{room id: spec} of land_hand.json's `rock_edges` with a reason, an author and a date (others are left out)."""
    from bake import hand_layers
    rows = hand_layers.read(path).get("rock_edges") or []
    return {str(r["room"]): {"sheer": r.get("sheer", ""), "gentle": r.get("gentle", "")} for r in rows
            if isinstance(r, dict) and r.get("room") and hand_layers.provenance_ok(r)}
ABUT_UNDER = 2.2                # units under the deck's end an abutment reaches (a point: the land read at the deck's edge)
ABUT_HALF = 3.5                 # units: half an abutment's width (a deck's: BRIDGE_HALF, RoomWays.DECK_WIDTH / 2)


def decks_continue(rect_a, rect_b, tol=1e-6):
    """True when two bridge rooms' rects (west, south, width, height, cells) touch: the deck goes on into the next deck, so there is no bank
    to abut (MAPEDIT.833, the user, 2026-11-15, at the Debris Pile 95761 under the Great Causeway: the abutment strip held at deck height
    at every junction of two spans stood as an earth pyramid in the room under the deck). A deck that meets land keeps its abutment."""
    ov_x = min(rect_a[0] + rect_a[2], rect_b[0] + rect_b[2]) - max(rect_a[0], rect_b[0])
    ov_y = min(rect_a[1] + rect_a[3], rect_b[1] + rect_b[3]) - max(rect_a[1], rect_b[1])
    return ov_x > -tol and ov_y > -tol
W_TOP = 2.0                    # the high room's ground behind a face's top: soft at its plane
W_BAND = 6.0                   # weight of a band edge's gradient target (a plain edge weighs 1)
DIRW = re.compile(r"\b(north|south|east|west)(east|west)?(?:wards?|ern)?\b", re.I)
NUM_WORDS = {"one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10, "twelve": 12,
             "fifteen": 15, "twenty": 20, "thirty": 30, "forty": 40, "fifty": 50, "sixty": 60, "seventy": 70, "eighty": 80, "ninety": 90,
             "hundred": 100, "a hundred": 100}
FOOT = 0.3                     # units a foot (the user: "fifty feet" is 15)
RISE_NUMBER = re.compile(r"\brises?\s+(?:some\s+|about\s+|nearly\s+|almost\s+)?([a-z]+(?:[- ][a-z]+)?|\d+)\s+(feet|foot|ft|yards?)\b", re.I)
HIGH_NUMBER = re.compile(r"\b([a-z]+(?:[- ][a-z]+)?|\d+)[- ](feet|foot|ft|yards?)[- ](?:high|tall)\b", re.I)
BLOCKS = re.compile(r"\b(escarpments?|cliffs?|scarps?|walls?|ridges?)\b[^.]*\bblocks?\s+the\s+way\b", re.I)
ON_TOP = re.compile(r"^top of (?:a |an |the )?(?:[a-z]+ )*?(boulder|rock|stone|crag|pillar)\b", re.I)

# --- the side facts (tools/side_facts.py, 2026-10-21): a wall or a drop the words state on a side --------------------------------
UPDOWN_REACH = 48.0             # units: an up/down pair up to this far apart (three cells) keeps the land between under the upper floor
FACT_ORDER_MOST = 10.0          # units: the most a fact orders two rooms sharing a side (the land beyond carries the rest)
W_FACT_AMOUNT = float(TUNING["fact_amount"])   # (1.0, a room's prior, pushed rooms 3-5 under their walks: dips)            # the stated height between the two: a soft pull, as strong as a room's prior (the user, 2026-10-03:
                                # "a relation the text states is NOT an exact value but a STRONG FACT": the order near hard, the amount soft)
FACT_MOVE_MOST = 3.0
FACT_INEQ_MOST = 640.0          # the most weight a fact's order grows to in the inequality rounds (the exits' up/down to 1e6)            # units an order may add to the bake's gap between the two (a trail is not dropped 9 for a wall beside it)
SIDE_FOOT_IN = 1.0              # units inside the room's cell edge where a wall's foot stands (the |_ corner: the floor runs to it)
SIDE_DEPTH = (8.0, 16.0)        # units past the face's top (or foot) held at the fact's height: 6 + the height, within these
SIDE_DEPTH_HIGH = 28.0          # ... for a fact of SIDE_HIGH or more (mountains rising): the high land goes on behind the wall
SIDE_HIGH = 14.0
SIDE_END = 0.3                  # the share of the side past each end over which a wall's height eases to nothing (no cut-off end)
SIDE_BACK = 0.25                # units a unit the land behind the held depth eases back to the base (no ridge with a steep back)
SIDE_BACK_MOST = 0.0            # units: the most that easing reaches past the held depth, behind a wall going up (40 tried 2026-10-20:
                                # near-room blades 2,015 -> 2,402, most at rooms with no fact; the crest of a stated wall is the feature)
SIDE_LOOK = 10.0                # units past the face within which a room that is not over it (under it) cancels the fact
SIDE_CONE = 1.5                 # units a unit the land may rise over (fall under) another room's stand area near a fact's strip: no
                                # wall towers over a room whose words say none (4735's spires: 3508's "eight hundred foot slope" ramp)
SIDE_FACE_MOST = 16.0           # units: a face at most a cell wide (a 45-degree "slope" of 32 ran three cells over the rooms beyond)
SIDE_REACH_MOST = 32.0          # units past the foot a strip reaches at most
SIDE_CLEAR = 3.5                # points from a walk or another room's stand area over which a fact's weight fades in (no notch)
W_SIDE = 6.0                    # the weight of a side fact's targets (a face band's)
SIDE_MET = 0.7                  # a fact is met where the land a few units past the face stands this share of its height over or under
# --- a portal's door opening (the user, 2026-10-21: "Doors beat side facts"; door_openings()) ---------------------------------------
DOOR_OPEN_HALF = 4.5            # units either way along the side from the door (surface_bake.door_point()) the opening keeps clear
DOOR_OPEN_IN = 3.0              # units inside the room's side it reaches (a model's front stands at the side or a little in)
DOOR_OPEN_OUT = 5.0             # units past the side, into the footprint, at least: to the footprint's middle, where the model stands
                                # (its front can be most of the way there: 18170's gate 7 units out)
DOOR_OPEN_FADE = 2.0            # units over which the opening's hold fades out at its edges (no notch with straight cheeks)
DOOR_ICONS = ("cave", "gate", "door")   # the models the client may set into a face at their room's floor (ModelFooting.MOUTHS and
                                # FACE_DOORS); a building's front stands on its pad at the floor instead (FRONT_DISPLAYS below)
# a building's front (bake/building_fronts.py PIECES: a hut, a house, a tower, a chapel, a gate; a portal's or a legend's home's) stands on
# a pad at its way's floor, beyond its side line and in its room's own strip before it, rising land or falling (the coordinator and Blue
# Mountains, 2026-12-03: "a side that carries a way, including a way into a front, is walkable ground at the way's floor for a pad's depth
# past the line, never a face"; 7816 E's hut stood in a hill face, 5284 N's tower over a 6-unit drop): the pad is the model's size
# (building_fronts.SIZES) with the seat's pads round it (SIDE_PAD, BACK_PAD), a cell deep at the most
FRONT_DISPLAYS = ("portal", "legendhome")
W_DOOR = 8.0                    # the weight of the opening's hold at the door's floor (over a side fact's W_SIDE)

# --- solve -------------------------------------------------------------------------------------------------------------------------
EPS = 2e-3
W_WALK = 1.0
W_ROAD = 3.0
TOL = 1e-9
SAFETY_CAP = 5000              # never reached in these runs (reported if it were)

# --- water -------------------------------------------------------------------------------------------------------------------------
CHANNEL = {"WATER": (4.0, 1.6, 0.6), "RAPIDS": (3.0, 1.0, 0.8), "SHALLOW": (3.0, 0.7, 0.5)}   # half width wet (units), depth, bank rise a unit
# the rooms of open water the game wades, not swims (src/runtime/rooms/map_terrain.gd MapTerrain.waded(): a pool or a creek's run alone among the
# land, through bake/steps/bake_facts.gd `waded` and the bake's inputs; planes_faces_stage.run() sets PlanesContext.waded): their bed WADE_DEPTH under their
# level, SHALLOW's channel depth, so that a figure standing on the bed wades (the user, 2026-10-21: "bake waded rooms shallow"; FIX.45 5939)
WADE_DEPTH = 0.7
CANYON = (2.4, 1.6, 3.0)                        # half width wet, depth (a river's: the walls, not the water, make the canyon; under_bridge_smoke), bank rise a unit
CANYON_WORDS = re.compile(lexicon.pattern("ravine", "gorge", "canyon").pattern + r"|\bflume\b", re.I)      # (the lexicon's canyon forms, data/vocab/landform_words.json)
COURSE_BERTH = 16.0              # units past a dry room's stand within which a hand course keeps under its floor
COURSE_DEPTH = 1.5               # units: a hand course's bed under its level
COURSE_READ = 13                 # points past a tile's window a hand course's level is read (CHANNEL_REACH's points and 2; FIX.316 PS-4)
FILL_REACH = 6.0                 # units past the channel's half width within which low land under the level fills with water
# A channel's half width wanders along it (FIX.295, the user at 110836 Curve in the River: "And then there are some squares"): a river
# between two rooms in a row of the grid was a band of one width, its banks straight along the cell's rows. CHANNEL_WANDER_LEAST of the
# half width and up to CHANNEL_WANDER more, by a noise of the world's points turning over CHANNEL_WANDER_SCALE points; a canyon's walls
# (bank rise 2 and more) keep theirs.
CHANNEL_WANDER_LEAST = 0.6
CHANNEL_WANDER = 1.0
CHANNEL_WANDER_SCALE = 4.3
# ... and so does the fill's reach past it (FIX.295): the low land under the level within FILL_REACH and up to FILL_WANDER more is water,
# the rest of it within LEVEE_REACH past that a low bank (lowbank), so the shore is the land's own contour or a wandering bank, never a
# band of one width with the land under the level dry beyond it (the "square pits" at 110836: 110839-110841 at 33.53 over land at 28-32,
# their water cut at 6 units off the line along the row)
FILL_WANDER = 6.0
CHANNEL_REACH = 22.0
# The land's planes are flat, so a shore along one was a straight line (the contour of a plane): the land within SHORE_BAND units of the
# water's level near the water is broken by SHORE_NOISE either way (a noise of the world's points), so its edge wanders like a shore; and the
# water fills a land room's stand under its level up to the room's held core only (keep_off[0]: the core and its berth), not to its
# rect's straight edge on the cell's line (110760 beside 110839, its stand under the river's level: a wall on the cell's line).
SHORE_BAND = 1.5
SHORE_NOISE = 0.6
LEVEE = 0.15
LEVEE_REACH = 4.0
CLOSE_REACH = 3

# --- style -------------------------------------------------------------------------------------------------------------------------
ROUND = 0.3                    # sqrt(x^2 + e^2) instead of |x|: the crests rounded
NEAR_STYLE = 1.5               # the long wave's most within a cell of the rooms' cells

T0 = time.time()


def say(msg):
    print("[%6.1fs] %s" % (time.time() - T0, msg), flush=True)


# =================================================================================================================================
# Inputs
# =================================================================================================================================
def load_descs(out, map_path):
    path = os.path.join(out, "descs.pkl")
    if os.path.exists(path):
        return pickle.load(open(path, "rb"))
    txt = open(map_path, encoding="utf-8").read()
    rooms = {}
    for m in re.finditer(r'<room id="(\d+)"[^>]*name="([^"]*)">(.*?)</room>', txt, re.S):
        body = m.group(3)
        d = re.search(r"<description>(.*?)</description>", body, re.S)
        rooms[m.group(1)] = (m.group(2), (d.group(1) if d else "").replace("\n", " "), re.findall(r"<loadflag>(\w+)</loadflag>", body), [])
    pickle.dump(rooms, open(path, "wb"))
    return rooms


def load_today(keep, live=False):
    """Today's world: (the fine land, water.json, the reaches' levels, the water runs), copies a tile may change. `live`: while kept
    (keep.data), the kept land and water.json themselves, which write_world() patches (the stage's commit)."""
    kept = keep.data
    if live and kept is not None:
        meta = _live_json(keep, "world.json")["height_fine"]
        fine = _live_array(keep, meta["file"], meta["codec"], "<f2", (meta["height"], meta["width"]))
        doc = _live_json(keep, "water.json")
    else:
        meta = world_json(keep, "world.json")["height_fine"]
        if kept is not None and isinstance(kept.get(meta["file"]), np.ndarray):
            fine = kept[meta["file"]].copy()
        else:
            fine = np.array(np.frombuffer(world_raw(keep, meta["file"], meta["codec"]), "<f2").reshape(meta["height"], meta["width"]))   # float16, writable copy
        doc = world_json(keep, "water.json")
    levels = np.zeros(len(doc["reaches"]) + 1, np.float32)
    for r in doc["reaches"]:
        levels[r["id"]] = r["level"]
    runs = np.frombuffer(world_raw(keep, "water.bin", "zlib"), "<i4").reshape(-1, 4).copy()
    return fine, doc, levels, runs


# The world's files the stage's tiles hand each other (B7). Each tile read today's world from WORLD and wrote it back whole, compressed:
# about a third of the stage. Between keep_world(True) and flush_world() they stay here instead: as the bytes a reader would get back
# (a binary file's uncompressed bytes, a JSON file's text), or live, as the array or the document write_world() patches in place, only
# in its tile's window (BAKE.10: a tile's commit had blended the whole land, re-read the rasters and parsed and dumped the JSON files,
# 0.5-0.7 s a tile on the tiles' chain). flush_world() writes them as write_world() would have, so WORLD ends byte for byte as before;
# nothing but load_today(), the sea and the aprons (read once, before the tiles) and write_world() reads the world folder while the tiles run.
# The keep is the PlanesContext's WorldKeep (bake/planes_context.py): start() keeps, flush_world() writes and stops.


def world_json(keep, name):
    """A JSON file of WORLD as json.load() reads it (the kept text, when kept)."""
    kept = keep.data
    if kept is not None and name in kept:
        value = kept[name]
        return json.loads(value if isinstance(value, str) else json.dumps(value))     # a live document: a copy, as its text would read
    with open(os.path.join(keep.folder, name)) as handle:
        return json.load(handle)


def _live_json(keep, name):
    """While kept: the JSON file of WORLD as the live document write_world() changes in place (its text parsed once); else a fresh copy.
    What goes into it must be what json.loads() would give back (str keys, lists, plain numbers: _plain())."""
    kept = keep.data
    if kept is None:
        return world_json(keep, name)
    value = kept.get(name)
    if not isinstance(value, dict):
        value = kept[name] = world_json(keep, name)
    return value


def _live_array(keep, name, codec, dtype, shape):
    """While kept: the binary file of WORLD as the live array write_world() patches in place (read once); else a fresh copy."""
    kept = keep.data
    value = kept.get(name) if kept is not None else None
    if isinstance(value, np.ndarray):
        return value
    value = np.frombuffer(world_raw(keep, name, codec), dtype).reshape(shape).copy()
    if kept is not None:
        kept[name], keep.codec[name] = value, codec
    return value


def _plain(value):
    """`value` as json.loads(json.dumps(value)) gives it back: what a live document may hold."""
    return json.loads(json.dumps(value))


def world_raw(keep, name, codec):
    """A compressed file of WORLD, uncompressed (codec "zlib" or "zstd"; the kept bytes, when kept)."""
    kept = keep.data
    if kept is not None and name in kept:
        value = kept[name]
        return np.ascontiguousarray(value).tobytes() if isinstance(value, np.ndarray) else value
    with open(os.path.join(keep.folder, name), "rb") as handle:
        data = handle.read()
    if codec == "zstd":
        from compression import zstd
        return zstd.decompress(data)
    import zlib
    return zlib.decompress(data)


def _put_raw(keep, folder, name, raw, codec):
    """write_world()'s compressed file: kept, or written as before (zlib level 6, zstd's default)."""
    kept = keep.data
    if kept is not None:
        kept[name], keep.codec[name] = raw, codec
        keep.written.add(name)
        return
    import zlib
    from bake.fineio import compress_fine
    with open(os.path.join(folder, name), "wb") as handle:
        handle.write(zlib.compress(raw, 6) if codec == "zlib" else compress_fine(raw))


def _put_json(keep, folder, name, value, **options):
    kept = keep.data
    if kept is not None:
        kept[name] = json.dumps(value, **options)
        keep.written.add(name)
        return
    write_json(os.path.join(folder, name), value, **options)


def flush_world(keep):
    """The kept files written into WORLD, as the last write_world() would have written them: the binary files compressed, then
    world.json with the compressed sizes write_world() records (the fine grid's, the paint classes'); then nothing is kept."""
    if not keep.data:
        keep.stop()
        return
    kept = {name: value for name, value in keep.data.items() if name in keep.written}
    codecs = {name: keep.codec[name] for name in kept if name in keep.codec}
    keep.stop()
    meta = kept.get("world.json")
    meta = json.loads(meta) if isinstance(meta, str) else meta
    for name, value in kept.items():
        if name in codecs:
            raw = np.ascontiguousarray(value).tobytes() if isinstance(value, np.ndarray) else value
            _put_raw(keep, keep.folder, name, raw, codecs[name])
            if isinstance(value, np.ndarray) and meta is not None:
                # a live array's sha256, which write_world() leaves to here (the last tile's bytes are the file's)
                for spec in (meta["height_fine"], meta["surface"]["paint"]["classes"]):
                    if spec["file"] == name:
                        spec["sha256"] = hashlib.sha256(raw).hexdigest()
    if meta is not None:
        for spec in (meta["height_fine"], meta["surface"]["paint"]["classes"]):
            if spec["file"] in codecs:
                spec["bytes"] = os.path.getsize(os.path.join(keep.folder, spec["file"]))
    for name, value in kept.items():
        if name not in codecs and name != "world.json":
            with open(os.path.join(keep.folder, name), "w") as handle:
                handle.write(value if isinstance(value, str) else json.dumps(value))
    if meta is not None:
        write_json(os.path.join(keep.folder, "world.json"), meta, indent=1)


def water_window(runs, levels, j0, j1, i0, i1):
    """Today's wet mask and level (nan where dry) over a window."""
    H, W = j1 - j0, i1 - i0
    wet = np.zeros((H, W), bool)
    lev = np.full((H, W), np.nan, np.float32)
    sel = (runs[:, 0] >= j0) & (runs[:, 0] < j1) & (runs[:, 1] < i1) & (runs[:, 1] + runs[:, 2] > i0)
    for j, a, n, k in runs[sel]:
        a0, a1 = max(a, i0), min(a + n, i1)
        wet[j - j0, a0 - i0:a1 - i0] = True
        lev[j - j0, a0 - i0:a1 - i0] = levels[k]
    return wet, lev


def window_points(cells, box, margin):
    x0, x1, y0, y1 = cells
    i0 = (x0 - margin - box["west"]) * FINE
    i1 = (x1 + margin - box["west"] + 1) * FINE
    j0 = (box["north"] - (y1 + margin)) * FINE
    j1 = (box["north"] - (y0 - margin) + 1) * FINE
    return j0, j1, i0, i1


def sub_inputs(inputs, cells, extra):
    x0, x1, y0, y1 = cells
    keep = [s for s in inputs["specs"] if x0 - extra - 0.5 <= s["rect"][0] + s["rect"][2] / 2 < x1 + extra + 0.5
            and y0 - extra - 0.5 <= s["rect"][1] + s["rect"][3] / 2 < y1 + extra + 0.5]
    sub = dict(inputs)
    sub["specs"] = keep
    return sub


# =================================================================================================================================
# Multigrid PCG for  (L_w + D) x = b  on the free points of a grid (L_w: graph Laplacian, edge weights wh (H, W-1), wv (H-1, W))
# =================================================================================================================================
def neighbour_sum(x, wh, wv):
    nb = np.zeros_like(x)
    nb[:, :-1] += wh * x[:, 1:]
    nb[:, 1:] += wh * x[:, :-1]
    nb[:-1, :] += wv * x[1:, :]
    nb[1:, :] += wv * x[:-1, :]
    return nb


class Level:
    def __init__(self, wh, wv, diag, free):
        self.wh = wh * free[:, :-1] * free[:, 1:]
        self.wv = wv * free[:-1, :] * free[1:, :]
        self.diag = np.where(free, diag, 1.0)
        self.free = free
        deg = np.zeros(free.shape)
        deg[:, :-1] += self.wh
        deg[:, 1:] += self.wh
        deg[:-1, :] += self.wv
        deg[1:, :] += self.wv
        self.dd = deg + self.diag
        self.dinv = np.where(free, 1.0 / self.dd, 0.0)
        H, W = free.shape
        jj, ii = np.mgrid[0:H, 0:W]
        self.colours = [free & ((ii + jj) % 2 == c) for c in (0, 1)]
        self.dense = None

    def A(self, x):
        return np.where(self.free, self.dd * x - neighbour_sum(x, self.wh, self.wv), 0.0)

    def gs(self, x, b, order):
        for c in order:
            m = self.colours[c]
            x = np.where(m, (b + neighbour_sum(x, self.wh, self.wv)) * self.dinv, x)
        return x


def coarsen(L):
    H, W = L.free.shape
    Hc, Wc = (H + 1) // 2, (W + 1) // 2
    ph, pw = 2 * Hc - H, 2 * Wc - W
    free = np.pad(L.free, ((0, ph), (0, pw)))
    diag = np.pad(np.where(L.free, L.diag, 0.0), ((0, ph), (0, pw)))
    wh = np.pad(L.wh, ((0, ph), (0, pw)))          # (2Hc, 2Wc-1)
    wv = np.pad(L.wv, ((0, ph), (0, pw)))          # (2Hc-1, 2Wc)
    free_c = free.reshape(Hc, 2, Wc, 2).any(axis=(1, 3))
    diag_c = diag.reshape(Hc, 2, Wc, 2).sum(axis=(1, 3))
    whc = wh[:, 1::2][:, :Wc - 1].reshape(Hc, 2, Wc - 1).sum(axis=1)
    wvc = wv[1::2, :][:Hc - 1, :].reshape(Hc - 1, Wc, 2).sum(axis=2)
    return Level(whc, wvc, diag_c, free_c)


def restrict(L, r):
    H, W = L.free.shape
    Hc, Wc = (H + 1) // 2, (W + 1) // 2
    rp = np.pad(np.where(L.free, r, 0.0), ((0, 2 * Hc - H), (0, 2 * Wc - W)))
    return rp.reshape(Hc, 2, Wc, 2).sum(axis=(1, 3))


def prolong(L, xc):
    H, W = L.free.shape
    return np.where(L.free, np.repeat(np.repeat(xc, 2, axis=0), 2, axis=1)[:H, :W], 0.0)


def dense_of(L):
    idx = -np.ones(L.free.shape, np.int64)
    fj, fi = np.nonzero(L.free)
    idx[fj, fi] = np.arange(len(fj))
    n = len(fj)
    M = np.zeros((n, n))
    M[np.arange(n), np.arange(n)] = L.dd[fj, fi]
    js, is_ = np.nonzero(L.wh > 0)
    p, q = idx[js, is_], idx[js, is_ + 1]
    M[p, q] -= L.wh[js, is_]
    M[q, p] -= L.wh[js, is_]
    js, is_ = np.nonzero(L.wv > 0)
    p, q = idx[js, is_], idx[js + 1, is_]
    M[p, q] -= L.wv[js, is_]
    M[q, p] -= L.wv[js, is_]
    # the coarsest level's inverse, made once (bake-speed 4c: two general solves a V-cycle took 15 of the tiles' 32 solver seconds); symmetric
    Linv = np.linalg.solve(np.linalg.cholesky(M), np.eye(n)) if n else None
    return (fj, fi, 0.5 * ((Linv.T @ Linv) + (Linv.T @ Linv).T)) if n else (fj, fi, None)


class Multigrid:
    def __init__(self, fine, coarsest=600, sweeps=2):
        self.levels = [fine]
        while int(self.levels[-1].free.sum()) > coarsest and min(self.levels[-1].free.shape) > 3:
            self.levels.append(coarsen(self.levels[-1]))
        self.sweeps = sweeps
        self.coarse = dense_of(self.levels[-1])

    def vcycle(self, k, b):
        L = self.levels[k]
        if k == len(self.levels) - 1:
            fj, fi, Minv = self.coarse
            x = np.zeros(L.free.shape)
            if Minv is not None:
                x[fj, fi] = Minv @ b[fj, fi]
            return x
        x = np.zeros(L.free.shape)
        for _ in range(self.sweeps):
            x = L.gs(x, b, (0, 1))
        r = b - L.A(x)
        x = x + prolong(L, self.vcycle(k + 1, restrict(L, r)))
        for _ in range(self.sweeps):
            x = L.gs(x, b, (1, 0))
        return x

    def pcg(self, b, tol=TOL):
        L = self.levels[0]
        b = np.where(L.free, b, 0.0)
        bn = math.sqrt(float((b * b).sum())) or 1.0
        x = np.zeros_like(b)
        r = b.copy()
        z = self.vcycle(0, r)
        p = z.copy()
        rz = float((r * z).sum())
        it = 0
        rel = 1.0
        while it < SAFETY_CAP:
            it += 1
            Ap = L.A(p)
            alpha = rz / float((p * Ap).sum())
            x += alpha * p
            r -= alpha * Ap
            rel = math.sqrt(float((r * r).sum())) / bn
            if rel < tol:
                break
            z = self.vcycle(0, r)
            rz2 = float((r * z).sum())
            p = z + (rz2 / rz) * p
            rz = rz2
        # the true residual (not the recurrence)
        true = math.sqrt(float(((b - L.A(x)) ** 2).sum())) / bn
        return x, it, true


# =================================================================================================================================
# Words
# =================================================================================================================================
def sentences(text):
    return [s for s in re.split(r"(?<=[.!?])\s+", text or "") if s.strip()]


def word_number(s):
    s = s.lower().replace("-", " ").strip()
    s = re.sub(r"^(a|an|some|about|nearly|almost)\s+", "", s)
    if s.isdigit():
        return float(s)
    if s in NUM_WORDS:
        return float(NUM_WORDS[s])
    parts = s.split()
    if parts and all(p in NUM_WORDS for p in parts):
        return float(sum(NUM_WORDS[p] for p in parts))
    return None


OF_FACE = re.compile(r"\b(north|south|east|west)(east|west)?\s+of\s+(?:a|an|the|this)\s+(?:[a-z]+\s+){0,2}?(cliffs?|precipices?|escarpments?|scarps?|walls?|ledges?|rock|mountains?|ranges?)\b", re.I)
LEDGE_ON = re.compile(r"\b(ledges?|shelf|shelves|eyries?)\b", re.I)
LEDGE_NEAR_NAME = re.compile(r"\b(below|under|beneath|beside)\s+(?:a|an|the)\s+(ledge|shelf)\b", re.I)
LEDGE_THIS = re.compile(r"\bthis\s+(?:[a-z]+\s+){0,2}(ledge|shelf)\b", re.I)
LEDGE_ABOVE = re.compile(r"\b(above you|climb up to|reach)\b[^.]*\b(ledge|shelf)\b|\b(ledge|shelf)\b[^.]*\b(above you|overhead)\b", re.I)
PATH_UP = re.compile(r"\b(path|trail|way|track|steps?)\b[^.]*\b(up|upwards?)\b", re.I)
OPP = vocab.opposite(4, as_letters=True)


def read_words(rid, name, desc, nb_names=None):
    """What a room's words say, sentence by sentence (round 2: a face angle only on the sides the sentence names, by direction words or by
    the name of the room across; "north of a cliff" names the side opposite; a sentence that names no side only marks the room's character).
    Returns (faces {letter: angle}, relations, primitive, notes, extra {"stony", "ledge", "path_up"})."""
    faces, rel, notes = {}, [], []
    extra = {"stony": False, "ledge": None, "path_up": False}
    for s in sentences(desc):
        ang = 84.0 if FACE80.search(s) else (60.0 if FACE60.search(s) else (45.0 if FACE45.search(s) else None))
        dirs = set()
        flipped = set()
        for m in OF_FACE.finditer(s):
            for g in (m.group(1), m.group(2)):
                if g:
                    flipped.add(g[0].lower())
        for m in DIRW.finditer(s):
            for g in (m.group(1), m.group(2)):
                if g:
                    dirs.add(g[0].lower())
        # "you are north of a cliff": the cliff is to the south
        dirs = (dirs - flipped) | {OPP[l] for l in flipped}
        for other, (letter, oname) in (nb_names or {}).items():
            on = re.sub(r"^(a|an|the)\s+", "", (oname or "").lower()).strip()
            if len(on) >= 6 and on in s.lower() and on not in (name or "").lower():
                dirs.add(letter)
        if ang is not None:
            if dirs:
                for letter in dirs:
                    faces[letter] = max(faces.get(letter, 0.0), ang)
                notes.append(("angle %d %s" % (ang, "".join(sorted(dirs))), s.strip()[:160]))
            else:
                extra["stony"] = extra["stony"] or ang >= 60.0
                notes.append(("character stony (no side named)" if ang >= 60.0 else "character steep (no side named)", s.strip()[:160]))
        if PATH_UP.search(s):
            extra["path_up"] = True
            extra["path_dirs"] = sorted(dirs)
        if LEDGE_ABOVE.search(s) and extra["ledge"] is None:
            extra["ledge"] = ("above", sorted(dirs), s.strip()[:160])
        if LEDGE_THIS.search(s) and extra["ledge"] is None:
            extra["ledge"] = ("on", sorted(dirs), s.strip()[:160])
        m = RISE_NUMBER.search(s)
        if m:
            n = word_number(m.group(1))
            if n is not None:
                v = n * (FOOT if m.group(2).lower().startswith(("f",)) else 3 * FOOT)
                rel.append({"kind": "rise", "room": rid, "value": round(v, 2), "words": s.strip()[:160]})
        m = HIGH_NUMBER.search(s)
        if m and dirs and FACE80.search(s):
            n = word_number(m.group(1))
            if n is not None:
                v = n * (FOOT if m.group(2).lower().startswith("f") else 3 * FOOT)
                up = bool(re.search(r"\b(rises?|above|towers?|looms?)\b", s, re.I))
                rel.append({"kind": "drop_across", "room": rid, "sides": sorted(dirs), "value": round(v if not up else -v, 2), "words": s.strip()[:160]})
        m = BLOCKS.search(s)
        if m and dirs:
            step = 3.0 if re.search(r"escarpment|cliff|scarp|wall", m.group(1), re.I) else 2.0
            rel.append({"kind": "higher_across", "room": rid, "sides": sorted(dirs), "value": step, "words": s.strip()[:160]})
    prim = None
    if ON_TOP.search(name or ""):
        prim = ON_TOP.search(name).group(1).lower()
    # the room's name says where the ledge is: below / under one (a shelf above it, in the face its cliff sentence names), or on one
    if LEDGE_NEAR_NAME.search(name or ""):
        cliff_sides = sorted(l for l, a in faces.items() if a >= 75.0)
        extra["ledge"] = ("above", cliff_sides, "name: " + name)
    elif LEDGE_ON.search(name or "") and extra["ledge"] is None:
        extra["ledge"] = ("on", [], "name: " + name)
    if extra["ledge"] and extra["ledge"][0] == "on" and prim is None:
        prim = "ledge"
    return faces, rel, prim, notes, extra


from bake.steps import step_of  # noqa: E402,F401  (moved to bake/steps.py)


# =================================================================================================================================
# Geometry helpers
# =================================================================================================================================
def shared_side(ra, rb):
    """(letter of a's side toward b, midpoint (x, y) in cells, length in cells) if the rects share a side, else None."""
    aw, as_, aww, ahh = ra
    bw, bs, bww, bhh = rb
    e = 1e-6
    oy = min(as_ + ahh, bs + bhh) - max(as_, bs)
    ox = min(aw + aww, bw + bww) - max(aw, bw)
    if abs((aw + aww) - bw) < e and oy > e:
        return "e", (aw + aww, max(as_, bs) + oy / 2), oy
    if abs(aw - (bw + bww)) < e and oy > e:
        return "w", (aw, max(as_, bs) + oy / 2), oy
    if abs((as_ + ahh) - bs) < e and ox > e:
        return "n", (max(aw, bw) + ox / 2, as_ + ahh), ox
    if abs(as_ - (bs + bhh)) < e and ox > e:
        return "s", (max(aw, bw) + ox / 2, as_), ox
    return None


def dilate(mask, k):
    out = mask.copy()
    for _ in range(k):
        p = np.pad(out, 1)
        out = out | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    return out


def tile_blend(ins):
    """A tile's weight over its window, `ins` its own cells' points: 1 there, easing down over BLEND points round them, 0 past (the
    distance capped at BLEND + 1: capped at BLEND every point past the ring took 1/9 of the tile's land, FIX.316 PS-5)."""
    dist = dist_points(ins, BLEND + 1)
    wgt = np.clip(1.0 - dist / float(BLEND + 1), 0.0, 1.0)
    wgt[ins] = 1.0
    return wgt


def dist_points(mask, most):
    """Chamfer-ish distance in points (4-neighbour rings) from a mask, up to `most`."""
    d = np.full(mask.shape, float(most))
    grown = mask.copy()
    d[grown] = 0.0
    for k in range(1, most):
        grown = dilate(grown, 1)
        d = np.where(grown & (d >= most), float(k), d)
    return d


def opening_sides(C):
    """{(room, side letter): entrance} of the ways whose land door_openings() holds at their room's floor: a portal's door that may stand
    in a face (DOOR_ICONS) and every building's front (building_fronts.PIECES) of a portal or a legend's home (FRONT_DISPLAYS), laid or
    moved or unlaid alike (the seat comes after the land: bake/building_fronts.py reads the land this opening leaves)."""
    from bake import building_fronts as bf
    out = {}
    for e in getattr(C, "entrances", None) or []:
        letter = {"north": "n", "east": "e", "south": "s", "west": "w"}.get(e.get("side"))
        if letter is None or e.get("display") not in FRONT_DISPLAYS or (str(e["room"]), letter) in (getattr(C, "gem_sides", None) or ()):
            continue                            # (a gem's way in is the gem's, no front's: surface_bake's gem_sides)
        if (e.get("display") == "portal" and e.get("icon") in DOOR_ICONS) or e.get("icon") in bf.PIECES:
            out.setdefault((str(e["room"]), letter), e)
    return out


def door_openings(C, rooms, planes, pv, reg_set, ex_c, ny_c, owner, land_before, decked=()):
    """The openings of the portals' doors in a window (the user, 2026-10-21: "Doors beat side facts"): for every way of opening_sides() on a
    compass side of a room of the world's storey 0 (a portal's door in a face, DOOR_ICONS; a building's front, its pad), a box round its door (surface_bake.door_point(): on the side's line,
    at the footprint's middle along it) DOOR_OPEN_HALF either way along the side, from DOOR_OPEN_IN inside the side to the footprint's middle (DOOR_OPEN_OUT at least) past
    it, fading out over DOOR_OPEN_FADE; no building's front of a room in `decked` (its floor a deck). Returns (weight 0..1, target: the
    door's floor, the records). One rule:
    in an opening no side fact's strip, catalogue wall or footprint hold stands; the facts keep the rest of their side."""
    w = np.zeros(ex_c.shape)
    t = np.full(ex_c.shape, np.inf)
    recs = []
    from bake import building_fronts as bf
    for (rid, letter), e in sorted(opening_sides(C).items()):
        if rid not in rooms or rid not in planes or any(len(c) > 2 and int(c[2]) != 0 for c in e.get("cells") or []):
            continue
        front = e.get("icon") in bf.PIECES
        if front and rid in decked:
            # a front off a room whose floor is a deck (a bridge's, a dock's or a pier's: `decked`) is the seat's own (building_fronts: a gap
            # past a bridge's line, a dock's deck_plate()); the land past its side is the water's bank, not a pad (118836 E's house off its
            # bridge stood 1.6 under the land the pad raised before it, entrances_smoke)
            continue
        half = max(DOOR_OPEN_HALF, bf.SIZES[e["icon"]][0] / 2.0 + bf.SIDE_PAD) if front else DOOR_OPEN_HALF
        r = rooms[rid]
        dx, dy = surface_cuts.door_point(C, r, letter)
        ex, ny = surface_cuts.SIDE_VEC[letter]
        if ex:
            along, out = (ny_c - dy) * 16.0, (ex_c - dx) * 16.0 * ex
        else:
            along, out = (ex_c - dx) * 16.0, (ny_c - dy) * 16.0 * ny
        cells = e.get("cells") or []
        mid = (sum(float(c[0] if ex else c[1]) for c in cells) / len(cells)) if cells else None
        side_at = dx if ex else dy
        # to the footprint's middle, DOOR_OPEN_OUT at least; with no footprint (the model inside its room against the side) a mouth in the
        # face only (bake/doors.py out_reach())
        from bake.doors import out_reach
        deep = min(max(DOOR_OPEN_OUT, ((mid - side_at) * (ex or ny) * 16.0) if mid is not None else 0.0), 16.0) if cells \
            else out_reach(cells, DOOR_OPEN_FADE)[0]
        if front:
            deep = min(max(deep, bf.SIZES[e["icon"]][1] + bf.BACK_PAD), 16.0)       # the model's whole depth and its back pad
        reach = (np.abs(along) <= half + DOOR_OPEN_FADE) & (out >= -DOOR_OPEN_IN - DOOR_OPEN_FADE) & (out <= deep + DOOR_OPEN_FADE)
        if not reach.any():
            continue
        # the door's floor: the room's (the client seats a portal's model at its room's floor, LocalSpaceRoot.seat_on_door_floor()), not
        # its plane at the side, which a room tilting up toward its door stands over it (118575, 8640)
        floor = float(planes[rid][0])
        wk = ((1.0 - smoothstep(half, half + DOOR_OPEN_FADE, np.abs(along)))
              * smoothstep(-DOOR_OPEN_IN - DOOR_OPEN_FADE, -DOOR_OPEN_IN, out) * (1.0 - smoothstep(deep, deep + DOOR_OPEN_FADE, out)))
        wk = np.where(reach, wk, 0.0)
        w = np.maximum(w, wk)
        t = np.where(wk > 0, np.minimum(t, floor + 0.05), t)
        recs.append({"room": rid, "side": letter, "floor": round(floor, 2), "points": int((wk > 0).sum()), "in_region": rid in reg_set,
                     "front": e["icon"] if front else ""})
    return w, np.where(np.isfinite(t), t, land_before), recs


# =================================================================================================================================
# One region
# =================================================================================================================================
def classify(r, plate, descs):
    """built | cultivated | natural | water | bridge; and why."""
    name, desc, lflags, _ = descs.get(r["id"], (r["name"], "", [], []))
    if r.get("kind") == "bridge":
        return "bridge", "a bridge's deck (heights.json fixed)"
    if r["terrain"] in WATER_TERRAINS or r["cls"] == "water":
        return "water", "terrain " + r["terrain"]
    if plate["kind"] in ("built", "floor", "socket"):
        return "built", "plate " + plate["kind"]          # (a socket's bed, FEAT.287: held flat at its level by the planes)
    if r["terrain"] in ("CITY", "INDOORS"):
        return "built", "terrain " + r["terrain"]
    if re.search(r"\b(house|hall|shop|street|dock|deck|terrace|inn|tavern|store|smithy)\b", name, re.I):
        return "built", "name"
    if r["terrain"] == "ROAD":
        return "cultivated", "terrain ROAD"
    if any("ROAD" in fl for d, _, fl in r["exits"] if d in ("north", "east", "south", "west")):
        return "cultivated", "ROAD exit"
    if re.search(r"\b(bridge|tower)\b", name, re.I):
        return "cultivated", "name"
    return "natural", ""


def run_region(pc, C, key, inputs, descs, today):
    """One region (REGIONS[key], a tile of the stage): the rooms' planes, the faces, one membrane solve, the water and the style. Returns
    (the report: side facts, door openings, solve; the result: the window, its core, the new land with and without style, the game's
    records and the debug fields). The steps are bake/planes_region.py's STEPS over a RegionContext."""
    from bake import planes_region
    return planes_region.run(pc, C, key, inputs, descs, today)


# =================================================================================================================================
# Water: carve and fill
# =================================================================================================================================
## The river's bends (FEAT.91 package 12): a bank point on the outside of a bend that turns by more than BEND_LEAST (the sine of the
## angle between a segment and the next) is a cut bank, rising CUT_BANK_RISE a unit from the water over CUT_BANK_REACH (steep: package 8
## tags such a face beside running water the "cut bank" family); one on the inside a gravel bar, BAR_RISE a unit over BAR_REACH, the
## points under BAR_OVER over the water painted gravel (paint_classes.bin's stony weight).
BEND_LEAST = 0.25
CUT_BANK_RISE = 1.6
CUT_BANK_REACH = 3.0
BAR_RISE = 0.12
BAR_REACH = 8.0
BAR_OVER = 0.9


def bend_turns(segs):
    """Each segment's turn (-1..1, the sine of the angle to the segments that meet it at its ends, their mean; positive one way round
    on the points' (i, j) axes): the one before at its start, the ones after at its end."""
    ends = collections.defaultdict(list)
    for n, sg in enumerate(segs):
        ends[(round(sg[0][0], 1), round(sg[0][1], 1))].append((n, 0))
        ends[(round(sg[1][0], 1), round(sg[1][1], 1))].append((n, 1))
    turns = np.zeros(len(segs))
    for n, sg in enumerate(segs):
        a, b = np.array(sg[0], float), np.array(sg[1], float)
        d = b - a
        L = float(np.hypot(*d))
        if L < 1e-6:
            continue
        d /= L
        got = []
        for m, at in ends[(round(sg[1][0], 1), round(sg[1][1], 1))]:
            if m == n:
                continue
            q = np.array(segs[m][1 - at], float) - b
            lq = float(np.hypot(*q))
            if lq > 1e-6:
                got.append(d[0] * q[1] / lq - d[1] * q[0] / lq)
        for m, at in ends[(round(sg[0][0], 1), round(sg[0][1], 1))]:
            if m == n:
                continue
            q = a - np.array(segs[m][1 - at], float)
            lq = float(np.hypot(*q))
            if lq > 1e-6:
                got.append(q[0] / lq * d[1] - q[1] / lq * d[0])
        turns[n] = float(np.mean(got)) if got else 0.0
    return turns


def bend_sides(segs, seg_at, best_d, half, i0, j0):
    """(outer, inner) masks of the window's points beside the water (past a segment's half width, within BAR_REACH): outside or inside a
    bend that turns by BEND_LEAST or more. A point's side of its nearest segment by the cross product on the same (i, j) axes as
    bend_turns(): the outside of a bend is the side the segment turns away from."""
    H, W = seg_at.shape
    outer = np.zeros((H, W), bool)
    inner = np.zeros((H, W), bool)
    if not segs:
        return outer, inner
    turns = bend_turns(segs)
    near = (seg_at >= 0) & np.isfinite(best_d) & (best_d > half) & (best_d <= half + BAR_REACH)
    if not near.any():
        return outer, inner
    jj, ii = np.nonzero(near)
    n = seg_at[jj, ii]
    a = np.array([sg[0] for sg in segs], float)
    b = np.array([sg[1] for sg in segs], float)
    ax, ay = a[n, 0] - i0, a[n, 1] - j0
    dx, dy = b[n, 0] - a[n, 0], b[n, 1] - a[n, 1]
    side = np.sign(dx * (jj - ay) - dy * (ii - ax))
    t = turns[n]
    strong = np.abs(t) >= BEND_LEAST
    outer[jj, ii] = strong & (side * t < 0)
    inner[jj, ii] = strong & (side * t > 0)
    return outer, inner


def channel_half(half, bank, j0, i0):
    """The channels' half widths (units, an array over the window whose first point is row j0, column i0 of the world's grid) wandering by
    the world's points (CHANNEL_WANDER_*), a canyon's (bank rise 2 and more) as they are."""
    from bake.noise import value_noise
    H, W = half.shape
    Y, X = np.mgrid[j0:j0 + H, i0:i0 + W].astype(np.float64)
    wob = CHANNEL_WANDER_LEAST + CHANNEL_WANDER * value_noise(X / CHANNEL_WANDER_SCALE + 11.3, Y / CHANNEL_WANDER_SCALE + 57.1)
    return np.where(bank >= 2.0, half, half * wob)


def course_levels(pts, win, runs_today, levels_today, fine_today, water_near, ceiling):
    """A hand course's water level at each of its dense points `pts` (n x 2, points, upstream first) for the tile's window `win` (j0, j1,
    i0, i1), at most `ceiling` (n), and never rising downstream. Read only within COURSE_READ points of the window (the tile's reach:
    a far tile committed or not before this one forked never changes it): today's water where the point is wet (an earlier tile's or
    the water stage's level), else the level of a room of water within 8 points (water_near [(ci, cj, level)]), else the land, which
    is the course's level only where today has no water on it. Never the land under today's water outside the window: that is the
    course's carved bed, a bed's depth under the level, and the minimum carried downstream stepped the water down at every tile
    (FIX.316 PS-4). The points past the reach take the level of the nearest point read (upstream ones the first, downstream the last)."""
    j0, j1, i0, i1 = win
    R = COURSE_READ
    wet, lev = water_window(runs_today, levels_today, j0 - R, j1 + R, i0 - R, i1 + R)
    vals = np.full(len(pts), np.inf)
    for n, (pi_, pj_) in enumerate(pts):
        jj, ii = int(round(pj_)), int(round(pi_))
        if not (j0 - R <= jj < j1 + R and i0 - R <= ii < i1 + R):
            continue
        if wet[jj - j0 + R, ii - i0 + R]:
            vals[n] = float(lev[jj - j0 + R, ii - i0 + R])
            continue
        best = None
        for ci, cj, level in water_near:
            dd = math.hypot(ci - pi_, cj - pj_)
            if dd < 8 and (best is None or dd < best[0]):
                best = (dd, level)
        vals[n] = best[1] if best else float(fine_today[min(max(jj, 0), fine_today.shape[0] - 1), min(max(ii, 0), fine_today.shape[1] - 1)])
    read = np.isfinite(vals)
    if read.any():
        first = int(np.argmax(read))
        vals[:first] = vals[first]                 # (upstream of the reach: as its first point read)
    return np.minimum.accumulate(np.minimum(vals, ceiling))


def carve_and_fill(h, win, rooms, win_ids, plates, planes, klass, owner, is_bridge, C, descs, today_land, fine_today, runs_today, levels_today, box, keep_off=(None, None), waded=(), walls=None):
    (j0, j1, i0, i1), (H, W) = win, h.shape
    walls = np.zeros((H, W), bool) if walls is None else np.asarray(walls, bool)      # the canyons' held walls and lips (abrupt_face.wall_points(), FEAT.227): never cut or wet, the river runs on the bed between them
    water_ids = [i for i in win_ids if klass[i] == "water"]
    if not water_ids and not C.rivers:
        return h, np.zeros(h.shape, bool), np.full(h.shape, np.nan), {"rooms": 0}
    lvl = {i: planes[i][0] for i in water_ids}
    canyon_room = {i for i in water_ids if CANYON_WORDS.search(descs.get(i, ("", ""))[1] or "") or i in (getattr(C, "canyon_members", None) or ())}
    # downstream: FLOW exits; else by level (the higher feeds the lower)
    segs = []          # (p0, p1 in points, level0, level1, flat0, flat1 in points, (half, depth, bank))
    seen = set()
    for a in water_ids:
        for d, ts, fl in rooms[a]["exits"]:
            if d not in ("north", "east", "south", "west"):
                continue
            for b in ts:
                if b not in lvl or (b, a) in seen or (a, b) in seen:
                    continue
                # (a little apart is joined too, as the water stage joins them: water_bake.WATER_GAP, FIX.271)
                if rects_meet(rooms[a]["rect"], rooms[b]["rect"]) is False and not water_joins.gap_touch(rooms[a]["rect"], rooms[b]["rect"]):
                    continue
                seen.add((a, b))
                up, dn = (a, b)
                if "FLOW" in fl:
                    up, dn = a, b
                elif any(a in ts2 and "FLOW" in fl2 for d2, ts2, fl2 in rooms[b]["exits"]):
                    up, dn = b, a
                elif lvl[a] < lvl[b]:
                    up, dn = b, a
                pu, pd = plates[up], plates[dn]
                ch = canyon_planes.channel([i for i in (up, dn) if i in canyon_room], C.canyon_halves, CANYON, CHANNEL.get(rooms[dn]["terrain"], CHANNEL["WATER"]))
                ru, rd = float(np.mean(pu["radii"])) / UNIT, float(np.mean(pd["radii"])) / UNIT
                segs.append(((pu["ci"], pu["cj"]), (pd["ci"], pd["cj"]), lvl[up], min(lvl[dn], lvl[up]), ru, rd, ch, (up, dn)))
    # under a bridge the river runs on (water_bake.water_links()'s joins under the decks, FIX.271: A Bridge over the Tributary 875 between
    # 104453 and 104347, "So we just need a river connection under the bridge"): the higher room feeds the lower
    wet_rooms = {i: {"rect": tuple(rooms[i]["rect"]), "cx": rooms[i]["rect"][0] + rooms[i]["rect"][2] / 2.0,
                     "cy": rooms[i]["rect"][1] + rooms[i]["rect"][3] / 2.0} for i in water_ids if rooms[i].get("rect") is not None}
    decks = {i: {"rect": tuple(rooms[i]["rect"]), "cx": rooms[i]["rect"][0] + rooms[i]["rect"][2] / 2.0,
                 "cy": rooms[i]["rect"][1] + rooms[i]["rect"][3] / 2.0} for i in win_ids if klass.get(i) == "bridge" and rooms[i].get("rect") is not None}
    joins, nodes = (water_joins.water_links(wet_rooms, decks)[1:] if wet_rooms and decks else ({}, {}))
    # ... and with water on one side of the deck only, the water runs from the room beside to under the deck's middle (water_bake's
    # bridge_nodes: 3474, 20238, 21517, 116934 and 118835 were dry under their decks after the tiles, FIX.271's trial of 2026-10-25)
    for bid, near in sorted(nodes.items(), key=lambda kv: int(kv[0])):
        mid = pt_of(decks[bid]["cx"], decks[bid]["cy"])
        for a in near:
            if a not in plates:
                continue
            pa = plates[a]
            ch = canyon_planes.channel([a] if a in canyon_room else [], C.canyon_halves, CANYON, CHANNEL.get(rooms[a]["terrain"], CHANNEL["WATER"]))
            segs.append(((pa["ci"], pa["cj"]), (mid[0], mid[1]), lvl[a], lvl[a], float(np.mean(pa["radii"])) / UNIT, 0.0, ch, (a, a)))   # (the water under the deck is the room's)
    fall_keys = set(water_joins.fall_links(getattr(C, "falls", None) or [], lvl))   # FEAT.137 P3: a fall a channel whatever its exits, stepped at its lip
    for a, b in sorted(joins) + sorted(fall_keys):
        if (a, b) in seen or (b, a) in seen:
            continue
        seen.add((a, b))
        up, dn = (a, b) if lvl[a] >= lvl[b] else (b, a)
        pu, pd = plates[up], plates[dn]
        ch = canyon_planes.channel([i for i in (up, dn) if i in canyon_room], C.canyon_halves, CANYON, CHANNEL.get(rooms[dn]["terrain"], CHANNEL["WATER"]))
        ru, rd = float(np.mean(pu["radii"])) / UNIT, float(np.mean(pd["radii"])) / UNIT
        segs.append(((pu["ci"], pu["cj"]), (pd["ci"], pd["cj"]), lvl[up], min(lvl[dn], lvl[up]), ru, rd, ch, (up, dn)))
    # the hand courses: today's level along them, made never to rise downstream
    water_near = [(plates[i]["ci"], plates[i]["cj"], lvl[i]) for i in water_ids]
    for rv in C.rivers:
        pts = rv["dense"]
        inside = (pts[:, 0] >= i0 - 8) & (pts[:, 0] < i1 + 8) & (pts[:, 1] >= j0 - 8) & (pts[:, 1] < j1 + 8)
        if not inside.any():
            continue
        # round 5c: a course's water stands no higher than the floor of a dry room beside it (Broken Trail 8441/8443 beside RV.1): its stand
        # would be dry ground under the water's level
        ceiling = np.full(len(pts), np.inf)
        for i in win_ids:
            if klass.get(i) in ("water", "bridge") or i not in plates:
                continue
            p_ = plates[i]
            near_ = np.hypot(pts[:, 0] - p_["ci"], pts[:, 1] - p_["cj"]) * UNIT <= float(np.max(p_["radii"])) + COURSE_BERTH
            ceiling = np.where(near_, np.minimum(ceiling, planes[i][0] - 0.3), ceiling)
        vals = course_levels(pts, win, runs_today, levels_today, fine_today, water_near, ceiling)
        # round 5c: a hand course's water is its width wide (rv `width`, cells), its bed a sensible depth under its level; a canyon keeps
        # its steep walls (the bank's rise), not a bed 7 under the water
        half_w = max(float(rv.get("width", 0.5)) * 16.0 / 2.0, (rv["canyon"]["half"] + 0.8) if rv.get("canyon") else 3.0)
        ch = (half_w, COURSE_DEPTH, 3.0 if rv.get("canyon") else 0.6)
        for k in range(len(pts) - 1):
            segs.append(((pts[k][0], pts[k][1]), (pts[k + 1][0], pts[k + 1][1]), vals[k], vals[k + 1], 0.0, 0.0, ch, (rv["id"], k)))
    # nearest centreline sample for every point within reach: level, half width, depth, bank
    reach_u = CHANNEL_REACH
    best_d = np.full((H, W), np.inf)
    lev = np.full((H, W), np.nan)
    half = np.zeros((H, W))
    depth = np.zeros((H, W))
    bank = np.zeros((H, W))
    seg_at = np.full((H, W), -1, np.int64)
    spar = np.zeros((H, W))
    for n_seg, (p0, p1, l0, l1, f0, f1, ch, _) in enumerate(segs):
        a = np.array(p0) - np.array([i0, j0])
        b = np.array(p1) - np.array([i0, j0])
        rpt = int(reach_u / UNIT) + 2
        xa, xb = max(int(min(a[0], b[0])) - rpt, 0), min(int(max(a[0], b[0])) + rpt + 2, W)
        ya, yb = max(int(min(a[1], b[1])) - rpt, 0), min(int(max(a[1], b[1])) + rpt + 2, H)
        if xa >= xb or ya >= yb:
            continue
        Y, X = np.mgrid[ya:yb, xa:xb]
        ab = b - a
        L2 = float((ab ** 2).sum())
        s = np.clip(((X - a[0]) * ab[0] + (Y - a[1]) * ab[1]) / max(L2, 1e-9), 0, 1)
        dd = np.hypot(X - (a[0] + s * ab[0]), Y - (a[1] + s * ab[1])) * UNIT
        L = math.sqrt(L2)
        sa = 0.5 if _ in fall_keys else min(f0 / max(L, 1e-9), 0.5)      # flat in each stand radius, linear between; a fall's steps at its lip
        sb_ = 0.5 if _ in fall_keys else max(1.0 - f1 / max(L, 1e-9), 0.5)
        u = np.clip((s - sa) / max(sb_ - sa, 1e-9), 0, 1)
        lv = l0 + (l1 - l0) * u
        take = dd < best_d[ya:yb, xa:xb]
        best_d[ya:yb, xa:xb][take] = dd[take]
        lev[ya:yb, xa:xb][take] = lv[take]
        half[ya:yb, xa:xb][take] = ch[0]
        depth[ya:yb, xa:xb][take] = ch[1]
        bank[ya:yb, xa:xb][take] = ch[2]
        seg_at[ya:yb, xa:xb][take] = n_seg
        spar[ya:yb, xa:xb][take] = s[take]
    water_owner = np.zeros((H, W), bool)
    for i in water_ids:
        k = C.plate_index[i]
        water_owner |= (owner == k) & ~walls
    land_held = ((owner >= 0) & ~water_owner & ~is_bridge) | walls
    if keep_off[0] is not None and keep_off[0].shape == land_held.shape:
        # a held dry core wins over the channel, with a berth round it -- but never across the channel's middle: a river that runs over a
        # dry room's core edge keeps a way through (tiles, the user at 8299 Sharp Bend: the river cut off at the room's north edge)
        mid = np.isfinite(best_d) & (best_d <= RIVER_THROUGH)
        land_held = land_held | (keep_off[0] & ~water_owner & ~mid)
    has = np.isfinite(best_d)
    # the channel, its half width wandering along it (FIX.295)
    half = channel_half(half, bank, j0, i0)
    tube = has & (best_d <= half)
    prof = lev - water_verdict.SHEET_BED - (depth - water_verdict.SHEET_BED) * (1.0 - (best_d / np.maximum(half, 1e-9)) ** 2)
    out = h.copy()
    carve = tube & ~land_held
    course_seg = np.array([not (sg[7][0] in lvl) for sg in segs] + [False])
    on_course = course_seg[np.where(seg_at >= 0, seg_at, len(segs))]
    # a hand course's bed is its profile (raised where the land lay deeper, carved where higher); a room river's is carved only
    out = np.where(carve & on_course, prof, np.where(carve, np.minimum(out, prof), out))
    # the water rooms' stand areas: the bed under their level
    wl_room = np.full((H, W), np.nan)
    disc_of = np.full((H, W), -1, np.int64)       # the plate whose middle's disc a point is (labelled that room's water below)
    for i in water_ids:
        k = C.plate_index[i]
        m = (owner == k) & ~walls
        wl_room[m] = lvl[i]
        dep = (CANYON if i in canyon_room else CHANNEL.get(rooms[i]["terrain"], CHANNEL["WATER"]))[1]
        if i in waded:
            dep = min(dep, WADE_DEPTH)
        out = np.where(m, np.minimum(out, lvl[i] - dep), out)
        # its middle is always its water (a disc of STAND_DISC points), whatever plate holds the points there: a room of water under a
        # bridge's deck shares the deck's cell, and the deck's plate owns its stand (under_bridge_smoke: the Nen-i-Sul bed at the level)
        pl = plates.get(i)
        if pl is not None:
            jj, ii = np.ogrid[0:H, 0:W]
            disc = ((ii - (pl["ci"] - i0)) ** 2 + (jj - (pl["cj"] - j0)) ** 2 <= STAND_DISC ** 2) & ~walls
            out = np.where(disc, np.minimum(out, lvl[i] - dep), out)
            wl_room[disc & np.isnan(wl_room)] = lvl[i]
            disc_of[disc & (disc_of < 0)] = k
            water_owner = water_owner | disc
    lev = np.where(np.isnan(wl_room), lev, wl_room)
    wet = carve | water_owner
    if keep_off[1] is not None and keep_off[1].shape == wet.shape:
        # a water room's stand beside a dry room's held core (8207's ledge in 8080/8194's gorge): dry at the water's level there, so the
        # water never wraps the core within the census's reach
        near_core = keep_off[1] & water_owner
        out = np.where(near_core, wl_room, out)
        wet &= ~near_core
    # the banks: carved to the bank slope (a canyon's walls), the low land beside the water filled to the level (a levee)
    # a canyon's walls are carved back 10 units; elsewhere only a point of bank (the solve already brought the land to the water rooms' level)
    # FEAT.91 package 12 (ADVICE-GEOMETRY.md 2.4): the river's own bends shape its banks: on the outside of a bend a cut bank (steep, the
    # land kept up to the water: package 8's face_kinds tags it the "cut bank" family, running water beside), on the inside a gravel bar
    # (gentle and wide, the gravel painted): bend_sides()
    outer, inner = bend_sides(segs, seg_at, best_d, half, i0, j0)
    bank = np.where(outer & (bank < 2.0), np.maximum(bank, CUT_BANK_RISE), np.where(inner & (bank < 2.0), np.minimum(bank, BAR_RISE), bank))
    bank_reach = np.where(bank >= 2.0, np.where(outer, CUT_BANK_REACH, 10.0), np.where(inner, BAR_REACH, UNIT))
    bankzone = has & (best_d > half) & (best_d <= half + bank_reach) & ~land_held & ~wet
    with np.errstate(invalid="ignore"):
        wall = lev - 0.2 + bank * (best_d - half)
    out = np.where(bankzone, np.minimum(out, np.maximum(wall, lev + LEVEE)), out)
    bars = bankzone & inner & (out <= lev + BAR_OVER)
    cuts_bank = bankzone & outer
    # the fill (5.1 step 5): within the banks every point whose bed lies under the line's level is water
    from bake.noise import value_noise
    Yf, Xf = np.mgrid[j0:j0 + H, i0:i0 + W].astype(np.float64)
    fill_reach = FILL_REACH + FILL_WANDER * value_noise(Xf / CHANNEL_WANDER_SCALE + 73.1, Yf / CHANNEL_WANDER_SCALE + 19.7)
    # what the fill never takes: a dry room's held core (and its berth), a built room's or a bridge's stand (FIX.295)
    built_ks = [C.plate_index[i] for i in win_ids if klass.get(i) in ("built", "bridge") and i in C.plate_index]
    keep = is_bridge | walls | (np.isin(owner, built_ks) if built_ks else np.zeros((H, W), bool))
    if keep_off[0] is not None and keep_off[0].shape == keep.shape:
        keep = keep | (keep_off[0] & ~water_owner)
    else:
        keep = keep | land_held
    zone = has & (best_d > half) & (best_d <= half + fill_reach + LEVEE_REACH) & ~keep & ~wet
    shore = zone & (np.abs(out - lev) < SHORE_BAND)
    out = np.where(shore, out + SHORE_NOISE * (2.0 * value_noise(Xf / 2.3 + 5.9, Yf / 2.3 + 81.3) - 1.0), out)
    fill = has & (best_d > half) & (best_d <= half + fill_reach) & ~keep & ~wet & (out < lev - 0.05)
    out = np.where(fill, np.minimum(out, lev - water_verdict.SHEET_BED), out)
    wet = wet | fill
    filled = int(fill.sum())
    lowbank = zone & ~fill & (best_d > half + fill_reach) & (out < lev + LEVEE)
    out = np.where(lowbank, lev + LEVEE, out)
    # close the label: a dry point with water on both sides within CLOSE_REACH along a row, a column or a diagonal joins the water --
    # water of one level: where the waters near differ by FACE_DROP or more (a pool of its own over the river below it, 7658 A
    # Washed-out Trail over its river) the dry land between is their bank, the drop the solve laid from the one to the other; closed,
    # the low water ran up to the high one's stand and stood a straight wall on its core box (the user: "a square pool")
    closed = 0
    for _ in range(6):
        add = np.zeros((H, W), bool)
        for dy, dx in ((0, 1), (1, 0), (1, 1), (1, -1)):
            wl_ = np.zeros((H, W), bool)
            wr_ = np.zeros((H, W), bool)
            for k in range(1, CLOSE_REACH + 1):
                wl_ |= shift(wet, dy * k, dx * k)
                wr_ |= shift(wet, -dy * k, -dx * k)
            add |= wl_ & wr_
        add &= ~wet & ~land_held
        if not add.any():
            break
        # their level: the lower water near
        lv = np.full((H, W), np.inf)
        lv_hi = np.full((H, W), -np.inf)
        lvw = np.where(wet, lev, np.inf)
        lvw_hi = np.where(wet, lev, -np.inf)
        for dy in range(-CLOSE_REACH, CLOSE_REACH + 1):
            for dx in range(-CLOSE_REACH, CLOSE_REACH + 1):
                lv = np.minimum(lv, shift(lvw, dy, dx, fill=np.inf))
                lv_hi = np.maximum(lv_hi, shift(lvw_hi, dy, dx, fill=-np.inf))
        add &= ~(lv_hi - lv >= FACE_DROP)
        if not add.any():
            break
        lev = np.where(add, lv, lev)
        out = np.where(add, np.minimum(out, lv - water_verdict.SHEET_BED), out)
        wet |= add
        closed += int(add.sum())
    # a marsh's water only where its words say (FEAT.93, bake/marsh.py): the rest of a marsh room's points is wet ground just over its
    # water, in patches that wander over the whole marsh, its middle no different (a pool or an island kept at every room's middle read as a quilt "buttoned in" at the rooms, the user, 2026-10-23). After the closing, which would fill the ground between pools.
    from bake import marsh as marsh_
    jg, ig = np.mgrid[j0:j1, i0:i1]
    marsh_rects, other_rects, ponds, marsh_mids = [], [], [], []
    for i in water_ids:
        name, desc = descs.get(i, (rooms[i]["name"], "", [], []))[:2]
        # the room's whole rectangle (its plate is only its stand; the rest of its cell is the water between rooms)
        rw, rs, rww, rhh = rooms[i]["rect"][:4]
        pts = (int(round((rw + 0.5 - box["west"]) * FINE)), int(round((rw + rww + 0.5 - box["west"]) * FINE)),
               int(round((box["north"] + 0.5 - (rs + rhh)) * FINE)), int(round((box["north"] + 0.5 - rs) * FINE)))
        if marsh_.is_marshy(rooms[i]):
            marsh_rects.append(pts + (marsh_.reading({"name": name, "desc": desc})[0], lvl[i], i))     # (its level and id: planes_guard(), own_points())
            if plates.get(i) is not None:
                marsh_mids.append((plates[i]["ci"], plates[i]["cj"]))
        else:
            other_rects.append(pts)
            if marsh_.POND_NAME.search(name):
                ponds.append(pts)
    marsh_dry = np.zeros((H, W), bool)
    if marsh_rects:
        Ig, Jg = ig.astype(np.float64), jg.astype(np.float64)
        mine = wet & marsh_.reach(Ig, Jg, marsh_rects, other_rects)
        # the share blended over the rooms' sides (no room a square of its own)
        share = marsh_.share_field(Ig, Jg, marsh_rects)
        marsh_dry = mine & marsh_.dry(Ig, Jg, np.nan_to_num(share, nan=1.0))
        # a pond in the marsh: a pool with a wandering shore, the rest of its cell the marsh's ground
        for pond in ponds:
            if marsh_.in_marsh(pond, marsh_rects) and marsh_.lone_pond(pond, other_rects):
                marsh_dry |= wet & marsh_.pond_dry(Ig, Jg, pond)
    if marsh_dry.any():
        # the ground just over the water, at the water's level on a marsh room's stand (its floor: the room reads it on the grid)
        lift = marsh_.ground_lift(Ig, Jg, marsh_mids, STAND_DISC) if marsh_mids \
            else marsh_.MARSH_GROUND
        out = np.where(marsh_dry & np.isfinite(lev), np.maximum(out, lev + lift), out)
        wet, lev, out = marsh_.planes_guard(wet & ~marsh_dry, lev, out, Ig, Jg, marsh_rects, other_rects, wl_room, water_verdict.SHEET_BED)
    if keep_off[1] is not None and keep_off[1].shape == wet.shape:
        nc = keep_off[1] & water_owner
        out = np.where(nc, wl_room, out)               # the banks' fill did not reach them: their stand stays at its level exactly
        wet &= ~nc
    # the reaches (water at one level, as water_bake writes them): each water room's water (touching rooms of one level are one: a lake), the gap between two rooms split at its middle, a hand course in stretches of half a unit; every point flat at its reach's level
    union = UnionFind(key=int)
    for i in water_ids:
        union.find(i)
    parent, canon = union.parent, union.find
    for a in water_ids:
        for b in water_ids:
            if int(a) < int(b) and abs(lvl[a] - lvl[b]) < 0.01 and rects_meet(rooms[a]["rect"], rooms[b]["rect"]):
                union.join(a, b)
    pid_room = {C.plate_index[i]: i for i in water_ids}
    keys, key_idx = [], {}
    label = np.zeros((H, W), np.int64)

    def kid(k):
        if k not in key_idx:
            key_idx[k] = len(keys)
            keys.append(k)
        return key_idx[k] + 1
    wj, wi = np.nonzero(wet)
    for j, i in zip(wj.tolist(), wi.tolist()):
        o = owner[j, i]
        if o not in pid_room and disc_of[j, i] >= 0:
            # a room's middle is its own water (the disc above), not the lowest water beside it: a pool over the river kept its disc
            # points the river's, pits of the low water at the pool's edge (7658, once the closing kept the bank between them)
            o = int(disc_of[j, i])
        if o in pid_room:
            label[j, i] = kid(("room", canon(pid_room[o])))
            continue
        sg = seg_at[j, i]
        if sg < 0 or not np.isfinite(lev[j, i]):
            continue
        tag = segs[sg][7]
        if tag[0] in parent:
            label[j, i] = kid(("room", canon(tag[0] if spar[j, i] < 0.5 else tag[1])))
        else:
            label[j, i] = kid(("course", tag[0], math.floor(float(lev[j, i]) * 2.0) / 2.0))
    for m_, own_ in marsh_.own_points(wet, lev, ig, jg, marsh_rects, label):   # FIX.474: a marsh room's own pools (and its unclaimed) keep its reach
        label[own_] = kid(("room", canon(m_)))
    def key_level(k):
        return lvl[k[1]] if k[0] == "room" else k[2]
    for _ in range(12):
        todo = wet & (label == 0)
        if not todo.any():
            break
        best_l = np.full((H, W), np.inf)
        best_k = np.zeros((H, W), np.int64)
        klev = np.array([np.inf] + [key_level(k) for k in keys])
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                nk = shift(label, dy, dx, fill=0)
                nl = klev[nk]
                better = todo & (nk > 0) & (nl < best_l)
                best_l[better], best_k[better] = nl[better], nk[better]
        label = np.where(todo & (best_k > 0), best_k, label)
    wet &= label > 0
    klev = np.array([np.nan] + [key_level(k) for k in keys])
    lev_drawn = np.where(wet, np.where(np.isfinite(lev), lev, klev[label]), np.nan)
    lev = np.where(wet, klev[label], np.nan)
    # the land under each point's level (a reach's water at its own level, its bed below it)
    out = np.where(wet & ~land_held, np.minimum(out, lev - water_verdict.SHEET_BED), out)
    out = water_joins.lip_banks(out, label, klev, wet | land_held, [(key_idx.get(("room", canon(t))), key_idx.get(("room", canon(f)))) for t, f in fall_keys], LEVEE)
    out = wade.shallows(out, lev, wet & ~walls, owner, disc_of, [C.plate_index[i] for i in water_ids if rooms[i]["terrain"] == "SHALLOW" and i in C.plate_index], CHANNEL["SHALLOW"][1])
    flows = collections.defaultdict(lambda: np.zeros(2))
    for (p0, p1, l0, l1, f0, f1, ch, tag) in segs:
        d = np.array([p1[0] - p0[0], -(p1[1] - p0[1])], float)
        if tag[0] in parent:
            for rr in tag:
                flows[("room", canon(rr))] += d
        else:
            for k in keys:
                if k[0] == "course" and k[1] == tag[0]:
                    flows[k] += d
    reaches = []
    for n_k, k in enumerate(keys):
        m = label == n_k + 1
        js_, is__ = np.nonzero(m)
        if k[0] == "room":
            members = sorted((q for q in water_ids if canon(q) == k[1]), key=int)
            name = " ".join(rooms[q]["name"] for q in members)
            terr = {rooms[q]["terrain"] for q in members}
            kind = "shallow" if terr == {"SHALLOW"} else ("lake" if re.search(r"\b(lake|mere|pond|pool|tarn)\b", name, re.I) else "river")
        else:
            members, kind = [], "course"
        f = flows[k]
        Lf = float(np.hypot(*f))
        e = {"level": round(float(key_level(k)), 4), "kind": kind, "points": int(m.sum()), "rooms": members,
             "bbox": [int(is__.min() + i0), int(js_.min() + j0), int(is__.max() + i0), int(js_.max() + j0)] if len(js_) else []}
        if k[0] == "course":
            e["course"] = k[1]
        from bake import marsh as marsh_
        if members and marsh_.is_marsh([rooms[q] for q in members]):
            e["marsh"] = True           # a marsh's water: drawn shallow and green (FEAT.93, WaterReaches)
        if Lf > 1e-6 and kind != "lake":
            e["flow"] = [round(float(f[0] / Lf), 3), round(float(f[1] / Lf), 3)]
        reaches.append(e)
    # the steps between two reaches side by side: the upper's points along the lower's (lip) and the lower's beside them (foot)
    hand = {frozenset((str(fl["top"]), str(fl["foot"]))) for fl in getattr(C, "falls", None) or []}
    pairs_st = collections.defaultdict(lambda: (set(), set()))
    for dy, dx in ((0, 1), (1, 0)):
        a = label[:H - dy, :W - dx]
        b = label[dy:, dx:]
        diff = (a > 0) & (b > 0) & (a != b)
        for j, i in zip(*np.nonzero(diff)):
            ka, kb = int(a[j, i]), int(b[j, i])
            pa, pb = (i, j), (i + dx, j + dy)
            if klev[ka] < klev[kb]:
                ka, kb, pa, pb = kb, ka, pb, pa
            if klev[ka] - klev[kb] < 0.02:
                continue
            lip, foot = pairs_st[(ka, kb)]
            lip.add((pa[0] + i0, pa[1] + j0))
            foot.add((pb[0] + i0, pb[1] + j0))
    steps = []
    for (ka, kb), (lip, foot) in sorted(pairs_st.items()):
        drop = water_model.step_drop(klev[ka] - klev[kb])
        kind = water_model.step_kind(drop)
        named = water_joins.real_fall(reaches[ka - 1]["rooms"], reaches[kb - 1]["rooms"], rooms, hand)
        # round 5c: a hand course falls in steps of its own (its stretches every half unit of level); a step of FALL_LEAST or more there
        # is a fall the client draws as a curtain, each stretch a flat sheet at its level -- joined into one sheet sloping at most 0.3 a
        # unit, the water of a course falling faster than that ran under its own levels and the bed had to be dug far under them
        if (reaches[ka - 1]["kind"] == "course" or reaches[kb - 1]["kind"] == "course") and drop >= water_model.FALL_LEAST:
            named = True
        way = reaches[ka - 1].get("flow", [0.0, 0.0])
        steps.append({"upper": ka, "lower": kb, "drop": drop, "kind": kind, "lip": [list(map(int, p_)) for p_ in sorted(lip)],
                      "foot": [list(map(int, q_)) for q_ in sorted(foot)], "width": round(len(lip) * UNIT, 1), "way": way, "across": True,
                      "named": bool(named)})
    info = {"rooms": len(water_ids), "segments": len(segs), "wet_points": int(wet.sum()), "closed_points": closed, "filled_points": filled,
            "canyon_rooms": sorted(canyon_room), "rises_downstream": rises(segs), "reaches": len(reaches), "steps": len(steps),
            "named_falls": sum(1 for st_ in steps if st_["named"] and st_["drop"] >= 1.2),
            "bank_points": {"cut": int(cuts_bank.sum()), "bar": int(bars.sum())},
            "_reaches": reaches, "_steps": steps, "_label": label, "_reach_level": lev, "_bars": bars, "_cut_banks": cuts_bank}
    # what the measures read is the water as drawn: the reach's level, sloping over a step that is no fall (WaterSheet), as the line ramps
    return out, wet, np.minimum(lev_drawn, np.where(wet, np.maximum(lev, lev_drawn), np.nan)), info


def rises(segs):
    return sum(1 for s in segs if s[3] > s[2] + 1e-6)


# =================================================================================================================================
# Style
# =================================================================================================================================
BLEND = 8                      # tiles: points round a tile's own cells over which its land eases into what is there
EDGES_BACK = 1.0               # share of today's edges laid back on the new solve round the rooms
EDGES_OFF_ROOM_CELLS = True     # not inside the rooms' own cells (where the player stands): there the land is the new solve
BLEND_HOLD = 8                 # points (a cell) round what is needed held at the new solve
BLEND_EASE = 8                 # points (a cell) over which it eases into today's land


def rock_radius(theta, phase=0.7):
    """A word-rock's footprint radius (units) toward `theta` (radians from east, counter clockwise): an ellipse ROCK_RX x ROCK_RY, wobbled."""
    base = 1.0 / np.sqrt((np.cos(theta) / ROCK_RX) ** 2 + (np.sin(theta) / ROCK_RY) ** 2)
    return base * (1.0 + ROCK_WOBBLE[0] * np.sin(3 * theta + phase) + ROCK_WOBBLE[1] * np.sin(5 * theta + 2.1 * phase))


def unknife(h, steep=2.0, keep=0.25):
    """Today's land with its one-point knife-edge creases taken off at their own scale: a point standing over both neighbours along a row,
    a column or a diagonal, with both falling more than `steep` in that one point, comes down to the higher neighbour + `keep` of its excess.
    Nothing else changes (no rounding to domes)."""
    out = h.copy()
    n = 0
    for dy, dx in ((0, 1), (1, 0), (1, 1), (1, -1)):
        a = shift(out, dy, dx, fill=np.nan)
        b = shift(out, -dy, -dx, fill=np.nan)
        hi = np.fmax(a, b)
        knife = (out - a > steep) & (out - b > steep)
        knife &= ~np.isnan(a) & ~np.isnan(b)
        out = np.where(knife, hi + keep * (out - hi), out)
        n += int(knife.sum())
    return out, n


# =================================================================================================================================
# Measures
# =================================================================================================================================
def room_cell_mask(C, cellx, celly, inputs):
    cx0, cy0 = int(cellx.min()), int(celly.min())
    grid = np.zeros((int(celly.max()) - cy0 + 1, int(cellx.max()) - cx0 + 1), bool)
    for i in list(C.rooms) + list(C.traps):
        e = inputs["info"].get(i)
        if not e or not e.get("core"):
            continue
        a, b, c, d = surface_window.block_of(e)
        for ci in range(a // FINE, (b - 1) // FINE + 1):
            for cj in range(c // FINE, (d - 1) // FINE + 1):
                x, y = C.box["west"] + ci - cx0, C.box["north"] - cj - cy0
                if 0 <= y < grid.shape[0] and 0 <= x < grid.shape[1]:
                    grid[y, x] = True
    return grid[celly - cy0, cellx - cx0]


def dilate_cells(mask, cellx, celly):
    cs = set(zip(cellx[mask].tolist(), celly[mask].tolist()))
    grown = {(x + dx, y + dy) for (x, y) in cs for dx in (-1, 0, 1) for dy in (-1, 0, 1)}
    key = cellx * 100000 + celly
    gk = np.array(sorted(x * 100000 + y for x, y in grown))
    return np.isin(key, gk)





# =================================================================================================================================
# The patched copy of the grid
# =================================================================================================================================
def core_rim(c0, c1, c2, c3):
    """The rim (surface.json `rim`, surface_plates.RIM_BEARINGS radii in units) of the plate made on the core box (c0, c1, c2, c3) (points on
    the whole grid, end exclusive): its eased box radii round the box's middle. The one rule: write_world()'s plate move and the planes stage's
    growth toward a way down's opening (planes_region.core_holding_opening(), FIX.731) both ask it."""
    hx, hy = (c1 - 1 - c0) / 2.0 * UNIT, (c3 - 1 - c2) / 2.0 * UNIT
    return surface_plates.eased_rim(box_radii(hx, hy))


def box_radii(hx, hy, inset=0.02):
    """box_radii_made(), kept per (hx, hy, inset): a pure function of them, asked again for every plate of the same core size (B7: about
    a sixth of the stage's write_world() before)."""
    return list(_box_radii_kept(hx, hy, inset))


@functools.lru_cache(maxsize=None)
def _box_radii_kept(hx, hy, inset):
    return tuple(box_radii_made(hx, hy, inset))


def box_radii_made(hx, hy, inset=0.02):
    """Eight radii (east, then counter clockwise by 45 degrees) whose linear easing between bearings (RoomGround.radius_toward()) stays
    inside a box of half extents hx, hy (units) round the centre: the axis radii are the half extents, the diagonal ones the largest that
    keep the eased curve inside the box over each 45-degree sector."""
    hx, hy = max(hx - inset, 0.0), max(hy - inset, 0.0)
    th = np.linspace(0.0, math.pi / 4.0, 91)

    def edge(t):
        c, s_ = np.abs(np.cos(t)), np.abs(np.sin(t))
        return np.minimum(np.where(c > 1e-9, hx / np.maximum(c, 1e-9), np.inf), np.where(s_ > 1e-9, hy / np.maximum(s_, 1e-9), np.inf))
    radii = []
    for k in range(8):
        if k % 2 == 0:
            radii.append(hx if k in (0, 4) else hy)
            continue
        a0, a1 = (k - 1) * math.pi / 4.0, (k + 1) * math.pi / 4.0
        r_before = hx if k - 1 in (0, 4) else hy
        r_after = hy if k + 1 in (2, 6) else hx
        lo, hi = 0.0, math.hypot(hx, hy)
        for _ in range(40):
            mid = (lo + hi) / 2.0
            t1 = a0 + th
            t2 = a0 + math.pi / 4.0 + th
            ok = (r_before + (mid - r_before) * th / (math.pi / 4.0) <= edge(t1) + 1e-9).all() and \
                 (mid + (r_after - mid) * th / (math.pi / 4.0) <= edge(t2) + 1e-9).all()
            lo, hi = (mid, hi) if ok else (lo, mid)
        radii.append(lo)
    # the whole eased curve inside the box (an elongated box: the long axis's radius comes down until it is)
    full = np.linspace(0.0, 2.0 * math.pi, 721)[:-1]
    for _ in range(60):
        turns = full / (math.pi / 4.0)
        k = np.floor(turns).astype(int) % 8
        t = turns - np.floor(turns)
        r = np.array(radii)
        cur = r[k] * (1 - t) + r[(k + 1) % 8] * t
        bad = cur > edge(full) + 1e-9
        if not bad.any():
            break
        for kk in set(k[bad].tolist()) | set(((k[bad] + 1) % 8).tolist()):
            radii[kk] *= 0.95
    return radii


def write_json(path, value, **options):
    """json.dump(value, open(path, "w"), **options) in one piece: json.dumps() encodes in C where json.dump() runs the encoder in Python,
    and the text is the same (B7: the stage wrote four large documents a tile)."""
    with open(path, "w") as handle:
        handle.write(json.dumps(value, **options))


def load_sea(keep):
    """The bake's sea mask (texels of classes.bin, 4 x 4 points each), read once by the stage (PlanesContext.sea); (1, 1) when there is none."""
    from bake.world_io import read_raster
    path = os.path.join(keep.folder, "sea_mask.bin")
    meta = world_json(keep, "world.json")
    if os.path.exists(path):
        c = meta["classes"]
        return read_raster(keep.folder, {"file": "sea_mask.bin", "width": c["width"], "height": c["height"]}) > 0
    return np.zeros((1, 1), bool)


def sea_points(sea, j0, j1, i0, i1):
    """The window's points (rows j0..j1, columns i0..i1 of height_fine) that are the sea."""
    m = sea
    jj = np.clip(np.arange(j0, j1) // 4, 0, m.shape[0] - 1)
    ii = np.clip(np.arange(i0, i1) // 4, 0, m.shape[1] - 1)
    out = m[jj][:, ii]
    return out if m.shape != (1, 1) else np.zeros((j1 - j0, i1 - i0), bool)


def load_aprons(keep):
    """The open-water sides of the rooms of water (D3, surface.json features.open_water) as masks of fine points: [(j0, j1, i0, i1, mask)]
    of each side's apron (bake/open_sides.apron(): the room's half by the side and OPEN_APRON units past it), where the water stage left
    no bank and its water runs out over the side. Read once by the stage (PlanesContext.aprons)."""
    from bake import open_sides as OS
    surface = world_json(keep, "surface.json")
    meta = world_json(keep, "world.json")
    box, plates, out = meta["box"], surface.get("plates") or {}, []
    for entry in (surface.get("features") or {}).get("open_water") or []:
        plate = plates.get(str(entry["room"]))
        if plate is None or "water" not in plate or entry["side"] not in OS.SIDES:
            continue
        rect = OS.plate_rect(plate)
        # a side of the sea's water keeps the longer apron the water stage gave it (FIX.298, OS.SEA_APRON)
        sea = OS.sea_plate(plate)
        i0, j0, i1, j1 = OS.apron_box(rect, entry["side"], box, FINE, sea)
        J, I = np.meshgrid(np.arange(j0, j1), np.arange(i0, i1), indexing="ij")
        # (never over another room's own ground, as the water stage's apron: its plate holds it)
        others = [OS.plate_rect(q) for k, q in plates.items() if k != str(entry["room"]) and "c" in q]
        out.append((j0, j1, i0, i1, OS.apron(I, J, rect, entry["side"], box, FINE, sea) & ~OS.in_rects(I, J, others, box, FINE)))
    return out


def apron_points(aprons, j0, j1, i0, i1):
    """The window's points that lie in an open side's apron (load_aprons())."""
    out = np.zeros((j1 - j0, i1 - i0), bool)
    for a0, a1, b0, b1, m in aprons:
        r0, r1, c0, c1 = max(a0, j0), min(a1, j1), max(b0, i0), min(b1, i1)
        if r0 < r1 and c0 < c1:
            out[r0 - j0:r1 - j0, c0 - i0:c1 - i0] |= m[r0 - a0:r1 - a0, c0 - b0:c1 - b0]
    return out


def sea_at(sea, cx, cy, box_w, box_n):
    m = sea
    tj, ti = int((box_n + 0.5 - cy) * 2), int((cx - box_w + 0.5) * 2)
    return m.shape != (1, 1) and 0 <= tj < m.shape[0] and 0 <= ti < m.shape[1] and bool(m[tj, ti])


## The gravel bars' stony weight in paint_classes.bin (FEAT.91 package 12), and how many points of a side's strip make it a bank.
BAR_STONY = 220
BANK_SIDE_LEAST = 6
BANK_STRIP = 2.5                  # cells' share: the strip of a side read for its bank, units inside and outside the side


def bank_records(game, cut_banks, bars, origin, box):
    """{land room: {side letter: "cut" | "bar"}} of the tile's own land rooms (game reg_ids, not water, not a bridge): a side whose strip
    (BANK_STRIP units either side of it, within its length) holds BANK_SIDE_LEAST points of the tile's cut banks, else of its bars
    (FEAT.91 package 12: what the client reads to draw the side as that bank, not a bank of boulders)."""
    if cut_banks is None or bars is None:
        return {}
    j0, i0 = origin
    H, W = bars.shape
    out = {}
    rooms, klass = game.get("rooms") or {}, game.get("klass") or {}
    for rid in game.get("reg_ids") or []:
        r = rooms.get(rid)
        if r is None or klass.get(rid) in ("water", "bridge") or r.get("rect") is None:
            continue
        w, s_, ww, hh = r["rect"]
        for letter, (x0, x1, y0, y1) in (("w", (w, w, s_, s_ + hh)), ("e", (w + ww, w + ww, s_, s_ + hh)),
                                         ("s", (w, w + ww, s_, s_)), ("n", (w, w + ww, s_ + hh, s_ + hh))):
            pad = BANK_STRIP / 16.0
            ia = int(np.floor((x0 - pad - box["west"] + 0.5) * FINE)) - i0
            ib = int(np.ceil((x1 + pad - box["west"] + 0.5) * FINE)) - i0
            ja = int(np.floor((box["north"] + 0.5 - (y1 + pad)) * FINE)) - j0
            jb = int(np.ceil((box["north"] + 0.5 - (y0 - pad)) * FINE)) - j0
            ia, ib, ja, jb = max(ia, 0), min(ib, W), max(ja, 0), min(jb, H)
            if ia >= ib or ja >= jb:
                continue
            if int(cut_banks[ja:jb, ia:ib].sum()) >= BANK_SIDE_LEAST:
                out.setdefault(rid, {})[letter] = "cut"
            elif int(bars[ja:jb, ia:ib].sum()) >= BANK_SIDE_LEAST:
                out.setdefault(rid, {})[letter] = "bar"
    return out


## A tile's reach is the sea's when a room of it was the sea's water in the water stage and it stands at that level within this (units).
SEA_SAME_LEVEL = 0.02


def sea_mark(reach, sea_was):
    """{"sea": True} for a tile's reach (its rooms, level) holding a room the water stage made the sea's water (`sea_was` {room: the sea's
    level}) at that level, else {}. The tiles re-solve the water into reaches of their own: the tributary at the Iron Bridge (900, 901, reach
    2364 of the combined trial 00424d2de) stood at the sea's level, joined to it, but lost the mark and was drawn as a murky river beside
    the sea's water, a straight seam of colour on the cell's line under the bridge (FIX.271)."""
    for q in reach.get("rooms") or ():
        if q in sea_was and abs(float(reach.get("level", np.nan)) - sea_was[q]) <= SEA_SAME_LEVEL:
            return {"sea": True}
    return {}


def write_world(pc, name, fine_today, wdoc, runs_today, results):
    """A patched copy of today's data/world for the two windows (less their held edge): height_fine.bin; water.bin and water.json (the new
    reaches with their rooms, points, bbox and flow, their steps, the water rooms' reaches; today's runs and steps in the windows gone);
    classes.bin's water channel from the new label; heights.json (the solved rooms' floors, their sides' kinds and flat cores from the new
    planes and faces, the bridges' decks in `fixed`); surface.json's plates (floor and tilt of the solved rooms, the decks); cuts.bin with no
    cut in the windows; world.json's counts. ledges.json has no course in either window and stays as it is (the client plans the ways up)."""
    import zlib
    from compression import zstd
    folder = pc.world_out or os.path.join(pc.out, "world_" + name)
    os.makedirs(folder, exist_ok=True)
    keep = pc.keep
    if keep.data is None:
        return _write_world(pc, name, folder, fine_today.copy(), json.loads(json.dumps(wdoc)), runs_today, results, None)
    # kept (the stage's tiles, BAKE.10): the live land, rasters and documents patched in place in the tiles' windows, put back as they
    # were when the patch fails (the tile keeps the land it had)
    meta = _live_json(keep, "world.json")
    hspec = meta["height_fine"]
    fine = _live_array(keep, hspec["file"], hspec["codec"], "<f2", (hspec["height"], hspec["width"]))
    undo = _Undo(results, fine)
    try:
        return _write_world(pc, name, folder, fine, _live_json(keep, "water.json"), runs_today, results, undo)
    except BaseException:
        undo.restore()
        raise


class _Undo:
    """What write_world() changes of the live world (the arrays in the tiles' windows, the documents' entries it touches), kept to put
    back when it fails part way."""

    def __init__(self, results, fine):
        self.arrays, self.entries, self.lists, self.seen = [], [], [], set()
        rows = [r["win"] for r in results.values()]
        self.box = (min(r[0] for r in rows), max(r[1] for r in rows), min(r[2] for r in rows), max(r[3] for r in rows)) if rows else None
        self.window(fine)

    def window(self, array):
        """`array`'s points over the windows (a grid of fine points), kept."""
        if self.box is not None:
            sl = (slice(self.box[0], self.box[1]), slice(self.box[2], self.box[3]))
            self.arrays.append((array, sl, array[sl].copy()))

    def whole(self, array):
        self.arrays.append((array, slice(None), array.copy()))

    def entry(self, mapping, key, copy=_plain):
        """mapping[key] as it is now (a copy; absent: removed again), the first time it is named."""
        if (id(mapping), key) not in self.seen:
            self.seen.add((id(mapping), key))
            self.entries.append((mapping, key, copy(mapping[key]) if key in mapping else _Undo))

    def length(self, items):
        """The list `items` cut back to its length now."""
        self.lists.append((items, len(items)))

    def restore(self):
        for array, sl, kept in reversed(self.arrays):
            array[sl] = kept
        for mapping, key, value in reversed(self.entries):
            if value is _Undo:
                mapping.pop(key, None)
            else:
                mapping[key] = value
        for items, n in self.lists:
            del items[n:]


def _write_world(pc, name, folder, fine, doc, runs, results, undo):
    """write_world() on `fine` and `doc` (changed in place); `undo`: a _Undo while kept (the files live, nothing compressed or
    hashed here: flush_world()), None: every file read and put whole."""
    heights = _live_json(pc.keep, "heights.json")
    surface = _live_json(pc.keep, "surface.json")
    meta = _live_json(pc.keep, "world.json")
    cspec = meta["classes"]
    classes = _live_array(pc.keep, cspec["file"], "zlib", np.uint8, (cspec["height"], cspec["width"], 4))
    cuts_spec = meta["surface"]["cuts"]
    cuts = _live_array(pc.keep, cuts_spec["file"], "zlib", np.uint8, (cuts_spec["height"], cuts_spec["width"]))
    rspec = meta["surface"]["rock"]
    rock = _live_array(pc.keep, rspec["file"], "zlib", np.uint8, (rspec["height"], rspec["width"], 2))
    pspec = meta["surface"]["paint"]["classes"]
    pcl = _live_array(pc.keep, pspec["file"], "zlib", np.uint8, (pspec["height"], pspec["width"], 4))
    if undo is not None:
        undo.whole(classes)
        undo.window(cuts)
        undo.whole(rock)
        undo.whole(pcl)
        undo.entry(doc, "steps", list)
        undo.entry(doc, "rooms", dict)
        undo.length(doc["reaches"])
        for res in results.values():
            g = res["game"]
            for rid in g["win_ids"]:
                undo.entry(heights["rooms"], rid)
                undo.entry(heights["fixed"], rid)
                undo.entry(surface["plates"], rid)
            for rid in g.get("rock_foot", {}):
                undo.entry(surface["plates"], rid)
        if "borders" in surface:
            undo.entry(surface["borders"], "banks")
        else:
            undo.entry(surface, "borders")
        for spec, key in ((meta["height_fine"], "codec"), (meta["height_fine"], "bytes"), (pspec, "bytes"), (meta["surface"]["water"], "runs_count"),
                          (meta["surface"]["water"], "reaches"), (meta["surface"]["water"], "steps")):
            undo.entry(spec, key)
    new_runs = []
    report = {"reaches_added": 0, "steps_added": 0, "steps_removed": 0, "water_rooms_mapped": 0, "floors": 0, "sides_changed": 0, "cores": 0,
              "decks": {}, "class_texels": 0, "cut_bits_cleared": 0}
    E = EDGE_HELD
    box_w, box_n = meta["box"]["west"], meta["box"]["north"]
    # the sea's water as the water stage left it (water_bake.sea_reaches(), FIX.271): a tile's reach of its rooms at its level is the sea's too
    sea_was = {q: doc["reaches"][k - 1]["level"] for q, k in doc["rooms"].items()
               if 0 < k <= len(doc["reaches"]) and doc["reaches"][k - 1].get("sea")}
    for key, res in results.items():
        j0, j1, i0, i1 = res["win"]
        h, wet, lev = res[name]
        g = res["game"]
        # tiles: a tile writes its own cells (its region), the land eased into what is there over BLEND points round them (never under
        # water that stays), the water only in its cells; the old runs are clipped at the cells' box, not dropped whole
        ca, cb_, cc, cd = res["core"]                    # local rows a..b, columns c..d (half open) of the tile's own cells
        ins = np.zeros((j1 - j0, i1 - i0), bool)
        ins[ca:cb_, cc:cd] = True
        wet_old = water_window(runs, np.zeros(1 + max(int(runs[:, 3].max()) if len(runs) else 0, 1), np.float32), j0, j1, i0, i1)[0]
        wgt = tile_blend(ins)
        wgt[~ins & wet_old] = 0.0
        # ... and never over the held ground of a room this tile did not solve (an earlier tile's stand: its plate reads its floor)
        own_ids = set(g["reg_ids"])
        dbg_owner, oid_map = res["debug"]["owner"], g["oid"]
        foreign = np.zeros(ins.shape, bool)
        for o_k, o_rid in oid_map.items():
            if o_rid not in own_ids:
                foreign |= dbg_owner == o_k
        wgt[~ins & foreign] = 0.0
        # the sea (the bake's sea mask, bake/sea.py): its land and its water stay the bake's (a tile's carve takes the gulf for a
        # river: sea_colour_smoke, waterfront_smoke); so do an open side's apron (D3, bake/open_sides.py: the water stage's water runs out
        # over the side, no bank: a tile's hill eased over it put land back on the Lhun mouth's open side, 104359 north)
        sea = sea_points(pc.sea, j0, j1, i0, i1) | apron_points(pc.aprons, j0, j1, i0, i1)
        wgt[sea] = 0.0
        wgt[:E, :] = wgt[-E:, :] = 0.0
        wgt[:, :E] = wgt[:, -E:] = 0.0
        old_land = fine[j0:j1, i0:i1].astype(np.float32)
        fine[j0:j1, i0:i1] = (old_land + (h.astype(np.float32) - old_land) * wgt).astype(np.float16)
        J0, J1, I0, I1 = j0 + ca, j0 + cb_, i0 + cc, i0 + cd
        report["cut_bits_cleared"] += int(np.count_nonzero(cuts[J0:J1, I0:I1] & 3))
        cuts[J0:J1, I0:I1] = 0
        inside = lambda j, i: J0 <= j < J1 and I0 <= i < I1
        hit = (runs[:, 0] >= J0) & (runs[:, 0] < J1) & (runs[:, 1] < I1) & (runs[:, 1] + runs[:, 2] > I0)
        pieces = [runs[~hit]]
        for r_, a_, n_, k_ in runs[hit]:
            if a_ < I0:
                pieces.append(np.array([[r_, a_, I0 - a_, k_]], runs.dtype))
            if a_ + n_ > I1:
                pieces.append(np.array([[r_, I1, a_ + n_ - I1, k_]], runs.dtype))
            # the run's points in the core that are the sea stay the bake's water
            seg = sea[r_ - j0, max(a_, I0) - i0:min(a_ + n_, I1) - i0] if j0 <= r_ < j1 else np.zeros(0, bool)
            q_ = 0
            while q_ < len(seg):
                if not seg[q_]:
                    q_ += 1
                    continue
                q1_ = q_
                while q1_ < len(seg) and seg[q1_]:
                    q1_ += 1
                pieces.append(np.array([[r_, max(a_, I0) + q_, q1_ - q_, k_]], runs.dtype))
                q_ = q1_
        runs = np.vstack(pieces)
        before = len(doc["steps"])
        doc["steps"] = [st for st in doc["steps"] if not any(inside(int(q[1]), int(q[0])) for q in st.get("lip", []) + st.get("foot", []))]
        report["steps_removed"] += before - len(doc["steps"])
        # the new reaches
        label = g["water"]["_label"].copy()
        label[~ins | sea] = 0
        base = len(doc["reaches"])
        g["_reach_base"] = base
        for n_, rch in enumerate(g["water"]["_reaches"]):
            e = dict(rch)
            e["id"] = base + n_ + 1
            e.update(sea_mark(rch, sea_was))
            m = label == n_ + 1
            e["points"] = int(m.sum())
            if e["points"]:
                js_, is__ = np.nonzero(m)
                e["bbox"] = [int(is__.min() + i0), int(js_.min() + j0), int(is__.max() + i0), int(js_.max() + j0)]
            else:
                e["bbox"] = []
            e = _plain(e)                   # (the document may be the live one: what its text would read back)
            doc["reaches"].append(e)
            for q in rch["rooms"]:
                rq = g["rooms"].get(q)
                if rq is None or not water_model.paints_room(rq, meta["box"], (J0, J1, I0, I1), FINE) or (q in doc["rooms"] and sea_at(pc.sea, rq["cx"], rq["cy"], box_w, box_n)):
                    continue                    # the tile that paints the room names its reach (FEAT.137 P3); a room of the sea keeps the bake's
                doc["rooms"][q] = e["id"]
                report["water_rooms_mapped"] += 1
        report["reaches_added"] += len(g["water"]["_reaches"])
        for st in g["water"]["_steps"]:
            st2 = dict(st)
            st2["lip"] = [q for q in st["lip"] if inside(q[1], q[0])]
            st2["foot"] = [q for q in st["foot"] if inside(q[1], q[0])]
            if not st2["lip"] or not st2["foot"]:
                continue
            st2["upper"], st2["lower"] = base + st["upper"], base + st["lower"]
            st2["width"] = round(len(st2["lip"]) * UNIT, 1)
            doc["steps"].append(_plain(st2))
            report["steps_added"] += 1
        for jj in range(label.shape[0]):
            row = label[jj]
            ii = 0
            while ii < len(row):
                if row[ii] == 0:
                    ii += 1
                    continue
                k = ii
                while k < len(row) and row[k] == row[ii]:
                    k += 1
                new_runs.append((j0 + jj, i0 + ii, k - ii, base + int(row[ii])))
                ii = k
        # the water paint (classes.bin's blue channel, two texels a cell: four points a texel): from the new label, and a far river's own blue (FIX.372)
        lake, far = np.zeros(len(g["water"]["_reaches"]) + 1, bool), arda_rivers.far_kept(pc.keep.folder, classes.shape[:2])
        for n_, rch in enumerate(g["water"]["_reaches"]):
            lake[n_ + 1] = rch["kind"] in ("lake", "shallow")
        tj0, tj1, ti0, ti1 = (J0 + 3) // 4, J1 // 4, (I0 + 3) // 4, I1 // 4
        for tj in range(tj0, tj1):
            for ti in range(ti0, ti1):
                if pc.sea is not None and pc.sea.shape != (1, 1) and pc.sea[tj, ti]:   # (1, 1): no sea_mask.bin (the quick bake)
                    continue                    # the sea's texels stay
                blk = label[tj * 4 - j0:tj * 4 - j0 + 4, ti * 4 - i0:ti * 4 - i0 + 4]
                share = float((blk > 0).mean())
                v = max(int(land_codecs.river_paint(share)), int(far[tj, ti]))     # (a river's edge graded by its share; a far river's stays)
                if share >= 0.25 and lake[np.bincount(blk[blk > 0]).argmax()]:
                    v = land_codecs.WATER_LAKE
                elif share < 0.25 and classes[tj, ti, 2] == land_codecs.WATER_SEA:
                    v = land_codecs.WATER_SEA     # the sea and the lakes the tile has no water of stay (bake/sea.py reads them)
                if classes[tj, ti, 2] != v:
                    report["class_texels"] += 1
                classes[tj, ti, 2] = v
        # heights.json and surface.json: the solved rooms
        planes, klass, rooms = g["planes"], g["klass"], g["rooms"]
        rank = {"F": 0, "S": 1, "T": 2, "C": 3}
        letters = collections.defaultdict(dict)
        walked_sides = set()
        reg = set(g["reg_ids"])
        for sk in g["side_kinds"]:
            if sk["a"] not in reg and sk["b"] not in reg:
                continue
            if sk["kind"] == "face":
                ch = "C" if sk["angle"] >= 75.0 else "T"
            elif sk["kind"] == "walk":
                ch = "T" if sk.get("stair") else ("F" if sk["drop"] < 0.3 else "S")
            else:
                ch = "F" if sk["drop"] < 0.3 else "S"
            for rid, l in ((sk["a"], sk["side"]), (sk["b"], {"n": "s", "s": "n", "e": "w", "w": "e"}[sk["side"]])):
                old = letters[rid].get(l)
                if old is None or rank[ch] > rank[old]:
                    letters[rid][l] = ch
                if sk["kind"] == "walk":
                    walked_sides.add((rid, l))
        for rid, l in g.get("ledge_sides", {}).items():
            letters[rid][l] = "C"                       # the cliff the ledge is cut into
        owner, oid = g["owner"], g["oid"]
        k_of = {v: k for k, v in oid.items()}
        rects_ = {o: rooms[o].get("rect") for o in g["win_ids"] if o in rooms}
        for rid in g["win_ids"]:
            f, gx, gy = planes[rid]
            if klass[rid] == "bridge":
                # the deck is the tile's that solved it (its region's: bridges_under.deck_floor() on its banks' planes, FIX.271), not a
                # later tile's that held it at the bake's height in its ring
                if rid not in reg:
                    continue
                heights["fixed"].setdefault(rid, {"kind": "bridge"})["floor"] = round(float(f), 4)
                if rid in surface["plates"]:
                    surface["plates"][rid]["f"] = round(float(f), 4)
                report["decks"][rid] = round(float(f), 3)
                continue
            e = heights["rooms"].get(rid)
            if e is None:
                continue
            if rid not in g["held"]:
                e["floor"] = round(float(f), 4)
                report["floors"] += 1
                if rid in surface["plates"]:
                    surface["plates"][rid]["f"] = round(float(f), 4)
                    surface["plates"][rid]["tilt"] = [round(float(gx), 4), round(float(gy), 4)]
            if rid in letters and "sides" in e:
                before = e["sides"]
                for l, ch in letters[rid].items():
                    # a side the bake made a cliff or a steep side (its words, a reading's rock) stays so unless the side is walked now
                    # (borders_smoke: a reading's rock side with no exit wants its cliff, not a border the bake left no room for)
                    was = side_record.letter(e, l)
                    dname = {"n": "north", "e": "east", "s": "south", "w": "west"}[l]
                    exits_l = [fl for d_, ts_, fl in (rooms.get(rid) or {}).get("exits", []) if d_ == dname and ts_]
                    walked_exit = any(exit_rule.is_exit(fl) and "CLIMB" not in fl for fl in exits_l)
                    if was in rank and rank[ch] < rank[was] and was in "CT" and (rid, l) not in walked_sides and not walked_exit:
                        continue
                    side_record.set_letter(e, l, ch)
                if e["sides"] != before:
                    report["sides_changed"] += 1
            if rid in reg and rid in g.get("core_box", {}) and "core" in e:
                # round 4: a natural room's shrunk core (built rooms keep today's); the block (core and insets) stays as it was
                b0, b1, b2, b3 = sc.block_of(e)
                c0, c1, c2, c3 = g["core_box"][rid]
                e["core"] = [int(c0), int(c1), int(c2), int(c3)]
                e["inset"] = [max(int(c2 - b2), 0), max(int(b1 - c1), 0), max(int(b3 - c3), 0), max(int(c0 - b0), 0)]   # (a built room's core grown to its rect, rect_points)
                report["cores"] += 1
                # round 4b: the plate the client places figures and props on (surface.json `c` in cells, `r` eight radii in units from east,
                # counter clockwise, eased linearly between bearings: RoomGround.radius_toward()) moved to the new core's middle and kept
                # inside it; `f` the plane at the new middle, `tilt` the plane's
                # A room of water's plate stays where it is, over the room's own water (FIX.271, the combined trial's 104364 River Lhun: its
                # core joined east, the plate moved 2 units east onto points the water stage never made its water, beside the raised
                # island 104368, and read 0.11 over its water): the water is labelled round the bake's middle, and its plate is the water's
                # level there (contract()), not a plane of the land.
                if rid in surface["plates"] and klass.get(rid) != "water" and "water" not in surface["plates"][rid]:
                    pl = surface["plates"][rid]
                    # only the core's points this room holds (a smaller room overlapping it keeps its own): their box; a room on its very
                    # rectangle (a building's storey) stands on the same land, and its points are this plate's too (core_claims.same_land()),
                    # as are those its widened core shares with a neighbour (core_claims.widened_mates(), FIX.890)
                    if rid in k_of and not core_claims.own_points(owner[c2 - j0:c3 - j0, c0 - i0:c1 - i0], rid, k_of, rects_, g["core_box"]).any():
                        # no point of its core is its own (a miniature's room under a neighbour's stand, 8236 A Crude Camp): its own held points
                        js_, is__ = np.nonzero(owner == k_of[rid])
                        if len(js_):
                            c0, c1, c2, c3 = int(is__.min() + i0), int(is__.max() + i0) + 1, int(js_.min() + j0), int(js_.max() + j0) + 1
                            report.setdefault("plates_on_own_points", []).append(rid)
                    if rid in k_of:
                        sub = core_claims.own_points(owner[c2 - j0:c3 - j0, c0 - i0:c1 - i0], rid, k_of, rects_, g["core_box"])
                        if sub.any() and not sub.all():
                            # peel the border row or column holding the fewest of its own points until every point left is its own
                            a0, a1, b0_, b1_ = core_claims.kept_box(sub)
                            if a1 > a0 and b1_ > b0_:
                                c2, c3, c0, c1 = c2 + a0, c2 + a1, c0 + b0_, c0 + b1_
                            report.setdefault("plates_on_shared_cores", []).append(rid)
                    ci_, cj_ = (c0 + c1 - 1) / 2.0, (c2 + c3 - 1) / 2.0
                    pl["c"] = [round(float(box_w - 0.5 + (ci_ + 0.5) / FINE), 5), round(float(box_n + 0.5 - (cj_ + 0.5) / FINE), 5)]
                    pl["rim"] = core_rim(c0, c1, c2, c3)
                    (f_, gx_, gy_), rr_ = planes[rid], rooms[rid]
                    pl["middle"] = [round(float(rr_["cx"]), 5), round(float(rr_["cy"]), 5)]   # the room's rectangle's, which c no longer is (FIX.511)
                    dxu = (pl["c"][0] - rr_["cx"]) * 16.0
                    dyu = (pl["c"][1] - rr_["cy"]) * 16.0
                    pl["f"] = round(float(f_ + gx_ * dxu + gy_ * dyu), 4)
                    pl["tilt"] = [round(float(gx_), 4), round(float(gy_), 4)]
                    report["plates_moved"] = report.get("plates_moved", 0) + 1
                    report.setdefault("plates_in_core", []).append(rid)
            if False:
                b0, b1, b2, b3 = sc.block_of(e)
                js_, is__ = np.nonzero(owner == k_of[rid])
                gi, gj = is__ + i0, js_ + j0
                ok = (gi >= b0) & (gi < b1) & (gj >= b2) & (gj < b3)
                if ok.any():
                    c0, c1, c2, c3 = int(gi[ok].min()), int(gi[ok].max()) + 1, int(gj[ok].min()), int(gj[ok].max()) + 1
                    e["core"] = [c0, c1, c2, c3]
                    e["inset"] = [c2 - b2, b1 - c1, b3 - c3, c0 - b0]
                    report["cores"] += 1
    # round 5: the water is a sheet that ramps down toward a lower reach it joins (water_verdict.SLOPE 0.3 a unit, a step
    # that is no named fall joins the two); where the reaches step faster than that the sheet runs under the reach's level, and the bed
    # must be let down under it, as the bake does (water_verdict.sheet_beds()) -- else the channel is dry there
    from bake import water_verdict
    # (over the tiles' cells only, on water_bake's own blocks: the labels are nothing outside them, so nothing else moves there; BAKE.10)
    cores = [(j0 + ca, j0 + cb_, i0 + cc, i0 + cd) for (j0, _j1, i0, _i1), (ca, cb_, cc, cd) in
             ((res["win"], res["core"]) for res in results.values())]
    lowered = 0
    if cores:
        T, P = water_verdict.TILE, water_verdict.TILE_PAD
        y0_ = max(0, (min(c[0] for c in cores) - P) // T * T)
        x0_ = max(0, (min(c[2] for c in cores) - P) // T * T)
        y1_ = min(fine.shape[0], max(c[1] for c in cores) + P)
        x1_ = min(fine.shape[1], max(c[3] for c in cores) + P)
        final = np.zeros((y1_ - y0_, x1_ - x0_), np.int32)
        names = {}
        for key, res in results.items():
            j0, j1, i0, i1 = res["win"]
            lab = res["game"]["water"]["_label"]
            base_k = res["game"]["_reach_base"]
            part = np.where(lab > 0, lab + base_k, 0).astype(np.int32)
            ca, cb_, cc, cd = res["core"]
            final[j0 + ca - y0_:j0 + cb_ - y0_, i0 + cc - x0_:i0 + cd - x0_] = part[ca:cb_, cc:cd]
            names.update(res["game"]["rooms"])
        land = fine[y0_:y1_, x0_:x1_]
        before = land.astype(np.float32)
        hfull = before.copy()
        lowered = int(water_verdict.sheet_beds(hfull, final, doc, origin=(y0_, x0_)))
        changed = hfull < before - 1e-6
        # (the points not changed keep their float16: float16 to float32 and back is exact; one conversion of the grid, not three: FEAT.107)
        land[changed] = hfull[changed].astype(np.float16)
        del final, hfull, before, land
    report["sheet_bed_lowered"] = lowered
    # round 5: rock.bin (read by tools and checks only: the share of steep points and the largest step a texel) over the windows from the new
    # land; paint_classes.bin's stony weight whole and its growth none on a word-rock's footprint; the rock's plate a rock's
    pw, ps_, pe, pn = meta["surface"]["paint"]["cells"]
    for key, res in results.items():
        j0, j1, i0, i1 = res["win"]
        h = fine[j0:j1, i0:i1].astype(np.float32)
        a = h
        dx = np.zeros_like(a); dy = np.zeros_like(a)
        dx[:, 1:] = np.abs(a[:, 1:] - a[:, :-1]); dx[:, 0] = dx[:, 1]
        dy[1:, :] = np.abs(a[1:, :] - a[:-1, :]); dy[0, :] = dy[1, :]
        d_e = np.zeros_like(a); d_e[:, :-1] = dx[:, 1:]; d_e[:, -1] = dx[:, -1]
        d_s = np.zeros_like(a); d_s[:-1, :] = dy[1:, :]; d_s[-1, :] = dy[-1, :]
        worst = np.maximum(np.maximum(dx, dy), np.maximum(d_e, d_s))
        steep = (worst / UNIT > 1.0).astype(np.float32)
        t0, t1, u0, u1 = (j0 + E + 3) // 4, (j1 - E) // 4, (i0 + E + 3) // 4, (i1 - E) // 4
        sl = (slice(t0 * 4 - j0, t1 * 4 - j0), slice(u0 * 4 - i0, u1 * 4 - i0))
        st_ = steep[sl].reshape(t1 - t0, 4, u1 - u0, 4).mean(axis=(1, 3))
        wo = worst[sl].reshape(t1 - t0, 4, u1 - u0, 4).max(axis=(1, 3))
        rock[t0:t1, u0:u1, 0] = np.clip(np.round(st_ * 255.0), 0, 255).astype(np.uint8)
        rock[t0:t1, u0:u1, 1] = np.clip(np.round(wo * 8.0), 0, 255).astype(np.uint8)
        report["rock_texels"] = report.get("rock_texels", 0) + int((t1 - t0) * (u1 - u0))
        for rid, foot in res["game"].get("rock_foot", {}).items():
            js_, is__ = np.nonzero(foot)
            gj, gi = js_ + j0, is__ + i0
            pj = (gj - (meta["box"]["north"] - pn) * FINE) // 4
            pi_ = (gi - (pw - meta["box"]["west"]) * FINE) // 4
            ok = (pj >= 0) & (pj < pcl.shape[0]) & (pi_ >= 0) & (pi_ < pcl.shape[1])
            pcl[pj[ok], pi_[ok], 0] = 0
            pcl[pj[ok], pi_[ok], 1] = 0
            pcl[pj[ok], pi_[ok], 2] = 255
            pcl[pj[ok], pi_[ok], 3] = 0
            if rid in surface["plates"]:
                surface["plates"][rid]["class"] = "rock"
            report.setdefault("rocks", {})[rid] = {"paint_texels": int(len(set(zip(pj[ok].tolist(), pi_[ok].tolist())))), "plate_class": "rock"}
        # FEAT.91 package 12: the gravel of the bars on the inside of the river's bends (carve_and_fill(), bend_sides()): paint_classes.bin's
        # stony weight, no growth; and each land room side's bank by the bend (surface.json borders `banks`, bank_records())
        gw = res["game"].get("water") or {}
        bars = gw.get("_bars")
        if bars is not None and bars.any():
            js_, is__ = np.nonzero(bars)
            gj, gi = js_ + j0, is__ + i0
            pj = (gj - (meta["box"]["north"] - pn) * FINE) // 4
            pi_ = (gi - (pw - meta["box"]["west"]) * FINE) // 4
            ok = (pj >= 0) & (pj < pcl.shape[0]) & (pi_ >= 0) & (pi_ < pcl.shape[1])
            pcl[pj[ok], pi_[ok], 2] = np.maximum(pcl[pj[ok], pi_[ok], 2], BAR_STONY)
            pcl[pj[ok], pi_[ok], 0] = 0
            pcl[pj[ok], pi_[ok], 3] = 0
            report["bar_texels"] = report.get("bar_texels", 0) + int(ok.sum())
        if bars is not None:
            records = bank_records(res["game"], gw.get("_cut_banks"), bars, (j0, i0), meta["box"])
            if records:
                surface.setdefault("borders", {}).setdefault("banks", {}).update(_plain(records))
                report["bank_sides"] = report.get("bank_sides", 0) + sum(len(v) for v in records.values())
    allruns = np.vstack([runs, np.array(new_runs, np.int32).reshape(-1, 4)]) if new_runs else runs
    order = np.lexsort((allruns[:, 1], allruns[:, 0]))
    allruns = np.ascontiguousarray(allruns[order].astype("<i4"))
    if undo is None:
        _put_raw(pc.keep, folder, rspec["file"], np.ascontiguousarray(rock).tobytes(), "zlib")
        _put_raw(pc.keep, folder, pspec["file"], np.ascontiguousarray(pcl).tobytes(), "zlib")
        pspec["sha256"] = hashlib.sha256(np.ascontiguousarray(pcl).tobytes()).hexdigest()
        pspec["bytes"] = os.path.getsize(os.path.join(folder, pspec["file"]))
        _put_raw(pc.keep, folder, "water.bin", allruns.tobytes(), "zlib")
        _put_json(pc.keep, folder, "water.json", doc)
        _put_raw(pc.keep, folder, cspec["file"], np.ascontiguousarray(classes).tobytes(), "zlib")
        _put_raw(pc.keep, folder, cuts_spec["file"], np.ascontiguousarray(cuts).tobytes(), "zlib")
        _put_json(pc.keep, folder, "heights.json", heights)
        _put_json(pc.keep, folder, "surface.json", surface)
        raw = np.ascontiguousarray(fine.astype("<f2")).tobytes()
        _put_raw(pc.keep, folder, "height_fine.bin", raw, "zstd")
        meta["height_fine"]["sha256"] = hashlib.sha256(raw).hexdigest()
        meta["height_fine"]["bytes"] = os.path.getsize(os.path.join(folder, "height_fine.bin"))
    else:
        # kept (live): the arrays and documents are the kept ones, changed in place; flush_world() compresses them, records their sizes
        # and hashes the land and the paint classes
        pspec["bytes"] = pspec.get("bytes")
        meta["height_fine"]["bytes"] = meta["height_fine"].get("bytes")
        _put_raw(pc.keep, folder, "water.bin", allruns.tobytes(), "zlib")
        pc.keep.codec.update({rspec["file"]: "zlib", pspec["file"]: "zlib", cspec["file"]: "zlib", cuts_spec["file"]: "zlib",
                           meta["height_fine"]["file"]: "zstd"})
        pc.keep.written.update((rspec["file"], pspec["file"], cspec["file"], cuts_spec["file"], meta["height_fine"]["file"],
                             "water.json", "heights.json", "surface.json", "world.json"))
    meta["height_fine"]["codec"] = "zstd"
    meta["surface"]["water"]["runs_count"] = int(len(allruns))
    meta["surface"]["water"]["reaches"] = len(doc["reaches"])
    meta["surface"]["water"]["steps"] = len(doc["steps"])
    if undo is None:
        _put_json(pc.keep, folder, "world.json", meta, indent=1)
    if pc.world_out is None:                   # the prototype's patched copy keeps its report; the stage writes planes_faces.json
        json.dump(report, open(os.path.join(folder, "patch_report.json"), "w"), indent=1)
    return folder, report
