#!/usr/bin/env python3
"""The face family of the land's faces: rock, clay, sandstone, ice, cut bank or chalk (FEAT.91 packages 6 and 8, ADVICE-GEOMETRY.md
2.7, BANKS.md (a)).

The user (2026-10-23): hills as a barrier "has to be more of a cliff" -- a steep earth/soft-rock cliff, sandstone-like, orange
to ochre -- and "grey rock for hard words and mountain country, the sandstone-earth cliff elsewhere". Before this the shader
painted every face steeper than about 45 degrees grey mountain rock, whatever the room or its words (BANKS.md section 1 row 7).
The user (2026-10-25, two photos: an eroded river cut bank, chalk sea cliffs in mist): "May be we could have more forms and
textures?" -- so face FAMILIES, each picked by where it stands, a few seeded variants each (package 8).

The ONE place that decides a face's family. It runs once on the final land (planes_faces_stage.run_in(), after the contract):
every point on a cut or on steep land (a step of STEEP_STEP or more to a neighbouring point) beside a room gets a family and a
variant, and they are written as faces.bin (world.json `surface.faces`), a coarse map of TEXELS_PER_CELL texels a cell, RG8: R
the share of soft faces (every family but rock) among the texel's tagged points, G the texel's family and variant
(FAMILY_STEP * family + VARIANT_STEP * variant + 4; families SOFT_ORDER). A texel with no tagged point takes its tagged
neighbours' (SPREAD texels), so a family runs on past a room's cell into the open land's steep ground beside it and fades out
there, never on a cell's line. The land shader reads it once a vertex on every ring (four texels, a noise moving the read), so
near and far faces agree. 6.6 MB on the GPU, nothing kept in the client's memory. Each room's sides that are faces get their
family and variant in heights.json (`faces`, faces_word(): "nB2wS0"), for the client's dressing (FaceDressing).

A point's face is the edge between two cells nearest it across the land's fall (a cut's own axis, else the steeper of the two
gradients): its cell and the one beside it on the nearer side. The edge's drop is the largest of its points' (the land DROP_REACH
points either way across the fall) and its water the strongest beside any of its points (the sea, running water, still water).
Each edge's family is edge_kind() of the rooms in its two cells (or one room for a face inside a cell), first that holds:
  1. ice words (a glacier, an ice wall)                                                       -> ice
  1b. the land reading's rock (FEAT.289: the compiled room_land row's `rock` of either room, the first read; abrupt_face.ROCK_FACE):
     a stone family (granite, dark rock, slate, grey rock -> rock; limestone, chalk -> chalk; sandstone; ice)  -> that family
  2. the mountains' country, hard ground: a room of MOUNTAINS, TUNNEL or CAVERN on either side, a fall (deathtrap), a
     massif's room, a hand's summit (land_hand.json: mountain land with no room, SUMMIT) on the side with no room  -> rock
  2a. the land reading's earth family (clay, peat -> clay; an earth bank -> cut bank)          -> that family
  2b. an ABRUPT face (bake/abrupt_face.py: a hill's closed side to other land, FEAT.226 round 6): its owner's material, the area's
     rock (a brook's bank clay) -> rock; never a soft rule. Its points
     are marked ABRUPT_POINT and its texels FACE_ABRUPT (land_codecs), so the shader draws the face rock from a lower slope than
     open land, where a 45-degree hill face read as a grassy step (489 Limestone Hills' north, round 5)
  2c. a gem bed's rim cliff (FIX.688: a bed's side that drops more than the land between can ease, socket_fit.rim_sides()), room
     or none: an owned abrupt face of abrupt_face.rim_material() (a read stone, else rock), its points ABRUPT_POINT (rim_points())
  3. the side's kind DECIDED by the hand, the words or a reading (the folder's side_kinds.json, made by this bake):
     rock, cliff, mountain, rock_slope, chasm                                                 -> rock, any other: soft (no 6)
  5. the sea beside and a drop of CHALK_DROP or more, or a cliff top's words over the sea      -> chalk
     (readings_sides.sea_cliff(): the client's sea cliff, SeaCliffs)
  6. hard words in a room's description (cliff, precipice, sheer rock, crag, gorge ...)       -> rock
  0. open land, no room in either cell (the relief beyond the rooms, the sea's bed): untagged, the shader's slope rule (rock)
     as before; a cut there                                                                    -> rock
  8. running water beside (a river, a stream, a ford, a course): a drop of BANK_DROP or less  -> cut bank, more: sandstone
     (the river cliffs of the 2026-10-23 photos)
  9. a hill in a dry region (DRY_REGIONS, regions.json by the room's area)                    -> sandstone
 10. else                                                                                      -> clay (brown loam)
The variant (0..VARIANTS-1) is seeded by the edge (variant_of()): root density, groove spacing, strata thickness, tint.

  python3 bake/face_kinds.py [WORLD] [--map MAP] [--write]     census of a world folder (the shipped data/world by default);
                                                                      --write writes its faces.bin as the stage does
"""
from __future__ import annotations

import argparse
import collections
import json
import os
import re
import sys
import time
import zlib

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(HERE)
if PROJECT not in sys.path:
    sys.path.insert(0, PROJECT)
from bake import abrupt_face
from bake.land import face_line
from bake.shared import land_codecs, words  # noqa: E402
from bake.shared.grid import FINE  # noqa: E402
from bake.shared import vocab  # noqa: E402
from bake.side_plan.side_record import FAMILY_LETTER, SIDE_ORDER  # noqa: E402

ROOT = PROJECT
SIDE_TABLE_NAME = "side_kinds.json"     # the bake's own output in its folder (side_kinds.stage(), BAKE.12)
PER = FINE                       # fine points a cell
STEEP_STEP = 1.6                 # units between two neighbouring points (2 apart): 39 degrees, under the shader's rock (45)
ROCK, EARTH, SANDSTONE, ICE, BANK, CHALK = range(6)
CLAY = EARTH                     # the brown loam of inland banks and hills (package 6's "earth")
KINDS = ("rock", "clay", "sandstone", "ice", "bank", "chalk")
KIND_MASK = 7                    # a point's byte: TAGGED | ABRUPT_POINT | variant << VARIANT_SHIFT | kind
ABRUPT_POINT = 0x40              # the point lies on an abrupt face (bake/abrupt_face.py)
VARIANT_SHIFT = 3
VARIANTS = 4
SOFT_ORDER = (CLAY, SANDSTONE, ICE, BANK, CHALK)     # faces.bin's family numbers 0..4 (the shader's face_kind_at())
FAMILY_STEP = land_codecs.FAMILY_STEP        # G = FAMILY_STEP * family + VARIANT_STEP * variant + FACE_BIAS (bake/shared/land_codecs.py)
VARIANT_STEP = land_codecs.VARIANT_STEP
TEXELS_PER_CELL = 2              # faces.bin: 4 x 4 fine points a texel (8 units)
SPREAD = 2                       # texels a kind runs on into texels with no tagged point
DROP_REACH = 4                   # points either way across a face's fall its drop is read over (8 units)
WATER_REACH = 4                  # points either way across the fall the water beside a face is looked for
BANK_DROP = 5.0                  # a face over running water this high or lower is a cut bank (1-3 m of earth and the water's depth)
CHALK_DROP = 6.0                 # a face over the sea this high or higher is a chalk sea cliff
NO_WATER, STILL, RUNNING, SEA = range(4)
WATER_OF_REACH = {"lake": STILL, "river": RUNNING, "shallow": RUNNING, "course": RUNNING}
DRY_REGIONS = ("eriador", "dunland", "rohan", "trollshaws", "isengard")
FACES_FORMAT = ("RG8, %d texels a cell, rows north to south, deflated: R the share of soft faces (every family but rock) among the "
                "texel's points on a cut or steep land, G %d * family (0 clay, 1 sandstone, 2 ice, 3 cut bank, 4 chalk) + %d * variant "
                "(0..%d) + 4 of its most common soft family, + 1 where an abrupt face lies in it; a texel with none takes its neighbours' (bake/face_kinds.py)" % (
                    TEXELS_PER_CELL, FAMILY_STEP, VARIANT_STEP, VARIANTS - 1))
HARD_TERRAIN = ("MOUNTAINS", "TUNNEL", "CAVERN")
ROCK_SIDES = ("rock", "cliff", "mountain", "rock_slope", "chasm")
DECIDING = ("hand", "words", "reading")
SIDE_NAME = vocab.names(4)
OPPOSITE = vocab.opposite(4, as_letters=True)
HARD_WORDS, ICE_WORDS = words.HARD_ROCK, words.ICE_FACE


class Room:
    """What edge_kind() reads of a room."""
    __slots__ = ("id", "terrain", "desc", "fall", "massif", "sides", "region", "name", "rock")

    def __init__(self, id_, terrain, desc="", fall=False, massif=False, sides=None, region="", name="", rock=None):
        self.id, self.terrain, self.desc, self.fall, self.massif = id_, terrain, desc, fall, massif
        self.rock = rock                 # the land reading's rock family (room_land.json `rock`), None where unread
        self.sides = sides or {}         # side letter -> side_kinds.json entry {"kind", "reason": [...]}
        self.region = region or ""       # regions.json's region of the room's area ("" for none)
        self.name = name or ""


# A cell of a hand's summit with no room in it (bake/inputs/hand_readers.py read_hand_summits(): land_hand.json, mountain land raised where no room is):
# its faces are the mountains' (rule 2), never the earth of the foothill room at its foot (MAPEDIT.162/330: the Blue Mountains behind the
# Dwarven Halls' gate drew the Lhun Valley foothills' brown clay up their flank, "one rock tone should cover the whole mountain").
SUMMIT = Room("", "MOUNTAINS", name="a hand's summit")


def summit_cells(summits, box):
    """The cells (column, row of the box: east of `box` west, south of its north) whose middle lies within a hand summit's radius, a set;
    `summits` read_hand_summits()'s [{"at": (x, y) cells, "radius"}], `box` (west, north) in cells."""
    west, north = box
    out = set()
    for summit in summits or ():
        x, y = float(summit["at"][0]), float(summit["at"][1])
        r = float(summit["radius"])
        for cy in range(int(np.floor(y - r)), int(np.ceil(y + r)) + 1):
            for cx in range(int(np.floor(x - r)), int(np.ceil(x + r)) + 1):
                if (cx - x) ** 2 + (cy - y) ** 2 <= r * r:
                    out.add((cx - west, north - cy))
    return out


def read_ranges():
    """The named ranges of rock_hand.json (`ranges`, RegionRock's), [] where it has none."""
    path = os.path.join(PROJECT, "data", "overlays", "rock_hand.json")
    if not os.path.exists(path):
        return []
    with open(path, encoding="utf-8") as handle:
        return json.load(handle).get("ranges") or []


def range_cells(summits, ranges, box):
    """The cells (as summit_cells()) of the summits a named range holds (rock_hand.json `ranges`: its mass wears the range's one rock); `summits`
    read_hand_summits()'s rows, by their id."""
    named = {str(i) for row in ranges or () for i in row.get("summits", ())}
    return summit_cells([s for s in summits or () if str(s.get("id")) in named], box)


def soft_kind(rooms, drop=0.0, water=NO_WATER):
    """(family, reason) of a soft face (rules 8-10 of the module's chain)."""
    if water == RUNNING:
        if drop <= BANK_DROP:
            return BANK, "a cut bank (running water, a low drop)"
        return SANDSTONE, "a river cliff (running water, a high drop)"
    if any(r.terrain == "HILLS" and r.region in DRY_REGIONS for r in rooms):
        return SANDSTONE, "dry hills"
    return CLAY, "clay"


def edge_kind(a, b, side, drop=0.0, water=NO_WATER, abrupt=None):
    """(family, reason) of the face between room `a` and room `b` across `a`'s side `side` (n/e/s/w); either None (open land),
    b None and side None for a face inside a's cell. `drop`: the face's height (units), `water`: the strongest water beside it
    (NO_WATER, STILL, RUNNING, SEA). The side table's seeded pick (not decided) does not make rock: a hill's "cliff" or "rock"
    drawn by chance is the hill's earth cliff; in the mountains (MOUNTAINS on a side) it is rock by rule 2. No reach round the
    mountains' rooms: the hills beside them (8517 Rolling Hills, 118763 Grassy Hills: BANKS.md) are clay. `abrupt`: the owner of the
    abrupt face the side is (bake/abrupt_face.py), whose material wins over every soft rule (2b)."""
    rooms = [r for r in (a, b) if r is not None]
    if any(ICE_WORDS.search(r.desc) for r in rooms):
        return ICE, "ice words"
    read = abrupt_face.read_family([r.rock for r in rooms])
    if read and read[0] in abrupt_face.STONE:
        return KINDS.index(read[0]), read[1]
    for r in rooms:
        if r.terrain in HARD_TERRAIN:
            return ROCK, "terrain " + r.terrain.lower()
        if r.fall:
            return ROCK, "a fall"
        if r.massif:
            return ROCK, "a massif"
    if read:
        return KINDS.index(read[0]), read[1]
    if abrupt:
        name, why = abrupt_face.material(abrupt, [r.rock for r in rooms])
        return KINDS.index(name), why
    entries = []
    if side is not None:
        if a is not None and side in a.sides:
            entries.append(a.sides[side])
        if b is not None and OPPOSITE[side] in b.sides:
            entries.append(b.sides[OPPOSITE[side]])
    decided = [e for e in entries if any(str(why).startswith(DECIDING) for why in e.get("reason", ()))]
    if decided and decided[0]["kind"] in ROCK_SIDES:
        return ROCK, "side %s (decided)" % decided[0]["kind"]
    if water == SEA and (drop >= CHALK_DROP or any(sea_cliff_words(r) for r in rooms)):
        return CHALK, "a sea cliff"
    if not decided and any(HARD_WORDS.search(r.desc) for r in rooms):
        return ROCK, "hard words"
    return soft_kind(rooms, drop, water)


def sea_cliff_words(room):
    """Whether a room's name or words make it a cliff top over the sea (tools/readings_sides.py's sea_cliff(): the rule that gives
    the client its sea cliff, SeaCliffs): its face onto the sea is chalk even where the land's own drop is low."""
    from bake.inputs import readings_sides
    return bool(readings_sides.sea_cliff({"name": room.name, "desc": room.desc}))


def variant_of(code):
    """The seeded variant (0..VARIANTS-1) of the edge numbered `code` (point_kinds()' canonical edge): the same edge, the same look,
    from bake to bake."""
    return int(((int(code) * 2654435761) & 0xFFFFFFFF) >> 13) % VARIANTS


def load_rooms(world, map_path, side_table=None):
    """{room id (str): Room} of the rooms heights.json lays on the land, and {cell (cx, cy) of the fine grid: room id}. A room's `rock`
    is its compiled room_land row's (the world folder's room_land.json.gz, bake/land/landform_field.py)."""
    from bake.inputs import room_reading as rr
    from bake.inputs import drawn_rooms as rd
    from bake.shared.world_io import as_folder
    world = as_folder(world)
    heights = world.load("heights.json")["rooms"]
    mm = rd.load_drawn(map_path)
    keys, _ = rr.by_key(mm)
    sides = {}
    if side_table is None and world.exists(SIDE_TABLE_NAME):         # the table of THIS bake's land, never a committed one
        side_table = world.path(SIDE_TABLE_NAME)
    if side_table and os.path.exists(side_table):
        sides = json.load(open(side_table)).get("rooms", {})
    massif_rooms = set()
    if world.exists("massifs.json"):
        massif_rooms = {str(r) for r in (world.load("massifs.json").get("rooms") or {})}
    from bake.inputs import regions as regions_  # the one place an area is turned into its region (FEAT.91 package 14)
    region_of = regions_.region_of_areas()
    from bake.land import landform_field
    land_rows = landform_field.load(world.folder).rows       # the compiled room_land rows: each room's read rock (FEAT.289)
    rooms, cells, area = {}, {}, {}
    for rid, row in heights.items():
        core = row.get("core")
        m = mm.get(int(rid)) if rid.isdigit() else None
        if not core or m is None:
            continue
        own = sides.get(keys.get(int(rid)) or "", {})
        rooms[rid] = Room(rid, m["terrain"], m["desc"] or "", rr.deathtrap(m), rid in massif_rooms,
                          {d: own[name] for d, name in SIDE_NAME.items() if name in own}, region_of.get(m.get("area") or "", ""),
                          m.get("name") or "", ((land_rows.get(rid) or {}).get("rock") or {}).get("v"))
        cell = (((core[0] + core[1]) // 2) // PER, ((core[2] + core[3]) // 2) // PER)
        size = (core[1] - core[0] + 1) * (core[3] - core[2] + 1)
        if cell not in cells or size > area[cell] or (size == area[cell] and int(rid) < int(cells[cell])):
            cells[cell], area[cell] = rid, size
    # the falls: no plate, no core; their map cell (the world's storey) is theirs where no room of the land holds it
    box = world.load("world.json")["box"]
    for i, m in mm.items():
        if rr.deathtrap(m) and m["at"][2] == 0:
            cell = (m["at"][0] - box["west"], box["north"] - m["at"][1])
            if cell not in cells:
                rid = str(i)
                rooms[rid] = Room(rid, m["terrain"], m["desc"] or "", True, False, {}, "", m.get("name") or "")
                cells[cell] = rid
    return rooms, cells


def tag_points(fine, bits):
    """(j, i, axis) of every point on a cut or steep land: axis 0 the face runs across x (east-west fall), 1 across y."""
    cut = (bits & 3) != 0
    step_x = np.abs(np.diff(fine, axis=1)) >= STEEP_STEP
    step_y = np.abs(np.diff(fine, axis=0)) >= STEEP_STEP
    steep = np.zeros(fine.shape, bool)
    steep[:, :-1] |= step_x
    steep[:, 1:] |= step_x
    steep[:-1, :] |= step_y
    steep[1:, :] |= step_y
    j, i = np.nonzero(cut | steep)
    b = bits[j, i]
    gx = fine[j, np.minimum(i + 1, fine.shape[1] - 1)] - fine[j, np.maximum(i - 1, 0)]
    gy = fine[np.minimum(j + 1, fine.shape[0] - 1), i] - fine[np.maximum(j - 1, 0), i]
    axis = np.where((b & 1) != 0, 0, np.where((b & 2) != 0, 1, np.where(np.abs(gx) >= np.abs(gy), 0, 1))).astype(np.int8)
    return j, i, axis


TAGGED = 0x80


def across(shape, j, i, axis, k):
    """The point `k` points from each point (j, i) across its fall (axis 0: along x, 1: along y), clipped to the grid `shape`."""
    rows, cols = shape
    jj = np.where(axis == 1, np.clip(j + k, 0, rows - 1), j)
    ii = np.where(axis == 0, np.clip(i + k, 0, cols - 1), i)
    return jj, ii


def point_drops(fine, j, i, axis):
    """Each point's face height: the most the land differs between DROP_REACH points either way across its fall."""
    drop = np.zeros(len(j), np.float32)
    for k in range(1, DROP_REACH + 1):
        ja, ia = across(fine.shape, j, i, axis, k)
        jb, ib = across(fine.shape, j, i, axis, -k)
        drop = np.maximum(drop, np.abs(fine[ja, ia].astype(np.float32) - fine[jb, ib].astype(np.float32)))
    return drop


def point_waters(water, sea, j, i, axis, shape):
    """Each point's strongest water within WATER_REACH points across its fall: `water` the fine points' NO_WATER / STILL / RUNNING
    (water.bin's reaches), `sea` the coarse texels of the sea (TEXELS_PER_CELL a cell; None for none)."""
    got = np.zeros(len(j), np.uint8)
    if water is None and sea is None:
        return got
    per = PER // TEXELS_PER_CELL
    for k in range(-WATER_REACH, WATER_REACH + 1):
        jj, ii = across(shape, j, i, axis, k)
        if water is not None:
            got = np.maximum(got, water[jj, ii])
        if sea is not None:
            sj = np.clip(jj // per, 0, sea.shape[0] - 1)
            si = np.clip(ii // per, 0, sea.shape[1] - 1)
            got = np.maximum(got, np.where(sea[sj, si], SEA, NO_WATER).astype(np.uint8))
    return got


def mouth_family(room_faces, room, side, across, mouths, rooms):
    """(family, reason) of a laid cave mouth's face: room `room`'s side `side`, `across` the room beyond it (None: none). The rock or
    earth a mouth is set in takes the family of the faces beside it: its room's other face sides, else the room's beyond it (their most
    common family; the first in SIDE_ORDER of equals), never a mouth's own edge; with none, its room's own ground: rock in the mountains'
    country (HARD_TERRAIN), else the earth (clay), never a contrasting default (FIX.548, the user on 118877 E: "bad colour pick for the
    entrance!": the dry hills' orange sandstone on green grass)."""
    for rid, why in ((room, "its room's faces"), (across, "the faces of the room beyond")):
        seen = [e[0] for letter, e in sorted((room_faces.get(rid) or {}).items(), key=lambda t: SIDE_ORDER.index(t[0]))
                if (rid, letter) not in mouths and (rid, letter) != (across, OPPOSITE[side])]     # (never its own edge's)
        if seen:
            return KINDS.index(max(seen, key=lambda f: (seen.count(f), -seen.index(f)))), "a mouth's face: " + why
    own = rooms.get(room)
    return (ROCK, "a mouth's face: its room's rock") if own is not None and own.terrain in HARD_TERRAIN else (CLAY, "a mouth's face: its room's earth")


def rim_points(rows, shape, box, rooms):
    """(mask, family) over the fine grid of `shape` of every drawn gem bed's rim cliff (FIX.688: surface.json `sockets` rows' `rim`,
    socket_fit.mark_rims()): the points of its band (socket_fit.rim_band()) and the cliff's stone family (abrupt_face.rim_material() of the
    rooms' read rock, `rooms` load_rooms()'). `box` (west, north) in cells. point_kinds() marks them ABRUPT_POINT in that family."""
    from bake.sockets import socket_fit
    mask = np.zeros(shape, bool)
    family = np.zeros(shape, np.uint8)
    west, north = box if box is not None else (0, 0)
    for row in rows or ():
        if not row.get("laid") or not row.get("drawn", True):
            continue
        for warn in row.get("rim") or ():
            got = socket_fit.rim_band(row, warn, shape, west, north, PER)
            if got is None:
                continue
            j0, i0, band = got
            name, _why = abrupt_face.rim_material([getattr(rooms.get(i), "rock", None) for i in abrupt_face.rim_rooms(row, warn)])
            mask[j0:j0 + band.shape[0], i0:i0 + band.shape[1]] |= band
            family[j0:j0 + band.shape[0], i0:i0 + band.shape[1]][band] = KINDS.index(name)
    return mask, family


def point_kinds(fine, bits, rooms, cells, say=print, box=None, water=None, sea=None, summits=None, abrupt=None, mouths=None, ranges=None,
                rims=None):
    """Each fine point's face (land `fine`, cut `bits`): TAGGED | variant << VARIANT_SHIFT | its family on a cut or steep land beside a
    room, 0 elsewhere; the faces of the rooms' sides ({room id: {letter: [family, variant, drop, reason]}}); and the census. `box`: (west,
    north) of the world's box in cells; `water`, `sea`: point_waters()'; `summits`: summit_cells()' (a cell with no room there is SUMMIT);
    `abrupt`: {frozenset({a, b}): owner} of the abrupt faces (bake/abrupt_face.py), their points marked ABRUPT_POINT. `mouths`: the
    laid cave mouths' sides {(room id, letter)} (mouth_seats.json `laid`): their faces take mouth_family(). `rims`: rim_points()' (mask,
    family) of the gem beds' rim cliffs (FIX.688): their steep points are an owned abrupt face of that stone, room or not."""
    summits = summits or set()
    ranges = ranges or set()        # range_cells(): a face on a named range's mass is its rock, whatever a room's words call the stone but ice (MAPEDIT.330)
    abrupt = abrupt or {}
    t = time.time()
    deep_c, wide_c = fine.shape[0] // PER, fine.shape[1] // PER
    j, i, axis = tag_points(fine, bits)
    # where the point counts as standing: moved by the natural face line's wander (bake/land/face_line.py, FIX.268), so a change of kind
    # (rock to earth, a tagged face to open land) runs along a wandering line, never a cell's (no straight lines in nature)
    west, north = box if box is not None else (0, 0)
    we, wn = face_line.warp((west - 0.5) * 16.0 + (i + 0.5) * 2.0, (north + 0.5) * 16.0 - (j + 0.5) * 2.0)
    pi_ = np.clip(np.floor(i + 0.5 + we / 2.0), 0, fine.shape[1] - 1).astype(np.int64)
    pj_ = np.clip(np.floor(j + 0.5 - wn / 2.0), 0, fine.shape[0] - 1).astype(np.int64)
    cx, cy = pi_ // PER, pj_ // PER
    # the edge nearest the point across its fall: the canonical edge (cell, 0 its east side / 1 its south side)
    east_half = (pi_ % PER) >= PER // 2
    south_half = (pj_ % PER) >= PER // 2
    ex = np.where(axis == 0, np.where(east_half, cx, cx - 1), cx)
    ey = np.where(axis == 1, np.where(south_half, cy, cy - 1), cy)
    code = (ey.astype(np.int64) * (wide_c + 2) + (ex.astype(np.int64) + 1)) * 2 + axis
    uniq, back = np.unique(code, return_inverse=True)
    # each edge's drop (its points' largest) and water (the strongest beside any of its points)
    edge_drop = np.zeros(len(uniq), np.float32)
    np.maximum.at(edge_drop, back, point_drops(fine, j, i, axis))
    edge_water = np.zeros(len(uniq), np.uint8)
    np.maximum.at(edge_water, back, point_waters(water, sea, j, i, axis, fine.shape))
    kinds = np.zeros(len(uniq), np.uint8)
    variants = np.zeros(len(uniq), np.uint8)
    steep_edge = np.zeros(len(uniq), bool)
    abrupt_by = collections.Counter()
    open_land = np.zeros(len(uniq), bool)
    reasons = []
    room_faces = collections.defaultdict(dict)
    mouths = mouths or set()
    at_mouth = []
    for n, c in enumerate(uniq.tolist()):
        ax = c & 1
        cell = c >> 1
        y, x = divmod(cell, wide_c + 2)
        x -= 1
        a_cell, b_cell = (x, y), ((x + 1, y) if ax == 0 else (x, y + 1))
        ra, rb = cells.get(a_cell), cells.get(b_cell)
        a, b = rooms.get(ra) if ra else None, rooms.get(rb) if rb else None
        inside = ra is not None and ra == rb
        if (a is None) != (b is None):
            a = SUMMIT if a is None and a_cell in summits else a
            b = SUMMIT if b is None and b_cell in summits else b
        if a is None and b is None:
            # open land, no room on either side (the relief beyond the rooms, the sea's bed): left to the shader's slope rule,
            # a cut there tagged rock as that rule draws it
            kinds[n], open_land[n] = ROCK, True
            reasons.append("open land")
            continue
        drop = float(edge_drop[n])
        owner = abrupt.get(frozenset((ra,))) if inside else None if ra is None or rb is None else abrupt.get(frozenset((ra, rb)))   # (inside: a canyon's walls)
        k, why = edge_kind(a, None if inside else b, None if inside else ("e" if ax == 0 else "s"), drop, int(edge_water[n]), owner)
        if k != ICE and (a_cell in ranges or b_cell in ranges):
            k, why = ROCK, "a named range's rock"
        kinds[n] = k
        steep_edge[n] = owner is not None
        if owner:
            abrupt_by[KINDS[k]] += 1
        variants[n] = variant_of(c)
        reasons.append(why)
        if not inside:
            entry = [KINDS[k], int(variants[n]), round(drop, 1), why]
            if a is not None and a is not SUMMIT:
                room_faces[a.id]["e" if ax == 0 else "s"] = entry
            if b is not None and b is not SUMMIT:
                room_faces[b.id]["w" if ax == 0 else "n"] = entry
            for own, letter, other in ((a, "e" if ax == 0 else "s", b), (b, "w" if ax == 0 else "n", a)):
                if own is not None and (own.id, letter) in mouths:
                    at_mouth.append((n, own.id, letter, None if other is None or other is SUMMIT else other.id))
    for n, rid, letter, other in at_mouth:      # a laid mouth's face: the family of the faces beside it (mouth_family())
        k, why = mouth_family(room_faces, rid, letter, other, mouths, rooms)
        kinds[n], reasons[n] = k, why
        for side_of, side in ((rid, letter), (other, OPPOSITE[letter])):
            if side_of is not None and side in room_faces.get(side_of, {}):
                room_faces[side_of][side] = [KINDS[k]] + room_faces[side_of][side][1:3] + [why]
    point_kind = kinds[back]
    point_variant = variants[back]
    point_abrupt = steep_edge[back]
    on_cut = (bits[j, i] & 3) != 0
    keep = on_cut | ~open_land[back]
    on_rim = np.zeros(len(j), bool)
    if rims is not None:
        on_rim = rims[0][j, i]
        point_kind = np.where(on_rim, rims[1][j, i], point_kind).astype(np.uint8)
        point_abrupt = point_abrupt | on_rim
        keep |= on_rim
    rim_n = int(on_rim.sum())
    j, i, point_kind, point_variant, on_cut, point_abrupt = j[keep], i[keep], point_kind[keep], point_variant[keep], on_cut[keep], point_abrupt[keep]
    faces = np.zeros(bits.shape, np.uint8)
    faces[j, i] = TAGGED | np.where(point_abrupt, ABRUPT_POINT, 0).astype(np.uint8) | (point_variant << VARIANT_SHIFT) | point_kind
    # the census: points on a cut and on steep land by kind, cut edges (bits) by kind, the reasons by edges
    edges_cut = ((bits[j, i] & 1) != 0).astype(np.int64) + ((bits[j, i] & 2) != 0).astype(np.int64)
    names = KINDS
    every = range(len(KINDS))
    census = {
        "cut_points": {names[k]: int(np.count_nonzero(on_cut & (point_kind == k))) for k in every},
        "cut_edges": {names[k]: int(edges_cut[point_kind == k].sum()) for k in every},
        "steep_points": {names[k]: int(np.count_nonzero(~on_cut & (point_kind == k))) for k in every},
        "edges": {names[k]: int(np.count_nonzero((kinds == k) & ~open_land)) for k in every},
        "open_land_edges": int(open_land.sum()),
        "edge_reasons": dict(collections.Counter(reasons).most_common()),
        "variants": {names[k]: [int(np.count_nonzero((kinds == k) & ~open_land & (variants == v))) for v in range(VARIANTS)]
                     for k in every if k != ROCK},
        "room_sides": {names[k]: sum(1 for by in room_faces.values() for e in by.values() if e[0] == names[k]) for k in every},
        "untagged_cuts": int(np.count_nonzero(((bits & 3) != 0) & ((faces & TAGGED) == 0))),
        "abrupt_edges": dict(sorted(abrupt_by.items())),        # the abrupt faces' edges by the family drawn (never clay or a cut bank)
        "abrupt_points": int(point_abrupt.sum()),
        "rim_points": rim_n,            # the gem beds' rim cliffs' points (FIX.688, rim_points())
        "seconds": round(time.time() - t, 1),
    }
    say("face kinds: %d points tagged (%d on a cut), %d edges; cut edges %s; steep points %s" % (
        len(j), int(on_cut.sum()), len(uniq), json.dumps(census["cut_edges"]), json.dumps(census["steep_points"])))
    return faces, dict(room_faces), census


def faces_map(faces):
    """faces.bin's texels (rows, columns, 2) uint8 of point_kinds()' `faces`: TEXELS_PER_CELL a cell, R the soft share, G the most
    common soft family (SOFT_ORDER's number) and its largest variant there, plus FACE_ABRUPT where a point of an abrupt face lies in
    the texel; a texel with no tagged point takes the sums (and variants) of its tagged neighbours', SPREAD times (never the abrupt)."""
    per = PER // TEXELS_PER_CELL
    rows, cols = faces.shape[0] // per, faces.shape[1] // per
    f = faces[:rows * per, :cols * per].reshape(rows, per, cols, per)
    tagged = (f & TAGGED) != 0
    kind = f & KIND_MASK
    variant = ((f >> VARIANT_SHIFT) & (VARIANTS - 1)).astype(np.int8)
    abrupt = (tagged & ((f & ABRUPT_POINT) != 0)).any(axis=(1, 3))         # (never spread: the face's own texels)
    tag = tagged.sum(axis=(1, 3)).astype(np.float64)
    counts = np.zeros((len(SOFT_ORDER), rows, cols), np.float64)
    most = np.full((len(SOFT_ORDER), rows, cols), -1, np.int8)
    for n, k in enumerate(SOFT_ORDER):
        mine = tagged & (kind == k)
        counts[n] = mine.sum(axis=(1, 3))
        most[n] = np.where(mine, variant, -1).max(axis=(1, 3))
    for _ in range(SPREAD):
        empty = tag == 0
        tag_sum = np.zeros_like(tag)
        count_sum = np.zeros_like(counts)
        most_of = np.full_like(most, -1)
        padded_tag = np.pad(tag, 1)
        padded_counts = np.pad(counts, ((0, 0), (1, 1), (1, 1)))
        padded_most = np.pad(most, ((0, 0), (1, 1), (1, 1)), constant_values=-1)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if dx or dy:
                    tag_sum += padded_tag[1 + dy:1 + dy + rows, 1 + dx:1 + dx + cols]
                    count_sum += padded_counts[:, 1 + dy:1 + dy + rows, 1 + dx:1 + dx + cols]
                    most_of = np.maximum(most_of, padded_most[:, 1 + dy:1 + dy + rows, 1 + dx:1 + dx + cols])
        tag[empty] = tag_sum[empty]
        counts[:, empty] = count_sum[:, empty]
        most[:, empty] = most_of[:, empty]
    soft = counts.sum(axis=0)
    family = counts.argmax(axis=0)
    chosen = np.take_along_axis(most, family[None], axis=0)[0]
    out = np.zeros((rows, cols, 2), np.uint8)
    share = np.divide(soft, tag, out=np.zeros_like(soft), where=tag > 0)
    out[:, :, 0] = np.round(255.0 * share).astype(np.uint8)
    out[:, :, 1] = (np.where(soft > 0, land_codecs.face_byte(family, np.maximum(chosen, 0)), 0) + land_codecs.FACE_ABRUPT * abrupt).astype(np.uint8)
    return out


def faces_word(by_side):
    """heights.json's `faces` of a room: each face side as its letter, its family's letter (FAMILY_LETTER) and its variant, in the
    order n e s w ("nB2wS0": north a cut bank of variant 2, west sandstone of variant 0). The client's FaceDressing reads it."""
    return "".join(letter + FAMILY_LETTER[by_side[letter][0]] + str(by_side[letter][1]) for letter in SIDE_ORDER if letter in by_side)


def load_water(world, shape):
    """(water, sea) for point_waters(): the fine points' STILL / RUNNING by water.bin's reaches (water.json), and the sea's texels of
    classes.bin (bake/land/sea.py's rule: the water texels joined to the box's edge through water); None where a file is missing."""
    from bake.shared.world_io import as_folder, read_runs, runs_labels
    world = as_folder(world)
    water = sea = None
    if world.exists("water.json") and world.exists("water.bin"):
        doc = world.load("water.json")
        code = np.zeros(max([r["id"] for r in doc["reaches"]] + [0]) + 1, np.uint8)
        for r in doc["reaches"]:
            code[r["id"]] = WATER_OF_REACH.get(r.get("kind"), STILL)
        water = runs_labels(read_runs(world), shape, np.uint8, code)
    meta = world.load("world.json")
    spec = meta.get("classes")
    if spec and world.exists(spec["file"]):
        from bake.land import sea as sea_mask
        width, height = int(spec["width"]), int(spec["height"])
        classes = zlib.decompress(world.read_bytes(spec["file"]))
        sea = np.frombuffer(bytes(sea_mask.sea_mask(classes, width, height)), np.uint8).reshape(height, width) != 0
    return water, sea


def mouth_sides(world):
    """The laid cave mouths' sides {(room id, letter)} of the world folder (mouth_seats.json `laid`, by "room:side"), empty without it."""
    if not world.exists("mouth_seats.json"):
        return set()
    letters = dict(vocab.letters(4))
    return {(key.split(":")[0], letters.get(key.split(":")[1], key.split(":")[1])) for key in world.load("mouth_seats.json").get("laid") or {}}


def run(world, map_path, say=print, write=True, rooms_out=None, abrupt=None):
    """The faces' families of the world folder `world` (its final land), written as its faces.bin and world.json `surface.faces`, and
    each room's face sides as heights.json `faces`, where `write`. Returns the census; `rooms_out` (a dict) takes each room's face sides
    with their reasons (the command line's --rooms). `world`: its path or a WorldFolder (bake/shared/world_io.py; the planes stage's, held).
    `abrupt`: the abrupt faces {frozenset({a, b}): owner} (PlanesContext.abrupt_faces); None: the hills' of the world's land objects."""
    from bake.shared import land_samples
    from bake.shared.world_io import as_folder
    world = as_folder(world)
    bits = land_samples.load_cuts(world)
    if bits is None:
        say("face kinds: no cuts.bin, nothing tagged")
        return {"written": False}
    fine = np.asarray(land_samples.load_fine(world), np.float32)
    rooms, cells = load_rooms(world, map_path)
    water, sea = load_water(world, fine.shape)
    box = world.load("world.json")["box"]
    from bake.inputs.hand_readers import read_hand_summits
    summits = summit_cells(read_hand_summits(), (box["west"], box["north"]))
    if abrupt is None:
        from bake.land import landform_field
        abrupt = abrupt_face.faces_of(landform_field.face_pairs(landform_field.load(world.folder)), "hill")
    sockets = ((world.load("surface.json").get("sockets") or {}).get("list") or []) if world.exists("surface.json") else []
    faces, room_faces, census = point_kinds(fine, bits, rooms, cells, say, box=(box["west"], box["north"]), water=water, sea=sea,
                                            summits=summits, abrupt=abrupt, mouths=mouth_sides(world),
                                            ranges=range_cells(read_hand_summits(), read_ranges(), (box["west"], box["north"])),
                                            rims=rim_points(sockets, fine.shape, (box["west"], box["north"]), rooms))
    census["rims"] = {}             # the rim cliffs' census rows (abrupt_face.rim_census(): planes_faces.json abrupt_face_sides `rims`)
    abrupt_face.rim_census(sockets, lambda i: getattr(rooms.get(i), "rock", None), census["rims"])
    texels = faces_map(faces)
    census["texels_soft"] = int(np.count_nonzero(texels[:, :, 0]))
    census["texels_by_family"] = {KINDS[k]: int(np.count_nonzero((texels[:, :, 0] > 0) & (texels[:, :, 1] // FAMILY_STEP == n)))
                                  for n, k in enumerate(SOFT_ORDER)}
    if write:
        world.put_raster("faces.bin", texels, 9)              # (bake/common.write_deflated()'s level)
        meta = world.load("world.json")
        meta["surface"]["faces"] = {"file": "faces.bin", "width": int(texels.shape[1]), "height": int(texels.shape[0]),
                                    "per_cell": TEXELS_PER_CELL, "layout": FACES_FORMAT, "untagged_cuts": census["untagged_cuts"],
                                    "variants": VARIANTS, **land_codecs.faces_spec()}
        world.dump("world.json", meta, indent="\t", ensure_ascii=False)
        # the rooms' face sides, for the client's dressing (FaceDressing): heights.json rooms[id]["faces"], faces_word()
        hdoc = world.load("heights.json")
        for rid, row in hdoc["rooms"].items():
            row.pop("faces", None)
            if rid in room_faces:
                row["faces"] = faces_word(room_faces[rid])
        world.dump("heights.json", hdoc)
    census["written"] = bool(write)
    if rooms_out is not None:
        rooms_out.update(room_faces)
    return census


def main(argv=None):
    from bake.shared import paths as store_paths
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("world", nargs="?", default=os.path.join(ROOT, "data", "world"))
    ap.add_argument("--map", default=store_paths.map_path())
    ap.add_argument("--write", action="store_true")
    ap.add_argument("--rooms", default="", help="room ids (comma separated) whose face sides to print with their reasons")
    args = ap.parse_args(argv)
    faces = {}
    census = run(args.world, args.map, write=args.write, rooms_out=faces)
    for rid in [r for r in args.rooms.split(",") if r]:
        print(rid, json.dumps(faces.get(rid, {})))
    print(json.dumps(census, indent=1))


if __name__ == "__main__":
    main()
