"""The sides of local frames (FEAT.67 P2.2 S3.4 step B, the S3.4 plan's section 2): instances, hidden places, legends' homes and
spaces entered up or down draw like the world, only in another space (the user, 2026-11-08). Each frame's rooms (data/world/edges.json.gz
`frames`, bake/edges/frames.py, written by the edge bake) are a world of their own, one per storey, on flat ground: the floor of the
room whose rectangle holds a point (GroundHeight.room_floor(): the spaces' solve raising or sinking it), the lower floor beyond the rooms. The
land's own code composes and lays it (side_compose.compose(), side_pieces.run() and verify()), so a course in a frame is chosen, laid, closed
(T0), stood (T1) and kept out of ways (T3) exactly as on the land, and its seeds are the land's (seed_of(edge key, kind)).

Laid here (step B1): the closed and void sides whose every face is a course (FrameGeometry.wall_of() "-": a hedge, a wood's edge, rocks, a bank),
of rooms at their cell's full size. Step C1: the kit walls (caves, buildings, dressed stone) by the land's rule and code (side_kits.decide(), lay(),
lay_posts(), way_through()): each face's facts (KitFace.of(), the edge bake's `kit_a`/`kit_b`) give a cave's or a building's side its kit's walls
back to back, its corner posts and its looks, a way through it its doorway, gap or mouth (kit_door, kit_mouth) with the entrance row the room hangs
the leaf by; a stone side between open rooms is the low field wall (a course). Not laid: a city's interface (the land's pass lists it), a face with no facts (the room's kit builders keep the side), a kit wall standing in an exit's way.
Step D1: the ways through a frame's courses (an opening's or a door's enclosure run and frame, the land's side_frame.py, with its `entrances`
row: the room hangs only the leaf), but none under a way-in model standing in the frame (`frames[f].models`, FrameGeometry.models_of(): a cave
mouth or a hut inside an instance is its own frame, FIX.381); and a hand's plank door (`door_leaves` {side: "plank"}, FIX.133: the Farm House's
east door, 117467) in a way out of the frame, plank_pieces(): the plain wall of the kit's stone round the gap, keyed by the frame room's face
alone (face_key()), as the way's other face stands in another frame. Step D2b: a room up a tree's closed sides
(the letter ALOFT: its canopy, side_canopy.lay(), at its floor) and a palisaded settlement's ring (`frames[f].rings`, city_ring.plan_ring(): PalisadeRing
.inside()'s run, corners and gate, keyed ring_key()). Step S4c C1: a way out of the frame (its other face in another frame or the world) is laid on this
face alone (bake/side_pieces/side_portals.py, keyed face_key()), as a way of one face. FIX.417: each edge stands on the stretch its two rooms share (coarse_bodies.stretch_of()); the rest of a wider room's side
is its own wall or course (rests(), keyed rest_key()). Left to the room's own builders, unlisted: a tree room's ways. A room drawn smaller than its cell (a miniature realised into a frame) is laid on its own rectangle at its scale, as the world's (bake/side_pieces/side_small.py, FEAT.210 step 2). A frame's piece is in the frame's own coordinates (cell X's middle at 16 X), its z off
its storey's level (floor - storey * LEVEL_HEIGHT), its tile row [tx, ty, first, count, frame, storey] (encode()).
FIX.418: the flat ground knows the frame's water rooms and undrawn deathtraps (flat_ground(): a hole), so no piece stands in the water or over
the drop (T9, the footing), and a side with no floor either side (over_drop()), a bridge's edge over its river (over_river()), a rest of a room floored by a hand model (past_model()) or along a town's dike (over_dike()) is the drop's (DROP, the header's `held`): nothing is kept
on it, whatever the seeded laying did (drop_keys(), FIX.439).

    python3 -m bake.side_pieces.side_frames --map MAP [--edges FILE] [--out FILE]     the report over data/world (with --out, side_pieces.bin with frames)
"""
from __future__ import annotations

import copy
import json
import math
import os
import re
import struct
import sys
from collections import Counter, defaultdict
from itertools import pairwise

import numpy as np

from bake.inputs.spaces import off_storeys
from bake.inputs import gate_assembly, open_air, ring_course, town_hedge, town_ring
from bake.land import landform_field
from bake.ways import way_records
from bake.coarse_plan import plan_world as pw
from bake.shared import edge_way, grid, meet, side_key, wood_city
from bake.room_rules import aloft_tree, wall_kits
from bake.room_rules.side_records import split_way
from bake.side_pieces import side_city
from bake.side_pieces import side_open
from bake.room_rules.side_records.frame_rect import lattice_rect as rect_of
from bake.side_pieces import city_fillers
from bake.side_pieces import city_ring
from bake.side_plan import side_hand
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_small
from bake.side_pieces import side_stretches as stretches
from bake.side_plan.side_stand import FLOOR_AGREE
from bake.planes import building_size
from bake.side_pieces import hold_proofs
from bake.side_pieces import side_bodies as sb
from bake.side_pieces import crown_cells
from bake.side_pieces import side_canopy
from bake.side_pieces import foot_course
from bake.side_pieces import rock_sides
from bake.side_pieces import piece_footing
from bake.side_pieces import way_mouths

from bake.shared.grid import LEVEL_HEIGHT  # noqa: E402
from bake.side_pieces import battlements, closer_band, side_rim
from bake.side_pieces import support as on_land
SIDES = ("west", "north", "east", "south")
COURSE = "-"
RING = "r"
KIT = "k"
ALOFT = "a"
DROP = "drop"
GATE_TOWER = "gate_tower"
COURSE_WALL = "course_wall"
DIKE_SAMPLES = 32
LAID = (COURSE, ALOFT)
FULL = 0.999
PER = grid.FINE
MARGIN = 2
BORNE_SPREAD = 3
SPREAD = 2 * PER
DECK_PAST = 0.25
STOREY_SIDES = COURSE * 4
from bake.shared.gzip_io import gzip_writer
COURSE_KINDS = ("closed", "void")
WAY_KINDS = ("opening", "drawn")
KIT_WAY_KINDS = sk.WAY_KINDS
ROW = ("west", "south", "width", "height", "storey", "floor", "scale", "walls", "sky", "terrain", "water", "opens")
PLANK = "plank"
PLANK_WALL = (0.6, 4.4)
PLANK_GAP = 1.2
PLANK_OVER = 2.5


SURFACE_WATER = tuple(t for t in pw.WET_TERRAINS if t not in sb.UNDER_WATER)


def spread_floors(grid, steps):
    """`grid` with every empty point (NaN) within `steps` steps of a filled one filled: a step gives each empty point the lowest of its four
    neighbours before the step. Only the empty points beside the last step's are looked at."""
    pad = np.pad(grid, 1, constant_values=np.nan)
    flat, wide = pad.ravel(), pad.shape[1]
    empty = np.isnan(pad)
    empty[[0, -1], :] = empty[:, [0, -1]] = False
    filled = ~np.isnan(pad)
    beside = np.zeros(pad.shape, bool)
    beside[1:-1, 1:-1] = filled[:-2, 1:-1] | filled[2:, 1:-1] | filled[1:-1, :-2] | filled[1:-1, 2:]
    empty = empty.ravel()
    at = np.flatnonzero(beside.ravel() & empty)
    for _ in range(steps):
        if not len(at):
            break
        flat[at] = np.fmin.reduce([flat[at - wide], flat[at + wide], flat[at - 1], flat[at + 1]])
        empty[at] = False
        around = np.concatenate([at - wide, at + wide, at - 1, at + 1])
        at = np.unique(around[empty[around]])
    return pad[1:-1, 1:-1].copy()


def room_points(rect, px, py):
    return np.ix_((py >= rect[1]) & (py <= rect[3]), (px >= rect[0]) & (px <= rect[2]))


def flat_ground(rooms, deck=0, land=None, storey=0, over=frozenset(), under=()):
    """The storey's ground as side_pieces.Ground: each room's floor under its rectangle, spreading SPREAD points past it (the lower floor where
    two reach), beyond that the frame's own land (`land`, bake/side_pieces/frame_land.py's Land of a frame with storeys, FEAT.231: off storey `storey`'s
    level), the lowest floor where the frame has none. Rooms stacked in one cell (coarse_bodies.decks_of()): the floor of deck `deck`'s room wins under its
    rectangle, so that deck's walls stand on their own floor (FEAT.67 S3.4 C1b: 110120's walls over 119851 in Rivendell stood on the lower floor).
    Its `closed` (side_water.WATER, PIT; FIX.418) marks, under the room that wins there, a water room (SURFACE_WATER) and an undrawn deathtrap
    (death_kind.undrawn(): a hole with no floor, the falls among them): the map's facts, as the land's water sheet and chasms are, so T9 and the footing
    keep a frame's pieces dry and off the drop. `over`: rooms that lie over what is laid on this ground (side_grounds()): neither their floor nor
    their marks. A town's fosse (Land.dug_points()) is such a drop, under a bridge's room too, whose
    floor stays its deck: a house's wall beside the bridge stands level. The ground's `land` is that land alone, without the floors' spread: a
    town's hedge stands on it, a cellar's floor beside it notwithstanding. `under`: the rooms of the lower storeys (on_slope())."""
    from bake.side_pieces import side_pieces as sp
    from bake.side_pieces import side_water as sw
    xs = [r["rect"][0] for r in rooms.values()] + [r["rect"][2] for r in rooms.values()]
    ys = [r["rect"][1] for r in rooms.values()] + [r["rect"][3] for r in rooms.values()]
    west, east = int(math.floor(min(xs))) - MARGIN, int(math.ceil(max(xs))) + MARGIN
    south, north = int(math.floor(min(ys))) - MARGIN, int(math.ceil(max(ys))) + MARGIN
    wide, deep = east - west + 1, north - south + 1
    grid = np.full((deep * PER, wide * PER), np.nan)
    closed = np.zeros(grid.shape, np.uint8)
    low = min(r["floor"] for r in rooms.values())
    rooms = {rid: r for rid, r in rooms.items() if rid not in over}
    px = (west - 0.5) + (np.arange(wide * PER) + 0.5) / PER + 0.5
    py = (north + 0.5) - (np.arange(deep * PER) + 0.5) / PER + 0.5
    for rid in sorted(rooms, key=lambda r: (rooms[r].get("deck", 0) == deck, -rooms[r]["floor"])):
        x0, y0, x1, y1 = rooms[rid]["rect"]
        cols = (px >= x0) & (px <= x1)
        rows = (py >= y0) & (py <= y1)
        grid[np.ix_(rows, cols)] = rooms[rid]["floor"]
        closed[np.ix_(rows, cols)] = sw.PIT if rooms[rid].get("undrawn") else sw.WATER if rooms[rid].get("terrain") in SURFACE_WATER else 0
    beneath = grid.copy()
    if deck > 0:
        own = [rid for rid in sorted(rooms) if rooms[rid].get("deck", 0) == deck]
        for rid in sorted(own, key=lambda r: rooms[r]["floor"]):
            x0, y0, x1, y1 = rooms[rid]["rect"]
            cols = (px >= x0 - DECK_PAST) & (px <= x1 + DECK_PAST)
            rows = (py >= y0 - DECK_PAST) & (py <= y1 + DECK_PAST)
            grid[np.ix_(rows, cols)] = np.fmax(np.nan_to_num(grid[np.ix_(rows, cols)], nan=-np.inf), rooms[rid]["floor"])
        for rid in sorted(own, key=lambda r: -rooms[r]["floor"]):
            x0, y0, x1, y1 = rooms[rid]["rect"]
            grid[np.ix_((py >= y0) & (py <= y1), (px >= x0) & (px <= x1))] = rooms[rid]["floor"]
    spread = grid.copy()
    roomed = ~np.isnan(grid)
    level = np.zeros(grid.shape, bool)
    if land is not None and land.hillside is not None:
        level = on_slope(grid, rooms, deck, land, storey, px, py, west, north, under)
    lies = land.at_points(west, north, grid.shape) - storey * LEVEL_HEIGHT if land is not None else None
    wet = land.water_points(west, north, grid.shape) if land is not None else None
    course = land.course_points(west, north, grid.shape) if land is not None else np.zeros(grid.shape, bool)
    banked, beside = np.zeros(grid.shape, bool), np.zeros(grid.shape, bool)
    for rid in sorted(land.course_rooms().intersection(rooms) if land is not None else ()):
        at, floor = room_points(rooms[rid]["rect"], px, py), rooms[rid]["floor"]
        own = grid[at] == floor
        above = lies[at] - floor
        near = own & (above < LEVEL_HEIGHT / 2.0) & (course[at] | (above > -LEVEL_HEIGHT / 2.0))
        banked[at] |= near
        closed[at] = np.where(near, np.where(wet[at], sw.WATER, 0), closed[at])
        x0, y0, x1, y1 = rooms[rid]["rect"]
        beside[room_points((x0 - 1.0, y0 - 1.0, x1 + 1.0, y1 + 1.0), px, py)] = True
    grid = spread_floors(grid, SPREAD)
    if land is not None:
        bare = ~roomed & ~level & ~land.floor_points(west, north, grid.shape)
        open_bank = course & bare
        brink = beside & bare & (grid - lies > LEVEL_HEIGHT / 2.0)
        grid = np.where(banked | open_bank | brink, lies, grid)
        closed[(open_bank | brink) & wet] = sw.WATER
        grid = np.where(np.isnan(grid), lies, grid)
        dug = land.dug_points(west, north, grid.shape) & (grid >= lies)
        grid = np.where(dug & ~roomed, lies, grid)
        closed[dug] = sw.PIT
    grid = np.where(np.isnan(grid), low, grid)
    ground = sp.Ground(grid.astype(np.float32), west, north, wide, deep, PER)
    ground.closed = closed if closed.any() else None
    ground.beneath = beneath
    ground.level = level_floors(rooms, land, px, py)
    ground.covered = (grid == spread) & ~np.isnan(beneath) & (spread > beneath)
    ground.per_room = {rid: (room_points(r["rect"], px, py), r["floor"]) for rid, r in rooms.items()}
    ground.land_wet = wet
    ground.land = sp.Ground(lies.astype(np.float32), west, north, wide, deep, PER) if land is not None else ground
    return ground


def level_floors(rooms, land, px, py):
    from bake.inputs import hillside_spec
    hill = hillside_spec.Hillside(land.hillside) if land is not None and land.hillside is not None else None
    level, sloped = (np.zeros((len(py), len(px)), bool) for _ in range(2))
    for rid, room in rooms.items():
        x0, y0, x1, y1 = room["rect"]
        at = np.ix_((py >= y0) & (py <= y1), (px >= x0) & (px <= x1))
        (sloped if hill is not None and hill.holds(rid) else level)[at] = True
    return level & ~sloped


def floors_beside(ground, rids):
    """`ground` with `floors` (what side_kits.ground_sides() reads a wall's floors on, not a way's arch's): inside the rectangle of each of the side's own rooms `rids`,
    the higher floor its deck's walls stand on past their own rooms (flat_ground(), DECK_PAST) lowered to that room's own floor, so a room of a
    deck below reads its own floor there (FIX.1754: Moria 96979 east saw no drop and got no course under the higher room's wall), and never the
    floor of a hall under it. `ground` itself, the pieces' footing, is as it was."""
    floors = None
    for rid in rids:
        at, floor = ground.per_room.get(rid, (None, None))
        if at is not None and ground.covered[at].any():
            floors = ground.fine.copy() if floors is None else floors
            own = np.maximum(ground.beneath[at], floor)
            floors[at] = np.where(ground.covered[at], np.minimum(floors[at], own), floors[at])
    if floors is None:
        return ground
    out = copy.copy(ground)
    out.floors = copy.copy(ground)
    out.floors.fine = floors.astype(np.float32)
    return out


def side_grounds(rooms, deck=0, land=None, storey=0, support=None, borne=None, under=()):
    made, beside = {}, {}
    upper = {rid for rid, r in rooms.items() if any(r["floor"] > q["floor"] and pw.stacked(r, q) for q in rooms.values())}

    def on(over):
        if over not in made:
            ground = flat_ground(rooms, deck, land, storey, over, under)
            ground.under = under
            made[over] = (ground, None if support is None else on_land.lower(ground, support))
        return made[over]

    def over(key):
        own = [rooms[r] for r, _ in side_key.sides_of(key) if r in rooms]
        if not own:
            return frozenset()
        top = max(own, key=lambda r: r["floor"])
        return frozenset(rid for rid in upper if rooms[rid]["floor"] > top["floor"] and pw.storey_apart(top, rooms[rid]))

    ground, footing = on(frozenset())
    def of(key):
        if key not in beside:
            beside[key] = floors_beside(on(over(key))[0], [r for r, _ in side_key.sides_of(key)])
        return beside[key]

    ground.by_key = of
    if footing is not None:
        borne = borne or {}
        footing.by_key = lambda key: on_land.carried(on(over(key))[1], on(over(key))[0], borne[key]) if key in borne else on(over(key))[1]
    return ground, footing


def slope_of(land, storey):
    """(the town's hillside, the storey the floors on it are measured from) for walk_line.floor_at(); None where the frame's land has none."""
    from bake.inputs import hillside_spec
    return (hillside_spec.Hillside(land.hillside), storey) if land is not None and land.hillside is not None else None


def on_slope(grid, rooms, deck, land, storey, px, py, west, north, under=()):
    """The rooms of a town's hillside (Land.hillside) on their own sloping floors, and the open ground of the slope as it lies, in place. Beside a floor
    that stands on a room of a lower storey (`under`, piece_footing.rooms_under()) the slope a storey or more down is that lower room's ground: the
    floor reaches BORNE_SPREAD points past its edge there, so the wall over the lower room stands level (MAPEDIT.1808). A point nearer to a floor of
    this storey with no room under it is that floor's ground and keeps the slope: a lane beside the house has no bank to hold."""
    from bake.inputs import hillside_spec
    from bake.side_pieces import frame_hill
    hill = hillside_spec.Hillside(land.hillside)
    for rid in sorted((r for r in rooms if hill.holds(r)), key=lambda r: (rooms[r].get("deck", 0) == deck, -rooms[r]["floor"])):
        x0, y0, x1, y1 = rooms[rid]["rect"]
        cols, rows = (px >= x0) & (px <= x1), (py >= y0) & (py <= y1)
        grid[np.ix_(rows, cols)] = frame_hill.floors(hill, rid, px[cols], py[rows]) - storey * LEVEL_HEIGHT
    lies = land.at_points(west, north, grid.shape) - storey * LEVEL_HEIGHT
    bare = np.isnan(grid) & land.slope_points(west, north, grid.shape)
    borne = np.where(np.isnan(grid), np.nan, -np.inf)
    for x0, y0, x1, y1, *_ in under:
        at = np.ix_((py >= y0) & (py <= y1), (px >= x0) & (px <= x1))
        borne[at] = grid[at]
    borne = spread_floors(borne, BORNE_SPREAD)
    level = bare & (borne - lies >= LEVEL_HEIGHT)
    grid[bare] = np.where(level, borne, lies)[bare]
    return level


def letters(frame_rooms, rid):
    row = frame_rooms.get(rid)
    return row[7] if row is not None and len(row) > 7 else ""


def row_sky(frame_rooms, rid):
    row = frame_rooms.get(rid)
    return row[ROW.index("sky")] if row is not None and len(row) > ROW.index("sky") else ""


def course_edge(e, frame_rooms, here):
    """Whether closed or void edge `e` is a course of this storey's rooms: every face is a room of `here` and its side's letter is COURSE or ALOFT
    (a room up a tree: side_compose makes the side its canopy, side_canopy.lay() at the platform, the room's floor in the frame)."""
    if e.get("kind") not in COURSE_KINDS or e.get("dir_a") not in pw.SIDES or e.get("through"):
        return False
    for room, side in faces(e):
        if not room:
            continue
        if room not in here or side not in SIDES:
            return False
        if letters(frame_rooms, room)[SIDES.index(side)] not in LAID and not kit_less(e, frame_rooms, room, side):
            return False
    return bool(e.get("a"))


def kit_less(e, frame_rooms, room, side):
    """Whether the wall letter KIT of room `room`'s side `side` of edge `e` has no kit behind it (B5, one rule: every side is answered once): the
    letter says "the room's kit walls it" (FrameGeometry.wall_of()) but the edge bake wrote no kit facts for the face (KitFace.of(): a den's or a
    perch's room, a stump, a flet, a hollow trunk, FIX.664 / ADR 0144, is the land's own ground, no house). Nothing else would draw the side, so
    it is the land's course, as the rooms whose letter says so."""
    if letters(frame_rooms, room)[SIDES.index(side)] != KIT:
        return False
    face = "kit_a" if e.get("a") == room and e.get("dir_a") == side else "kit_b"
    return not e.get(face)


def faces(e):
    return ((e.get("a"), e.get("dir_a")), (e.get("b"), e.get("dir_b") or sc.opposite(e.get("dir_a") or "")))


def kit_edge(world, e):
    """How kit edge `e` of a storey world is laid (side_kits.decide(), the land's rule, S3.4 C1): 'lay' the kit's walls (a closed side, or a way
    through one: its doorway, gap or mouth), 'field' a stone side between open rooms (the low field wall: a course), 'client' a face its room's
    builders keep (a face with no facts, a room of another storey or smaller than its cell), None where no face has kit facts."""
    if e.get("dir_a") not in pw.SIDES or e.get("through") and e.get("kind") in COURSE_KINDS:
        return None
    if e.get("kind") in COURSE_KINDS or e.get("doorway") and e.get("kind") in KIT_WAY_KINDS:
        return sk.decide(world, e)
    return None


def way_edge(e, here, how=None):
    """Whether `e` is a way among the storey's rooms `here` the frame may frame: an opening or a drawn way, or an open way framed all the same
    (side_compose.open_framed(): through a low field wall, `how` 'field', or a through-way across a face's course, S4c C2)."""
    framed = e.get("kind") in WAY_KINDS or sc.open_framed(e, how)
    return framed and e.get("a") in here and (not e.get("b") or e["b"] in here)


def course_way(e, frame_rooms, here):
    """Whether way `e` (an opening or a drawn way) crosses a course of this storey's rooms: both faces rooms of `here` whose sides' letter is COURSE
    (a ring's or a tree room's way is D2's): the land's code frames it and its `entrances` row places the leaf (step D1). A way out of the frame
    (one face, side_portals.py) is framed through open ground too, as the land frames its own face (S4c C1). A through-way (EdgeWays R2) is
    framed where a face's closure is a course (sc.coursed(): a named door, gap or ford through a hedge or a rock line keeps that course with its gap,
    as on the land, S4c C3); one through open ground on both faces stays open floor."""
    if not way_edge(e, here) or e.get("dir_a") not in pw.SIDES or e.get("through") and not e.get("across") and not sc.open_framed(e) and not sc.coursed(e):
        return False
    return all(not room or (side in SIDES and letters(frame_rooms, room)[SIDES.index(side)] == COURSE) for room, side in faces(e))


def field_way(e, here):
    """Whether way `e` (an opening or a drawn way) crosses a stone side between two open rooms of this storey (side_kits.decide() 'field': the low
    field wall, a course here as on the land, Q2): framed by the land's code as any way through a course, its gate in the course (S4b B11); a way
    out of the frame on its one face too (side_portals.py, S4c C1)."""
    return way_edge(e, here, "field") and bool(e.get("b") or e.get("across")) and e.get("dir_a") in pw.SIDES \
        and not (e.get("through") and not e.get("across") and e.get("kind") != "open" and not sc.coursed(e))


def face_key(room, side):
    """The key of one face's own pieces ("room:dir|"): a way whose other face stands in another frame (or the world's) has its two faces drawn in two
    places, so the frame's face is keyed alone (SidePieces.key_of() finds it before the edge's key)."""
    return "%s:%s|" % (room, side)


def plank_face(e, here):
    """The face (room, side) of way `e` in this storey whose leaf a hand states a plank (the edge bake's door `leaf_said`, FIX.133), its other face
    out of the frame (a way in from the world: the Farm House's foyer, 117467 east), and the face a kit's wall (its kit facts); else None."""
    door = e.get("door") or {}
    if e.get("kind") not in WAY_KINDS or door.get("leaf_said") != PLANK or door.get("secret"):
        return None
    for (room, side), kit in zip(faces(e), ("kit_a", "kit_b")):
        other = e.get("b") if kit == "kit_a" else e.get("a")
        if room in here and side in SIDES and other not in here and e.get(kit):
            return room, side, e[kit]
    return None


def plank_look(e):
    """The header row's look of a plank door's wall (FEAT.217, side_frame.header_look()): frame flush, the edge bake's leaf of way `e`'s door
    (DoorLook; a plank where it says none) filling the gap the plain wall leaves (2 PLANK_GAP wide, PLANK_OVER high)."""
    door = e.get("door") or {}
    leaf = str(door.get("leaf") or "none")
    leaf, material = (leaf, str(door.get("material") or "timber")) if leaf != "none" else (PLANK, "timber")
    return {"frame": "flush", "leaf": leaf, "material": material, "opening": [round(2.0 * PLANK_GAP, 3), round(PLANK_OVER, 3)]}


def plank_pieces(world, room, side, facts, key):
    """A plank door's wall (FIX.133, the user 2026-10-11: "an ordinary farmhouse door, set flush in the wall"): plain boxes of the kit's stone
    (the family's wall file drawn as a box, "kit:<file>:box": SideKitDraw), PLANK_WALL deep and high, either side of the gap and over its head, on
    the room's floor; the gap is the leaf's (the room hangs it: RoomDoors, a slab of the wall for a door the words call plank). Role kit_plain:
    no kit module, so the room's door path is the plain wall's, not a kit arch's. With them the stretch they stand on (line_span())."""
    from bake.side_pieces import side_pieces as sp
    r = world["rooms"][room]
    p, q = pw.corners_of(r, side)
    p, q = min(p, q), max(p, q)
    g = sp.Geo(key, sp.plan_to_world(p), sp.plan_to_world(q), pw.SIDES[side], -PLANK_WALL[0] / 2.0, PLANK_WALL[0] / 2.0, sc.run_course(key, 1, 1.0))
    rec = sk.record(world, {"key": key, "a": room, "kit_a": facts})
    mesh = sk.mesh_name(sk.file_of(sk.WALL, rec["faces"]["a"], key, "a", 0)) + ":box"
    look = sk.look_of([str(facts.get("palette") or ""), facts.get("saturation", -1.0), "", list(facts.get("tint") or [1.0, 1.0, 1.0])])
    yaw, floor, mid = math.atan2(g.nx, -g.ny), float(r["floor"]), g.L / 2.0
    out = []
    for lo, hi, foot, tall in ((0.0, mid - PLANK_GAP, 0.0, PLANK_WALL[1]), (mid + PLANK_GAP, g.L, 0.0, PLANK_WALL[1]),
                               (mid - PLANK_GAP, mid + PLANK_GAP, PLANK_OVER, PLANK_WALL[1] - PLANK_OVER)):
        out.append(sk.piece(sp, g, mesh, sk.PLAIN, (lo + hi) / 2.0, 0.0, hi - lo, tall, yaw, look, 1, floor + foot, foot > 0.0, PLANK_WALL[0]))
    return out, sp.line_span(g, 1.0)


def storey_decks(base, frame_rooms, rids):
    """The decks of one storey of a frame (coarse_bodies.decks_of(): rooms stacked in one cell a wall's height apart), lowest first."""
    return sorted({r["deck"] for r in pw.decks_of(storey_rooms(base, frame_rooms, rids)).values()}) or [0]


def storey_world(base, frame_rooms, rids, models=(), stands=None):
    """The world of one storey of a frame: its rooms with their rectangle, floor and the map's facts (terrain, words, region), a room drawn smaller
    than its cell with its `scale` (world["scales"]: its sides on its own rectangle at its scale, bake/side_pieces/side_small.py, FEAT.210 step 2); `models`
    the faces ("room:dir") the frame's way-in models stand on (side_bodies.model_of()); `aloft` its rooms up a tree (the export's letter ALOFT, the one
    canopy rule RoomFacts.canopy_of(): side_canopy.platform_of())."""
    rooms = storey_rooms(base, frame_rooms, rids)
    world = pw.make_world(rooms, filler=base["filler"], regions=base["biomes"])
    world.update(hill=set(base.get("hill") or ()) & set(rooms), plates={}, landforms={}, town_cells=set(),
                 scales={rid: r["scale"] for rid, r in rooms.items() if "scale" in r},
                 aloft={rid for rid in rooms if ALOFT in letters(frame_rooms, rid)}, models=frozenset(models), framed=True,
                 over={r: k for r, k in (base.get("over") or {}).items() if r in rooms},
                 buildings=base.get("buildings") or {},
                 model_paths=base.get("model_paths") or {},
                 model_off=base.get("model_off") or frozenset(),
                 shells=base.get("shells") or {},
                 way_sides=base.get("way_sides") or {}, span_sides=base.get("span_sides") or {},
                 gem_walls=base.get("gem_walls") or {},
                 ring_courses=base.get("ring_courses") or {},
                 gate_assemblies=base.get("gate_assemblies"),
                 town_hedges=base.get("town_hedges") or {},
                 legend_homes=base.get("legend_homes") or {},
                 roof_walks=base.get("roof_walks") or (),
                 street_plots=base.get("street_plots") or (), camp_symbols=base.get("camp_symbols") or {},
                 open_world=bool(base.get("open_world")),
                 roofs=frozenset(rid for rid in rooms if row_sky(frame_rooms, rid) not in ("", "open")),
                 underground=frozenset(rid for rid in rooms if row_sky(frame_rooms, rid) == "underground"))
    if base.get("city_rooms") is None:
        base["city_rooms"] = frozenset(side_city.city_rooms(base))
    world["placed"] = base.get("placed") or {}
    world["city_rooms"] = base["city_rooms"]
    world["hand_sides"] = base.get("hand_sides") or {}
    world["hand_open"] = base.get("hand_open") or frozenset()
    world["hand_parapets"] = base.get("hand_parapets") or frozenset()
    world["places"] = base.get("places") or {}
    world["sea_cliffs"] = base.get("sea_cliffs") or set()
    world["frame_rows"], world["frame_facts"], world["stands_before"] = frame_rooms, base["rooms"], stands or {}
    return world


def storey_rooms(base, frame_rooms, rids):
    """The rooms `rids` of one storey of a frame, each where its row draws it (rect_of()) on its floor; a room drawn smaller than its cell (a
    miniature realised into the frame, FEAT.210 step 2) with its `scale` (the row's, coarse_bodies.drawn_at()'s rule)."""
    rooms = {}
    for rid in rids:
        row, fact = frame_rooms[rid], base["rooms"].get(rid)
        if fact is None:
            continue
        rect = rect_of(row)
        rooms[rid] = {k: v for k, v in fact.items() if k != "scale"}
        rooms[rid].update(x=int(math.floor((rect[0] + rect[2]) / 2.0)), y=int(math.floor((rect[1] + rect[3]) / 2.0)), z=0, floor=float(row[5]), rect=rect)
        if min(float(row[2]), float(row[3]), float(row[6])) < FULL:
            rooms[rid]["scale"] = min(float(row[6]), 1.0)
    return rooms


REST_LEAST = 0.01


def uncovered(low, high, spans):
    """The stretches of `low` to `high` that no span (low, high) of `spans` reaches, longer than REST_LEAST."""
    at, left = low, []
    for lo, hi in sorted((max(lo, low), min(hi, high)) for lo, hi in spans if min(hi, high) - max(lo, low) > 1e-6):
        if lo - at > REST_LEAST:
            left.append((at, lo))
        at = max(at, hi)
    if high - at > REST_LEAST:
        left.append((at, high))
    return left


def keep_own_inside(rest):
    """A built wall back to back with a cave's rock is the inner surface of the room that built it, as on an edge the two share (kit_face.one_wall()):
    the edge step gave each its wall on an edge of its own, so neither knows of the other until the stretch joins them."""
    rock = {to: rest["kit_" + to].get("family") == "natural" for to in "ab" if rest.get("kit_" + to)}
    if sorted(rock.values()) == [False, True]:
        built = "a" if rock["b"] else "b"
        if rest["kit_" + built].get("built"):
            rest["kit_" + built] = dict(rest["kit_" + built], inner=True)


def both_kits(edge, f):
    return edge.get("kit_" + f) or {}, edge.get("kit_" + ("b" if f == "a" else "a")) or edge.get("kit_across") or {}


def wears_the_houses_wall(edge, f, held, town=None):
    face, across = both_kits(edge, f)
    house = face.get("of") or (not town and face.get("fronts"))
    return bool(across.get("roofed")) and not face.get("roofed") and bool(house) and house not in held


def carries(edge, k):
    return sorted(corner[1 - k] for corner in edge.get("carries") or ())


def cut_at(low, high, ends):
    at = [low, *sorted(end for end in ends if low + REST_LEAST < end < high - REST_LEAST), high]
    return list(pairwise(at))


def past_an_open_neighbour(edge, f):
    face, across = both_kits(edge, f)
    alone = (edge.get("runs_" + f) or {}).get("") or {}
    street = (alone.get("side") or {}).get("place") == "town" and not face.get("roofed")
    return alone.get("still") if street and face.get("inner") and across and not across.get("roofed") else None


def stated_open(faces_left):
    """The closures of the stretch of `faces_left` (rest_edge()) where a face says why it is open (`open_by`: the waterfront, the sea), {} where none
    does. A side's edge states each stretch apart: `runs_a` / `runs_b` by the room across, "" where nobody stands there."""
    out = {}
    for i, (to, (room, side, face)) in enumerate(zip("ab", faces_left, strict=False)):
        f = "a" if face.get("a") == room and face.get("dir_a") == side else "b"
        across = faces_left[1 - i][0] if len(faces_left) > 1 else ""
        run = (face.get("runs_" + f) or {}).get(across) or {}
        out["closure_" + to] = run.get("still") or run.get("way") or face.get("closure_" + f) or {}
    return out if any(closure.get("open_by") for closure in out.values()) else {}


ONE_PLACE = "one place"
NAMED_SQUARE = re.compile(r"\b(?!The )((?:[A-Z][\w'-]* )+Square)\b")
QUAY = re.compile(r"\bQuay\b")
QUAY_IN_SIGHT = re.compile(r"\bsee\b[^.]*\bquay\b")


def named_square(room):
    said = NAMED_SQUARE.search(room.get("name") or "")
    return said.group(1) if said else ""


def one_open_place(one, other):
    """Whether rooms `one` and `other` are parts of one open paved place: of one named square, or a quay and a street whose words see the quay."""
    square = named_square(one)
    if square:
        return square == named_square(other)
    return any(QUAY.search(quay.get("name") or "") and QUAY_IN_SIGHT.search(street.get("text") or "") for quay, street in ((one, other), (other, one)))


def rest_edge(key, line, low, high, faces_left, town=None, here=None):
    """The closed edge `key` along `low` to `high` of line (axis, place), with the facts of each (room, side, its edge) of `faces_left` as its
    faces a and b. An open room's face that is the front of the house it shares its edge with ends with that house (MAPEDIT.1641);
    its people stay (`culture_a`, `culture_b`), by which side_compose.low_town_walls() knows whose low wall stands there, and so does the
    railing a hand set on the side, on a rest of that room alone. Where no face has a kit, each wears the `town`'s own wall (town_face(),
    MAPEDIT.1809), but a stretch the edge bake states open (stated_open()) or one open place shares stays open."""
    (k, place), rest = line, {"key": key, "kind": "closed", "kind_by": "the room's own wall past its ways (FIX.417)"}
    rest["stretch"] = [[low, place], [high, place]] if k == 1 else [[place, low], [place, high]]
    for to, (room, side, face) in zip("ab", faces_left, strict=False):
        f = "a" if face.get("a") == room and face.get("dir_a") == side else "b"
        rest.update({to: room, "dir_" + to: side})
        names = ("kit", "closure", "outdoors")
        alone = past_an_open_neighbour(face, f) if len(faces_left) == 1 else None
        borne = carries(face, k)
        under = bool(borne) and borne[0] - REST_LEAST <= low and high <= borne[1] + REST_LEAST
        if under:
            rest["bears"] = True
        if alone or (not under and wears_the_houses_wall(face, f, [room for room, _, _ in faces_left], town)):
            names = ("closure", "outdoors")
            if face.get("front_door") or face["kit_" + f].get("fronts"):
                rest["beside_front"] = True
            if (face.get("kit_" + f) or {}).get("culture"):
                rest["culture_" + to] = face["kit_" + f]["culture"]
            rail = (face.get("kit_" + f) or {}).get("hand_rail")
            if rail and len(faces_left) == 1:  # beside another room, one face's facts alone would lay nothing (side_kits.decide())
                rest["kit_" + to] = {"cause": "stone", "family": "worked", **{k: v for k, v in face["kit_" + f].items() if k == "culture"}, **rail}
        for name in names:
            if face.get(name + "_" + f) is not None:
                rest[name + "_" + to] = alone if alone and name == "closure" else face[name + "_" + f]
    rooms = [(here or {}).get(room) or {} for room, _, _ in faces_left]
    bare = not (rest.get("kit_a") or rest.get("kit_b"))
    if bare and len(rooms) > 1 and one_open_place(*rooms):
        rest.update({"closure_" + f: {"kind": "none", "open_by": ONE_PLACE} for f in "ab"})
    elif town and bare and not any(sc.named_front(room) for room in rooms):
        plain, low = town["face"], town["low"].get(key)
        said = stated_open(faces_left)
        rest.update(said or {"kit_" + f: dict(plain, low=low) if low else dict(plain) for f, _ in zip("ab", faces_left, strict=False)})
    keep_own_inside(rest)
    kit = rest.get("kit_a") or rest.get("kit_b")
    if kit:
        name = kit.get("face_kit")
        rest["side_kit"] = wall_kits.outside_kit(name) if name and not (rest.get("kit_a") and rest.get("kit_b")) else name
    return rest


def return_face(mine, rid, side, edge):
    """Where the opening has no face, dress only its closed remainder in the room's own solid kit.
    Keep a named face and never carry a neighbouring room's kit, crest or artwork around the corner."""
    face = "kit_a" if edge.get("a") == rid and edge.get("dir_a") == side else "kit_b"
    if edge.get(face) or edge.get("kind") != "open":
        return edge
    for direction in SIDES:
        for _, _, other in mine.get((rid, direction), ()):
            if other.get("kind") not in COURSE_KINDS:
                continue
            source = other.get("kit_a" if other.get("a") == rid else "kit_b") or {}
            name = source.get("face_kit", "")
            if not name or not wall_kits.row(name).get("return_walls") or source.get("look"):
                continue
            return {**edge, face: plain_face(source)}
    return edge


PLAIN_FIELDS = ("kit", "face_kit", "family", "built", "cause", "roofed", "tint", "palette", "saturation", "culture")


def plain_face(source):
    return {k: source[k] for k in PLAIN_FIELDS if k in source}


def roofed_way(world, e, edges):
    """Way `e` past a border of the frame, cut in the built wall of its roofed room as that room's other open way is, where it has no kit."""
    room = e.get("a")
    if e.get("way_kind") != "portal" or not e.get("across") or room not in world["roofs"] or any(e.get(k) for k in ("kit_a", "kit_across", "door", "doorway")):
        return e
    for other in edges:
        for face in ("kit_a", "kit_b"):
            worn, doorway = other.get(face) or {}, other.get("doorway") or {}
            if other.get(face[-1]) == room and worn.get("roofed") and worn.get("built") and doorway.get("opening") and not other.get("door"):
                return dict(e, doorway=doorway, side_kit=doorway.get("kit"), kit_a=plain_face(worn))
    return e


def town_face(place, edges):
    """{"face", "low"}: the plain wall a town closes its streets with where no room's kit does (wall_kits.json `returns`: the place's kit), in the
    colours most of that kit's own walls on this storey wear, and its parapets' heights by side key; None where the place names no kit or has
    no such wall (MAPEDIT.1809)."""
    said = wall_kits.return_row([place])
    kit = said.get("kit")
    worn = [plain_face(e[f]) for e in edges if e.get("kind") in COURSE_KINDS for f in ("kit_a", "kit_b") if kit and (e.get(f) or {}).get("face_kit") == kit]
    plain = [f for f in worn if not f.get("roofed")]
    if not plain:
        return None
    count = Counter(json.dumps(f, sort_keys=True) for f in plain)
    return {"face": json.loads(min(count, key=lambda f: (-count[f], f))), "low": said.get("low", {})}


def rests(here, rects, edges, deck=0, city=frozenset(), town=None):
    """The closed edges of a storey's rooms' own walls past their ways (FIX.417): a room wider than a cell met by fewer rooms across than its side is
    long has an edge per room across, each on the stretch the two share (coarse_bodies.stretch_of()), and the rest of the side, where no edge stands,
    is the room's own wall or course by its side's letter, as a side with no way (a closed edge with no room across): one edge per stretch left,
    keyed rest_key(), with the room's face facts (kit, closure) and its `stretch`. A stretch two rooms leave over face to face is one closed edge of
    both (shared_rest_key()), so whoever lays an edge lays it once: the kit's wall where a face has one, back to back where both have, else one
    course. Stretches are read on `here`'s rooms, as the laying reads them;
    `rects` the storey's rooms' rectangles (a side met by a room of another deck has no rest: that room's own); `edges` the edges
    of `here`'s rooms; none on a side whose edge is a city's (`city`). The stretches of one line are the edges on it whichever room's they are (a room across with no way here has its own)."""
    geo = {rid: dict({"rect": r}, **({"scale": here[rid]["scale"]} if "scale" in here[rid] else {})) for rid, r in rects.items() if rid in here}
    laid = [(e, st) for e in edges if e.get("dir_a") in pw.SIDES and (st := pw.stretch_of(geo, e)) is not None]
    line = [grid.line_of_each([r["rect"][i] for r in geo.values() for i in (k, k + 2)] + [st[0][k] for _, st in laid]) for k in (0, 1)]
    lines, mine = defaultdict(list), defaultdict(list)
    for e, st in laid:
        (p, q), k = st, 1 if e["dir_a"] in ("north", "south") else 0
        lines[(k, line[k][p[k]])].append((p[1 - k], q[1 - k], edge_deck(here, e), e))
        for room, side in faces(e):
            if room in geo and side in pw.SIDES:
                r, t = sorted(pw.corners_of(geo[room], side))
                on = meet.on_one_line(r[k], p[k]) and side in (("north", "south") if k == 1 else ("east", "west")) \
                    and min(q[1 - k], t[1 - k]) - max(p[1 - k], r[1 - k]) > meet.MEET_WITHIN
                mine[(room, side)].append((p[1 - k], q[1 - k], e) if on else (r[1 - k], t[1 - k], e))
    bare = defaultdict(list)
    for rid in sorted(here):
        if here[rid].get("deck", 0) != deck or rid not in geo:
            continue
        for side in SIDES:
            p, q = sorted(pw.corners_of(geo[rid], side))
            k = 1 if side in ("north", "south") else 0
            own = mine.get((rid, side)) or []
            if not own or any(x[2]["key"] in city for x in own):
                continue
            if any(o not in here for x in own for o in (x[2].get("a"), x[2].get("b")) if o in rects):
                continue
            spans = [(lo, hi) for lo, hi, _ in own] + [(lo, hi) for lo, hi, d, o in lines.get((k, line[k][p[k]]), ()) if d == deck and not under(here, rid, o)]
            ends = [end for x in own for end in carries(x[2], k)]
            for lo, hi in (part for left in uncovered(p[1 - k], q[1 - k], spans) for part in cut_at(*left, ends)):
                bare[(k, line[k][p[k]])].append((lo, hi, (rid, side, return_face(mine, rid, side, own[0][2])), p[k]))
    out = []
    for (k, _), left in bare.items():
        cover, count = defaultdict(list), defaultdict(int)
        for lo, hi, face, place in left:
            for low, high, across, _ in left:
                if face[1] in ("north", "east") and across[1] == sc.opposite(face[1]) and min(hi, high) - max(lo, low) > REST_LEAST:
                    both = (max(lo, low), min(hi, high))
                    pair = sorted((face, across), key=lambda f: f[0])
                    out.append(rest_edge(side_key.shared_rest_key(*pair[0][:2], *pair[1][:2]), (k, place), *both, pair, town, here))
                    cover[face[:2]].append(both)
                    cover[across[:2]].append(both)
        for lo, hi, face, place in left:
            for low, high in uncovered(lo, hi, cover[face[:2]]):
                out.append(rest_edge(side_key.rest_key(*face[:2], count[face[:2]]), (k, place), low, high, [face], town, here))
                count[face[:2]] += 1
    return sorted(out, key=lambda e: (e["a"], SIDES.index(e["dir_a"]), e["stretch"]))


def over_drop(here, e):
    """Whether every face of edge `e` is an undrawn deathtrap of the storey's rooms `here` (a hole, flat_ground()'s PIT) or nobody, one at least a
    deathtrap: no floor either side of the line, nothing for a piece to stand on or to close (FIX.418)."""
    rooms = [room for room, _ in faces(e) if room]
    return bool(rooms) and all(room in here and here[room].get("undrawn") for room in rooms)


def over_river(here, e):
    """Whether edge `e` is the open side, nobody across, of a room in the open air that stands whole over a water room of its storey, its floor
    more than half a storey above that water: a bridge's edge. Its deck is the bridge's own and past it is the drop to the river, so nothing
    is composed there (8035 Gracefully Arched Bridge, "without rail or kerb", over 7988)."""
    rooms = [room for room, _ in faces(e) if room]
    if len(rooms) != 1 or rooms[0] not in here:
        return False
    deck = here[rooms[0]]
    if not hold_proofs.open_air(deck.get("terrain"), deck.get("sky")) or deck.get("terrain") in sc.WATER_GROUND:
        return False
    west, south, east, north = deck["rect"]
    for rid, room in here.items():
        if rid == rooms[0] or room.get("terrain") not in sc.WATER_GROUND or float(deck["floor"]) - float(room["floor"]) <= LEVEL_HEIGHT / 2.0:
            continue
        x0, y0, x1, y1 = room["rect"]
        if x0 <= west + 0.01 and y0 <= south + 0.01 and x1 >= east - 0.01 and y1 >= north - 0.01:
            return True
    return False


def past_model(here, e):
    """Whether edge `e` is a rest (rests(): nobody across) whose every face is a room that has a hand model for a floor (side_city.model_floors()):
    the model ends where it ends and no ground lies past it, so nothing carries a piece there."""
    rooms = [room for room, _ in faces(e) if room]
    return side_key.is_rest(e["key"]) and bool(rooms) and all(room in here and here[room].get("model_floor") for room in rooms)


def over_dike(here, e, land):
    """Whether a town's dike (Land.dug) runs under half or more of edge `e`'s line: the dike is the edge there, and what is left of a course
    beside it would stand alone and close nothing."""
    if land is None or land.dug is None:
        return False
    line = pw.stretch_of(here, e)
    if line is None:
        return False
    (x0, y0), (x1, y1) = line
    along = (np.arange(DIKE_SAMPLES) + 0.5) / DIKE_SAMPLES
    cols = np.floor((x0 + (x1 - x0) * along - land.west) * PER).astype(int)
    rows = np.floor((land.north + 1 - y0 - (y1 - y0) * along) * PER).astype(int)
    inside = (rows >= 0) & (rows < land.dug.shape[0]) & (cols >= 0) & (cols < land.dug.shape[1])
    return bool((land.dug[rows[inside], cols[inside]] > 0.0).sum() >= DIKE_SAMPLES / 2)


def state_tower(result, key, edge):
    if not edge_way.is_way(edge):
        result["held"].setdefault(key, GATE_TOWER)
        result.setdefault("open_by", {})[key] = GATE_TOWER


def drop_keys(course, sides, edge_of, here, listed=frozenset(), held=None, land=None):
    from bake.side_pieces import side_pieces as sp
    held = held or {}
    out = set()
    for key in course:
        rec = sides.get(key) or {}
        if "blocker" in rec and rec["blocker"] != sk.KIT and not rec.get("plate") and key not in listed and held.get(key) not in ("model", sp.HOUSE_HELD) and key in edge_of \
                and (over_drop(here, edge_of[key]) or over_river(here, edge_of[key]) or past_model(here, edge_of[key])
                     or over_dike(here, edge_of[key], land)):
            out.add(key)
    return out


def on_walked_roof(key, here, roofs):
    rooms = [room for room in side_key.rooms_of(key) if room in here]
    return bool(rooms) and all(room in roofs for room in rooms)


def under(here, rid, e):
    """Whether edge `e` on the line of a side of `rid` is another room's wall alone (no room across: a face the table paired with nobody) whose floor
    lies more than half a storey under rid's: its wall stands on its own floor and tops out under rid's, so rid's side is open there and lays its
    own rest (MAPEDIT.985, Moria 38203: its north lay along 37393's lone south 4 units lower, "the wall to the north is missing, it dropped down")."""
    other = e.get("a")
    return not e.get("b") and other != rid and other in here and rid in here and \
        float(here[rid].get("floor", 0.0)) - float(here[other].get("floor", 0.0)) > LEVEL_HEIGHT / 2.0


def edge_deck(here, e):
    """The deck of edge `e`'s side among a storey's rooms `here` (coarse_bodies.level_of(): the higher deck of its faces in the storey)."""
    return max((here[r].get("deck", 0) for r, _ in faces(e) if r in here), default=0)


def way_left(e, frame_rooms):
    """The held reason of a way the storey chose and frames nothing for (the file's header row, held_rows()): `ring` or `aloft` where a face's
    letter is the ring's or a tree room's (their own pieces stand there), else `open` (a through-way or a ford over open ground: open floor)."""
    for room, side in faces(e):
        if room and side in SIDES and room in frame_rooms:
            row = letters(frame_rooms, room)
            letter = row[SIDES.index(side)] if len(row) > SIDES.index(side) else ""
            if letter == RING:
                return RING_HELD
            if letter == ALOFT:
                return "aloft"
    return OPEN_HELD


def seat_way(world, e, frame_rooms):
    """FIX.907 (Fable's seat: "the seat's side always closes"): whether way `e` of this storey is a way with a leaf (side_pieces.leaf_way())
    this pass lays, its course either side of the window and its frame, as any way through a course. The pass that holds a face's room lays
    that face (side_portals.split(): a way on an instance's border is a way of its face, laid in its frame); the land pass lays no room of a
    frame, so a leaf way the storey left open (its letter KIT with no kit facts, ALOFT, a rest's) had its seat laid by nobody. A ring's way is
    the ring's gate (city_ring.plan_ring())."""
    from bake.side_pieces import side_pieces as sp
    return sp.leaf_way(world, e) and way_left(e, frame_rooms) != RING_HELD


def hill_front(here, e):
    portal = e.get("portal") or {}
    if "hill_flank" not in portal or portal.get("face") != "a" or not e.get("across"):
        return e
    p, q = pw.corners_of(here[e["a"]], e["dir_a"])
    return dict(e, stretch=[[a + t * (b - a) for a, b in zip(p, q, strict=True)] for t in portal["hill_flank"]])


def lower_doorways(base, rows, edges_of, storey):
    from bake.side_pieces import side_pieces as sp
    floors = defaultdict(list)
    for rid in sorted(r for r in rows if int(rows[r][4]) < storey):
        floors[int(rows[rid][4])].append(rid)
    out = []
    for low, rids in sorted(floors.items()):
        here = storey_rooms(base, rows, rids)
        scales = {rid: r["scale"] for rid, r in here.items() if "scale" in r}
        for rid in sorted(here):
            sill = float(rows[rid][5]) + (low - storey) * LEVEL_HEIGHT
            for e in map(sc.void_way, edges_of.get(rid, ())):
                opening = (e.get("doorway") or {}).get("opening")
                if not opening or e.get("kind") not in KIT_WAY_KINDS:
                    continue
                if e["a"] not in here:
                    e = dict(e, a=rid, b=e["a"], dir_a=e.get("dir_b") or sc.opposite(e.get("dir_a") or ""))
                e = hill_front(here, e)
                g = sp.geo_of({"rooms": here}, e, {}, {})
                if g is None:
                    continue
                scale = side_small.scale_of({"scales": scales}, e)
                way = sp.exit_way(g, g.L / 2.0, opening["width"], None, scale)
                out.append(dict(way, hl=opening["depth"] * scale / 2.0, sill=sill, head=opening["height"] * scale))
    return out


def lay_storey(base, frame_rooms, rids, edges_of, city=frozenset(), deck=0, models=(), land=None, support=None, beside=(), stands=None, grounds=None, reliefs=None, borne=None, place=""):
    from bake.side_pieces import side_pieces as sp
    world = storey_world(base, frame_rooms, rids, models, stands)
    if beside:
        world["plates"] = {rid: r for rid, r in dict(base.get("plates") or {}, **base["rooms"]).items() if rid not in world["rooms"]}
    world["town_edge"] = base.get("town_edge")
    world["ring"], world["deck"], world["reliefs"] = base.get("ring"), deck, reliefs
    world["diked"] = land is not None and land.dug is not None
    world["slope"] = slope_of(land, int(frame_rooms[rids[0]][4]) if rids else 0)
    world["fillers"] = (base.get("fillers") or ()) if deck == 0 else ()
    ring_sides = city_ring.outline(world["ring"])
    here = world["rooms"]
    if not here:
        return None
    seen, chosen, course, kit, client, ways, planks = set(), [], set(), set(), set(), set(), {}
    open_ways = frozenset(wall_kits.return_row([place]).get("open", ()))
    own = [sc.void_way(e) for rid in sorted(here) for e in edges_of.get(rid, ())]
    own = [roofed_way(world, e, own) for e in own]
    remaining = side_open.left_to_tower(
        frame_rooms, rests(here, {rid: rect_of(frame_rooms[rid]) for rid in rids}, own, deck, city, town_face(place, own)), own)
    cave, watery, made = (frozenset((base.get("rock") or {}).get(name) or ()) for name in ("rooms", "watery", "worked"))
    remaining = [rock_sides.marked(e, cave, watery, made) for e in remaining]
    own = [hill_front(here, e) for e in own]
    world["ring_edges"] = [e for e in own if edge_deck(here, e) == deck]
    world["storey_edges"] = own
    for e in own + remaining:
        if e["key"] in seen or edge_deck(here, e) != deck:
            continue
        seen.add(e["key"])
        plank = plank_face(e, here)
        if plank:
            planks[face_key(*plank[:2])] = (*plank_pieces(world, plank[0], plank[1], plank[2], face_key(*plank[:2])), plank_look(e))
            continue
        how = kit_edge(world, e)
        if (e.get("kind") in COURSE_KINDS or sc.hand_bordered(world, e) or sc.hand_walled(world, e)) and e["key"] not in city and side_hand.hand_of(world.get("hand_sides"), [(r, None, d) for r, d in faces(e) if r]):
            course.add(e["key"])
        elif how == "lay" and e["key"] not in city:
            kit.add(e["key"])
        elif e.get("kind") in COURSE_KINDS and (how == "field" or how is None and (course_edge(e, frame_rooms, here) or city_ring.lettered(e, ring_sides, here))):
            course.add(e["key"])
        elif how == "client":
            one = sk.lone_face(world, e, way=True) if e["key"] not in city else None
            if not one:
                client.add(e["key"])
                continue
            else:
                kit.add(one["key"])
        elif not way_edge(e, here, how):
            continue
        elif e["key"] in open_ways:
            pass
        elif e["key"] not in city and (how is None and course_way(e, frame_rooms, here) or how == "field" and field_way(e, here) or seat_way(world, e, frame_rooms)):
            ways.add(e["key"])
        chosen.append({k: v for k, v in e.items() if k != "coarse" and (k != "beside" or v in here)})
    kept = course | kit | ways
    if not kept and not planks:
        left_ways = {e["key"]: way_left(e, frame_rooms) for e in chosen if e.get("kind") in WAY_KINDS}
        corridors = sp.flagged_ways(world, [e for e in chosen if e["key"] in left_ways], {})
        return dict(empty_result(), open_ways=left_ways, way_checks={k: sp.way_row(w, ()) for k, w in corridors.items()}) if left_ways else None
    chosen = sc.low_town_walls(world, chosen)
    composed = sc.compose(world, chosen)
    walled = sc.own_low_walls(world, chosen, composed["sides"])
    if walled != chosen:
        chosen, composed = walled, sc.compose(world, walled)
    doc = {"sides": composed["sides"], "runs": composed["runs"]}
    rows, storey = dict(grounds or {}, **frame_rooms), int(frame_rooms[rids[0]][4]) if rids else 0
    under = piece_footing.rooms_under(rows, storey)
    ground, footing = side_grounds(here, deck, land, storey, support, borne, under)
    (footing or ground).under, (footing or ground).drawn = under, piece_footing.rooms_at(rows, storey)
    ground.doorways = lower_doorways(base, rows, edges_of, storey)
    world["house_rows"] = city_fillers.footprints(world, ground)
    result = sp.run(world, chosen, doc, ground, support=footing, beside=beside)
    split_spans = [e["key"] for e in chosen if e.get("across") and e.get("stretch")]
    if split_spans:
        result["split_spans"] = split_spans
    edge_of = {e["key"]: e for e in chosen}
    drops = drop_keys(course, doc["sides"], edge_of, here, set(result["interface"]), result["held"], land)
    near = drops & (side_city.near_keys(world, chosen) - side_city.city_keys(world, chosen))
    bare = {key for key in kept if on_walked_roof(key, here, world["roof_walks"])}
    result["interface"] = [key for key in list(result["interface"]) + sorted(near) if key not in bare]
    drops = drops - near | bare
    walled = {k for k in kept if k in edge_of and city_ring.rail_on_course_wall(world, edge_of[k])}
    result["pieces"] = {k: ps for k, ps in result["pieces"].items() if (k in kept or k.startswith("ring:")) and k not in drops | near | walled}
    for key in city_ring.course_way_edges(world, chosen):
        if key not in result["pieces"]:
            continue
        e, rec = edge_of.get(key) or {}, (doc["sides"].get(key) or result.get("sides", {}).get(key) or {})
        secret = bool((e.get("discovery") or {}).get("secret") or (e.get("door") or {}).get("secret"))
        if secret and rec.get("blocker") == sk.KIT:
            continue
        result["pieces"][key] = []
    result["failures"] = {t: [f for f in fs if f[0] in kept and f[0] not in drops | walled] for t, fs in result["failures"].items()}
    for key, (ps, span, _look) in planks.items():
        result["pieces"][key], result["line_spans"][key] = ps, span
    under = way_mouths.cut(result["pieces"], world, base, frame_rooms, edges_of)
    laid_by, together = sp.laid_together(result, world, edge_of)
    result["foot"] = foot_course.lay(result["pieces"], world, [*chosen, *own],
                                     lambda key, other: key in laid_by and other in laid_by and together(laid_by[key], laid_by[other]))
    result = sp.verify(result, world, [e for e in chosen if result["pieces"].get(e["key"]) or e.get("kind") not in WAY_KINDS + ("open",)], doc, ground, footing, beside)
    result["under_ways"], result["over_ways"] = under, way_mouths.still_across(result.get("over_ways") or {}, under)
    result["entrances"] = {k: v for k, v in (result.get("entrances") or {}).items() if k in kit | ways and result["pieces"].get(k)}
    for key, (_ps, _span, look) in planks.items():
        result["entrances"][key] = [0.0, round(2.0 * PLANK_GAP, 3), "door", "", look]
    result["land"] = []
    kept_holds = {k: v for k, v in result["held"].items() if v in ("model", sp.HOUSE_HELD, sp.stretches.HELD, crown_cells.HELD, hold_proofs.TOWN_OPEN)}
    result["held"] = {**kept_holds, **sp.stretches.twin_holds(world, doc["sides"], {e["key"]: e for e in chosen if e.get("kind") in COURSE_KINDS},
                                                              set(result["interface"]), result["pieces"], None, kept_holds, result.get("ceded"))}
    result["failures"]["T0"] = [f for f in result["failures"]["T0"] if not str(f[1]).startswith("held ")] + sp.unproven_holds(result, world, chosen)
    result["interface"] = [k for k in result["interface"] if k in kept]
    result["interface"] += sorted(k for k in kept - set(result["interface"]) if (doc["sides"].get(k) or {}).get("same_as") in result["interface"]
                                  and not result["pieces"].get(k))
    corridors = result["ways"]
    result["course"], result["kit"], result["client"], result["ways"], result["plank"] = sorted(course), sorted(kit), sorted(client), sorted(ways), sorted(planks)
    result["open_ways"] = {e["key"]: way_left(e, frame_rooms) for e in chosen if e.get("kind") in WAY_KINDS and e["key"] not in kept | set(planks)}
    listed = set(result["interface"])
    sides = result.get("sides") or doc["sides"]
    empty = []
    for key in sorted(kept):
        rec = sides.get(key) or {}
        twin = rec.get("same_as")
        if key in drops | walled:
            result["held"][key] = result.setdefault("open_by", {})[key] = DROP if key in drops else COURSE_WALL
            continue
        if result["pieces"].get(key) or (twin and result["pieces"].get(twin)) or key in listed or result["held"].get(key) in ("model", sp.HOUSE_HELD, sp.stretches.HELD, crown_cells.HELD):
            continue
        if key in ((result.get("ring") or {}).get("tower_sides") or ()):
            state_tower(result, key, edge_of.get(key))
            continue
        if rec.get("reason") == sc.UNSTATED:
            result["held"][key], said = sc.UNSTATED, hold_proofs.open_by(edge_of.get(key))
            if said:
                result.setdefault("open_by", {})[key] = said
            continue
        empty.append(key)
    owned_by = sp.stretches.edges_of(edge_of, dict(result["pieces"], **{k: () for k in empty}))
    for key in empty:
        rec, e = sides.get(key) or {}, edge_of.get(key) or {}
        if key in ways or "entrance" in rec or e.get("kind") in WAY_KINDS:
            result["open_ways"][key] = way_left(e, frame_rooms)
        elif rec.get("reason") in hold_proofs.HOLD_PROOFS:
            result["held"].setdefault(key, rec["reason"])
            continue
        elif rec.get("blocker") == side_canopy.CANOPY and side_canopy.drawn_by_city(world, sc.faces_of(world, e)):
            result["held"][key] = aloft_tree.FLET
        elif sp.stretches.covered(here, owned_by, result["pieces"], key, closer_band.COVER_MOST, corridors, (), result.get("joined")):
            result["held"][key] = sp.stretches.HELD
        else:
            result["failures"]["T0"].append((key, "no piece"))
    result["composed"] = doc["sides"]
    return result


def lay(map_path, table, overlays_dir, land_dir, city=frozenset(), town=None, edges=None, land=None, memo=None, shell=None, dikes=None, places=None, marks=frozenset(), reliefs=None, rock=None):
    """Every frame's storeys with course sides or kit walls: [{"frame", "storey", "result"}], sorted by frame and storey. `city`: the keys the land's
    pass lists as a city's interface (no piece there); `town`
    the towns' stated edges (side_city.town_edges(), read from the map when None); `edges` the land pass's edges (side_portals.split(): a way
    between two frames as its two faces, each laid in its own frame, S4c C1), the table's when None. `land`: (the folder whose world water
    names a body's kind, the folder frame_land.bin is written into or None, the land pass's world rooms): the frames' own land is made first
    (bake/side_pieces/frame_land.py, FEAT.231 B), and a storey's ground past its rooms is that land. `shell`: the cave shell's record
    (bake/cave_shell/shell_members.py record_of()) the frames' land lays the shell's frames by. `dikes`: a list that takes what is wrong with the
    towns' dikes (frame_land.dike_faults()). `places`: the land pass's side_variants.places_of(): the hand's models and the sides a house fills count in a frame too."""
    frames = table.get("frames") or {}
    if not frames:
        return []
    ids = {rid for f in frames.values() for rid in f["rooms"]}
    base = pw.load_world(map_path, {rid: 0.0 for rid in ids}, overlays_dir, None, *landform_field.hill_and_dry(land_dir))
    side_open.mark_rooms(base["rooms"], marks)
    base["town_edge"] = side_city.town_edges(map_path, overlays_dir) if town is None else town
    base["over"] = side_small.table_over(table)
    base["buildings"] = side_small.table_buildings(table)
    base["model_paths"] = table.get("models") or {}
    base["model_off"] = side_small.model_off(table)
    base["shells"] = table.get("shells") or {}
    base["rock"] = rock or {}
    base["way_sides"], base["span_sides"] = way_records.sides(table), side_small.span_sides(table["edges"], side_small.span_rooms())
    base["hand_sides"] = side_hand.hand_sides(overlays_dir)
    base["hand_open"] = side_hand.hand_open(map_path, overlays_dir)
    base["hand_parapets"] = side_hand.hand_parapets(map_path, overlays_dir)
    base["places"] = places or {}
    base["fillers"] = city_fillers.load(overlays_dir, table)
    base["sea_cliffs"] = side_hand.sea_cliffs(map_path, overlays_dir)
    base["ring_courses"] = ring_course.read(overlays_dir)
    base["gate_assemblies"] = gate_assembly.read(sk.box)
    base["town_hedges"] = town_hedge.read(overlays_dir)
    base["legend_homes"] = legend_home_cells(table)
    base["roof_walks"] = sorted(split_way.walked_roofs())
    base["street_plots"] = city_ring.street_plots(map_path)
    base["camp_symbols"] = city_ring.camp_symbols()
    from bake.shared import world_io
    sockets = (world_io.surface_of(land_dir) or {}).get("sockets") or {} if land_dir is not None else {}
    base["gem_walls"] = side_city.gem_walls(sockets.get("list") or ())
    lands = None
    if land is not None:
        from bake.inputs import earthworks_spec, hillside_spec
        from bake.side_pieces import frame_land
        works, hills = earthworks_spec.on_map(map_path, overlays_dir), hillside_spec.on_map(map_path, overlays_dir)
        lands = frame_land.run(table, base["rooms"], land[0], land[2], land[1], overlays_dir, memo, shell, base["ring_courses"], works=works, hills=hills)
        if dikes is not None:
            dikes += frame_land.dike_faults(works, lands, table, base["rooms"])
    for rid in side_city.model_floors(sockets.get("floor")) & base["rooms"].keys():
        base["rooms"][rid]["model_floor"] = True
    return lay_frames(base, table, city, edges, lands, memo, reliefs)


def lay_frames(base, table, city=frozenset(), edges=None, lands=None, memo=None, reliefs=None):
    """lay() on `base`, a world (coarse_bodies.make_world()) holding the frames' rooms with the map's facts (terrain, name, text, region); `lands`
    {frame: frame_land.Land}."""
    frames = table.get("frames") or {}
    ids = {rid for f in frames.values() for rid in f["rooms"]}
    base["rooms"] = wood_city.laid(base["rooms"], frames)
    base["ring"], walls = open_air.town(table, base["rooms"], base.get("town_edge"), base.get("ring_courses") or {}, base.get("hand_sides") or {}, edges)
    base["placed"] = battlements.placed_kits(frames)
    edges_of = defaultdict(list)
    for e in table["edges"] if edges is None else edges:
        for face in (e.get("a"), e.get("b")):
            if face in ids:
                edges_of[face].append(e)
    jobs = []
    for fid in sorted(frames):
        frame_rooms = frames[fid]["rooms"]
        by_storey = defaultdict(list)
        for rid, row in frame_rooms.items():
            by_storey[int(row[4])].append(rid)
        for storey in sorted(by_storey):
            for deck in storey_decks(base, frame_rooms, by_storey[storey]):
                jobs.append((fid, storey, deck, by_storey[storey]))
    common = {"rooms": {fid: f["rooms"] for fid, f in frames.items()}, "models": {fid: f.get("models") or () for fid, f in frames.items()},
              "edges_of": edges_of, "city": city, "lands": lands or {}, "stands": stands_before(frames, walls, lands or {}),
              "reliefs": {fid: {rid: reliefs[rid] for rid in f["rooms"] if rid in reliefs} for fid, f in frames.items()} if reliefs is not None else {}}
    out = lay_storeys(base, common, jobs, memo)
    if out:
        drawn = {k for f in out for k, ps in f["result"]["pieces"].items() if ps}
        out[0]["result"].setdefault("held", {}).update({k: RING_HELD for k in sorted(ringed_sides(table) - drawn)})
    out.sort(key=lambda f: (f["frame"], f["storey"], f["deck"]))
    return out


def stands_before(frames, walls, lands):
    out = {}
    for fid, frame in frames.items():
        out[fid] = open_air.grounds(frame["rooms"], lands[fid].stands_at) if fid in lands else {}
        for face, stands in walls.items():
            if face[0] in frame["rooms"]:
                out[fid].setdefault(face, []).extend(stands)
    return out


def legend_home_cells(table):
    """{front room: [(x, y)]} of the free cells of the legend homes entered there: a legend home's frame whose front room is a room of
    another frame, the cell across the front room's side by the way's direction (the house LegendHouse.build() stands there)."""
    frames = table.get("frames") or {}
    rows = {rid: row for f in frames.values() for rid, row in f["rooms"].items()}
    out = defaultdict(list)
    for f in frames.values():
        if str(f.get("kind") or "") != "legendhome":
            continue
        front = f.get("front") or {}
        room, side = str(front.get("room") or ""), str(front.get("dir") or "")
        row = rows.get(room)
        if row is None or side not in pw.SIDES:
            continue
        dx, dy = pw.SIDES[side]
        cx = math.floor(row[0] + row[2] / 2.0 + 0.5)
        cy = math.floor(row[1] + row[3] / 2.0 + 0.5)
        out[room].append((cx + dx, cy + dy))
    return dict(out)


def world_row(room, storey):
    """The frame row (without its side letters) of a world `room` of `storey`."""
    x0, y0, x1, y1 = room.get("rect") or (room["x"], room["y"], room["x"] + 1, room["y"] + 1)
    return [x0 - 0.5, y0 - 0.5, x1 - x0, y1 - y0, storey, float(room["floor"]) - storey * LEVEL_HEIGHT, float(room.get("scale", 1.0))]


def world_storeys(world, storeys, edges, support, taken=frozenset(), beside=(), laid=None):
    from bake.side_pieces import side_pieces as sp
    aloft = world.get("aloft")
    aloft = sp.cn.aloft_rooms() if aloft is None else aloft
    rooms = {}
    for rid, storey in storeys.items():
        room = world["rooms"].get(rid)
        if room is None:
            continue
        rooms[rid] = [*world_row(room, storey), ALOFT * 4 if rid in aloft else STOREY_SIDES]
    edges_of = defaultdict(list)
    for e in edges:
        for face in (e.get("a"), e.get("b")):
            if face in rooms:
                edges_of[face].append(e)
    grounds = {rid: world_row(r, 0) for rid, r in world["rooms"].items() if rid not in storeys and not world.get("frame_of", {}).get(rid)}
    for e in edges:
        for face in (e.get("a"), e.get("b")):
            if face in grounds and e.get("doorway"):
                edges_of[face].append(e)
    by_storey = defaultdict(list)
    for rid, row in rooms.items():
        by_storey[row[4]].append(rid)
    jobs = [("", storey, deck, by_storey[storey]) for storey in sorted(by_storey) for deck in storey_decks(world, rooms, by_storey[storey])]
    common = {"rooms": {"": rooms}, "models": {"": world.get("models") or ()}, "edges_of": edges_of, "city": frozenset(taken), "support": support,
              "beside": tuple(beside), "borne": borne_sides(world["rooms"], storeys, edges, laid or {}), "grounds": {"": grounds}}
    return lay_storeys(world, common, jobs)


CORNER = 0.125


def borne_sides(rooms, storeys, edges, laid):
    below, off = defaultdict(list), []
    for e in edges:
        line = stretches.line_of(rooms, e)
        if line is None:
            continue
        (axis, fixed, _), lo, hi = line
        for rid, side in faces(e):
            if rid not in rooms:
                continue
            if storeys.get(rid) == 0:
                off.append((e["key"], rid, side, axis, fixed, lo, hi))
            elif rid not in storeys and laid.get(e["key"]):
                below[side, axis, fixed].append((rid, laid[e["key"]]))
    borne = {}
    for key, rid, side, axis, fixed, lo, hi in off:
        upper = rooms[rid]
        walls = [p for low, ps in below[side, axis, fixed] if upper["floor"] > rooms[low]["floor"] and pw.stacked(upper, rooms[low])
                 for p in ps if p.role in sk.ROLES and p.z + p.h >= upper["floor"] - FLOOR_AGREE]
        spans = stretches.cover(axis, walls, lo, hi)
        if spans:
            borne[key] = tuple((axis, a - CORNER if a <= lo + stretches.LEAST else a, b + CORNER if b >= hi - stretches.LEAST else b) for a, b in spans)
    return borne


def lay_storeys(base, common, jobs, memo=None):
    """[{"frame", "storey", "deck", "result"}] of lay_storey() for each (frame, storey, deck, rooms) of `jobs` with a result, in their order;
    `common` the frames' rows and models by frame, edges_of and city. The storeys are independent of one another (each composes and lays its
    own world): they run in the bake's one fork pool (bake/shared/piece_runner.py: `base`, `common` and the jobs inherited by the fork, nothing
    pickled in), the same results as one after another. Each storey is laid against a look list of its own (side_kits.LOOKS) and renumbered in
    job order, its prop depths (side_kits.PROPS) and the model sizes it read registered here, pooled or not (storey_alone()). `memo`: a
    bake.side_pieces.side_keys.Memo: a storey from the piece store where its view (storey_view()) is the same."""
    if base.get("city_rooms") is None:
        base["city_rooms"] = frozenset(side_city.city_rooms(base))
    shared = dict(common, base=base)

    def compute(js):
        from bake.shared import piece_runner, pool_size
        step = "frame_storeys" if all(fid for fid, _storey, _deck, _rids in js) else "world_storeys"
        return piece_runner.map_ordered(lambda job: storey_alone(shared, job), js, pool_size.workers_for(step, len(js)), step)
    if memo is None:
        packed = compute(jobs)
    else:
        from bake.side_pieces import side_keys
        keyed = {job_key(job): job for job in jobs}
        common_view = side_keys.canon({"base": {k: v for k, v in base.items() if k != "rooms"}, "facts": base.get("rooms")})
        frames = {}
        got = memo.by_view("frame_storeys", keyed, lambda keys: {k: storey_alone(shared, keyed[k]) for k in keys},
                           common=common_view, view=lambda k: storey_view(shared, keyed[k], frames))
        packed = [got[job_key(job)] for job in jobs]
    results = []
    for result, looks, props, models, kits in packed:
        sk.PROPS.update(props)
        sk._BOXES.update(models.get("boxes") or {})
        sk._SHORT.update(models.get("short") or {})
        building_size.BOUNDS.update(models.get("sizes") or {})
        results.append(renumber_looks(result, looks, kits))
    return [{"frame": fid, "storey": storey, "deck": deck, "result": result} for (fid, storey, deck, _), result in zip(jobs, results) if result is not None]


def job_key(job):
    fid, storey, deck, _ = job
    return "%s|%s|%s" % (fid, storey, deck)


def storey_view(shared, job, frames=None):
    from bake.side_pieces import side_keys
    fid, storey, deck, rids = job
    if frames is None or fid not in frames:
        rows = shared["rooms"][fid]
        named = lambda k: any(room in rows for room in side_key.rooms_of(k))
        part = side_keys.canon({"rows": rows, "models": shared["models"][fid], "edges": {rid: shared["edges_of"].get(rid, []) for rid in sorted({*rows, *((shared.get("grounds") or {}).get(fid) or ())})},
                                "land": (shared.get("lands") or {}).get(fid), "city": sorted(k for k in shared["city"] if named(k)),
                                "beside": list(shared.get("beside") or ()) if fid == "" else [],
                                "borne": sorted((shared.get("borne") or {}).items()) if fid == "" else [],
                                "stands": sorted((shared.get("stands") or {}).get(fid, {}).items()),
                                "grounds": (shared.get("grounds") or {}).get(fid),
                                "reliefs": (shared.get("reliefs") or {}).get(fid)})
        if frames is None:
            frames = {}
        frames[fid] = part
    return frames[fid] + b"|" + side_keys.canon({"rids": list(rids), "storey": storey, "deck": deck})


def _storey_job(shared, job):
    fid, storey, deck, rids = job
    return lay_storey(shared["base"], shared["rooms"][fid], rids, shared["edges_of"], shared["city"], deck, shared["models"][fid],
                      land=(shared.get("lands") or {}).get(fid), support=shared.get("support") if fid == "" and storey == 0 else None,
                      beside=shared.get("beside") or () if fid == "" and storey == 0 and deck == 0 else (), stands=(shared.get("stands") or {}).get(fid),
                      grounds=(shared.get("grounds") or {}).get(fid), reliefs=(shared.get("reliefs") or {}).get(fid),
                      borne=shared.get("borne") if fid == "" and storey == 0 else None, place=fid)


def storey_alone(shared, job):
    """One storey laid against a look list of its own: (result, its looks in order of first use, the prop depths it registered, the model sizes
    it read {"boxes", "sizes"}); the process's LOOKS and PROPS as they were before (lay_storeys() registers them in job order)."""
    from bake.side_pieces import side_keys
    result, looks, added, models = side_keys.isolated(lambda: _storey_job(shared, job))
    return result, looks, added, models, kit_pieces(result)


def kit_pieces(result):
    """Every kit piece of `result` once (a piece whose mesh is "kit:..."), found by renumber_looks()' walk: stored with a storey (pickled with
    it, the same objects), so a storey read back is renumbered without walking its whole result again."""
    out, seen = [], set()

    def walk(value):
        if isinstance(value, dict):
            for v in value.values():
                walk(v)
        elif isinstance(value, (list, tuple)):
            for v in value:
                walk(v)
        elif hasattr(value, "tint") and hasattr(value, "mesh") and id(value) not in seen:
            seen.add(id(value))
            if str(value.mesh).startswith("kit:"):
                out.append(value)
    if result is not None:
        walk(result)
    return out


def renumber_looks(result, looks, kits=None):
    """`result` with its kit pieces' look numbers (Piece.tint >> 8, side_kits.piece()) moved from the storey's own list `looks` into this
    process's (side_kits.look_of(), in the storey's order of first use: the numbers one storey after another would give). `kits`: its kit
    pieces (kit_pieces()), else found by walking it."""
    if result is None:
        return None
    to = [sk.look_of(row) for row in looks]
    if to == list(range(len(to))):
        return result
    if kits is not None:
        for p in kits:
            p.tint = (to[p.tint >> 8] << 8) | (p.tint & 255)
        return result
    seen = set()

    def walk(value):
        if isinstance(value, dict):
            for v in value.values():
                walk(v)
        elif isinstance(value, (list, tuple)):
            for v in value:
                walk(v)
        elif hasattr(value, "tint") and hasattr(value, "mesh") and id(value) not in seen:
            seen.add(id(value))
            if str(value.mesh).startswith("kit:"):
                value.tint = (to[value.tint >> 8] << 8) | (value.tint & 255)
    walk(result)
    return result


def lay_all(map_path, table, overlays_dir, result, world, heights_rows, edges, land, support, memo=None, shell=None, reliefs=None, rock=None):
    city = set(result["interface"])
    taken = city | {k for k, ps in result["pieces"].items() if ps} | set(result.get("land") or ()) | set(result.get("held") or ())
    dikes = result.setdefault("dikes", [])
    return lay(map_path, table, overlays_dir, land[0], city, world.get("town_edge"), edges, (land[0], land[1], world["rooms"]), memo, shell, dikes, world.get("places"), world.get("room_marks", frozenset()), reliefs, rock) + world_storeys(world, off_storeys(heights_rows), edges, support, taken, result["ways"].values(), result["pieces"])


def table_rooms(world, table, map_path, overlays_dir):
    """The land pass's facts of the edge table's rooms, set on `world`: `unframed` (unframed_rooms()), `scales` (side_small.scales_of(): the world's rooms drawn smaller than their
    cell, laid on their own rectangle at their scale; a plate of them stands there too, cb.drawn_at()), `frame_of` (side_city.frames_of()) and `town_edge` (side_city.town_edges(): a town's stated edge is its own)."""
    world.update(unframed=unframed_rooms(table, world["rooms"]), frame_of=side_city.frames_of(table), stands=side_city.stands_of(table),
                 town_edge=side_city.town_edges(map_path, overlays_dir), scales=side_small.scales_of(table),
                 over=side_small.table_over(table),
                 buildings=side_small.table_buildings(table),
                 model_paths=table.get("models") or {},
                 model_off=side_small.model_off(table),
                 shells=table.get("shells") or {},
                 hand_sides=side_hand.hand_sides(overlays_dir), hand_open=side_hand.hand_open(map_path, overlays_dir), hand_faces=side_rim.face_ways(overlays_dir), camp_symbols=city_ring.camp_symbols())
    world["ring"] = town_ring.towns(table, dict(world.get("plates") or {}, **world["rooms"]), world["town_edge"])
    for rid in world["scales"]:
        if rid in (world.get("plates") or {}) and "rect" not in world["plates"][rid]:
            pw.drawn_at(world["plates"][rid], table["world"][rid])


def unframed_rooms(table, world_rooms):
    """The rooms whose sides the client does not take from an edge framed on the world's land (SidePieces.framed_here()): those the edge table
    places neither in the world nor in a frame (a realised miniature's, an instance's: the
    catalogue draws them elsewhere than the cell the plan sees). S4b B10: an edge on one of them gets plain joins (side_pieces.lay_side())."""
    placed = set(table.get("world") or ()) | {rid for f in (table.get("frames") or {}).values() for rid in f["rooms"]}
    return {rid for rid in world_rooms if rid not in placed}


def empty_result():
    """A storey's result with no side laid (a ring's storey whose rooms' sides are all the rooms' or a city's)."""
    from bake.side_pieces import side_pieces as sp
    return {"pieces": {}, "failures": {t: [] for t in sp.FAILURES}, "entrances": {}, "land": [],
            "interface": [], "course": [], "kit": [], "client": [], "ways": [], "plank": [], "composed": {}}


RING_HELD = "ring"


def failures(framed):
    """[(frame, storey, test, key, why)] of every frame's kept failures."""
    return [(f["frame"], f["storey"], t, *item) for f in framed for t, fs in f["result"]["failures"].items() for item in fs]


def laid_by_two(result, framed):
    passes = defaultdict(list)
    for name, one in [("land", result)] + [("%s storey %s deck %s" % (f["frame"] or "world", f["storey"], f["deck"]), f["result"]) for f in framed]:
        for key, pieces in one["pieces"].items():
            if pieces:
                passes[key].append(name)
    return [(key, "passes:" + ",".join(names)) for key, names in sorted(passes.items()) if len(names) > 1]


def ringed_sides(table):
    """The keys of the closed sides a palisade ring stands on (a frame room's side with the letter RING, FrameGeometry.rings_of()): the ring's
    pieces are those sides (city_ring.plan_ring()), keyed by the ring."""
    rows = {rid: row for f in (table.get("frames") or {}).values() for rid, row in f["rooms"].items()}
    return {e["key"] for e in table.get("edges") or () if e.get("kind") in COURSE_KINDS
            and any(side in SIDES and RING == letters(rows, room)[SIDES.index(side):SIDES.index(side) + 1] for room, side in faces(e) if room in rows)}


def listing_of(result, framed, edges, doc, ringed=frozenset()):
    """T0's listing over the land's pass `result` and the frames' `framed` (FEAT.67 S4 K2): {reason: count} of every closed side, not a city's
    nor its interface, with no piece of its own (side_listing.listing()). `ringed`: the sides a palisade ring stands on (ringed_sides())."""
    from bake.side_pieces import side_listing
    rs = [result] + [f["result"] for f in framed]
    city = {k for r in rs for k in r.get("interface") or ()}
    drawn = {k for r in rs for k, ps in r["pieces"].items() if ps}
    held, why = {k: v for r in rs for k, v in (r.get("held") or {}).items()}, result.get("why") or {}
    laid_empty = {k for r in rs for k, ps in r["pieces"].items() if not ps}
    sides = result.get("sides") or doc["sides"]
    named = [("pieces", drawn), ("land", set(result.get("land") or ()))]
    named += [(v, {k for k, w in held.items() if w == v}) for v in sorted(set(held.values()))]
    named += [("ring", set(ringed))]
    named += [("no_destination", {e["key"] for e in edges if e.get("kind_by") == "no destination"}),
              ("eased", {e["key"] for e in edges if e.get("eased")})]
    named += [(v, {k for k, w in why.items() if w == v}) for v in sorted(set(why.values()))]
    named += [(v, {k for k, rec in sides.items() if rec.get("reason") == v}) for v in sorted({rec["reason"] for rec in sides.values() if "reason" in rec})]
    named += [("plate", {k for k, rec in sides.items() if rec.get("plate") or rec.get("kit")}), ("no_record", {e["key"] for e in edges} - set(sides))]
    unstated = {k for k, v in held.items() if v == sc.UNSTATED} | {k for k, rec in sides.items() if rec.get("reason") == sc.UNSTATED}
    closed = [e["key"] for e in edges if e.get("kind") in ("closed", "void") and e["key"] not in city and e["key"] not in unstated]
    return dict(Counter(side_listing.listing(closed, named, {k: rec["same_as"] for k, rec in sides.items() if rec.get("same_as")}).values()))


DECIDED = ("closed", "void", "opening", "drawn")
OPEN_HELD = hold_proofs.OPEN_HELD


def stood_open(result, framed, faces):
    """Takes the kit's pieces off every side holding one of `faces` ("room:side", the shell's record "open") and holds it instead: the
    shell's rock and its openings stand there, and the side stays closed."""
    from bake.side_pieces import hold_proofs
    faces = set(faces)
    for r in [result] + [f["result"] for f in framed]:
        for key in [k for k in r["pieces"] if faces & set(k.split("|"))]:
            del r["pieces"][key]
            r.setdefault("held", {})[key] = hold_proofs.SHELL_OPEN


def held_rows(result, framed, edges, dropped=None, ringed=frozenset()):
    """{key: reason} of every closed side and way face the passes decided with no row of its own in the file's header (the study of
    2026-11-11: every side and way the bake decides gets a header row, its pieces or a held reason): of `edges` (side_portals.split()'s, the
    keys the client looks up) of a DECIDED kind, and `dropped` (split()'s faces laid nothing for). The reason is the one the bake decided by:
    the ring's (`ringed`), the ground easing across (`eased`), an exit to a room the map lacks (`no_destination`), the land pass's own
    (`why`: small_room ...), the composed record's, its twin's row (`twin`), and for a way
    with no composed record, nothing to stand in it or nothing left standing once laid (its course cleared for the way, its frame a way-in
    model's), `open` (open ground: the yard before a hut's door, a fall's edge, a through-way over water). A closed side with none of these gets no row:
    the check `side_rows` of release step 7sy names it.
    FIX.799 E4: `kit_client` (a face "the room's kit builders keep") is no reason: a way's face no pass lays is `open`, a closed side no pass
    lays fails T0 (result["failures"]), never a hold the client stands down for."""
    rs = [result] + [f["result"] for f in framed]
    rows = {k for r in rs for k, ps in r["pieces"].items() if ps} | set(result.get("land") or ())
    rows |= {k for r in rs for k in list(r.get("interface") or ()) + list(r.get("held") or ())}
    why = dict(result.get("why") or {})
    sides = dict(result.get("sides") or {})
    for r in rs[1:]:
        for k, rec in (r.get("composed") or {}).items():
            sides.setdefault(k, rec)
    laid_empty = {k for r in rs for k, ps in r["pieces"].items() if not ps}
    out = {k: v for k, v in (dropped or {}).items() if k not in rows}
    for r in rs[1:]:
        out.update({k: v for k, v in (r.get("open_ways") or {}).items() if k not in rows})
    for e in edges:
        k = e["key"]
        if k in rows or k in out or e.get("kind") not in DECIDED or e.get("dir_a") not in SIDES:
            continue
        rec = sides.get(k) or {}
        way = e.get("kind") in ("opening", "drawn") or bool(e.get("exit_a") or e.get("exit_b"))
        empty = not ("blocker" in rec or "entrance" in rec or rec.get("coarse"))
        reason = RING_HELD if k in ringed else "eased" if e.get("eased") else "no_destination" if e.get("kind_by") == "no destination" \
            else why.get(k) or rec.get("reason") or ("twin" if rec.get("same_as") in rows else "") \
            or (OPEN_HELD if way and (empty or k in laid_empty) else "")
        if reason == "kit_client":
            if not way:
                result.setdefault("failures", {}).setdefault("T0", []).append((k, "kit_client: no pass lays it"))
                continue
            reason = OPEN_HELD
        if reason:
            out[k] = reason
    return out


def unproven_holds(result, framed, edges):
    """FIX.799 E4: {key: reason} of every held side whose hold has no proof (hold_proofs.HOLD_PROOFS): a reason the table does not name, a
    WAY reason on a face with no way, an OPEN_BY reason with no stated reason (the edge's closure `open_by`, or its decider's: compose's
    fall, over_drop()'s drop), a DRAWER reason with no drawer's row, and the stage's own failed proofs (a pass's `unproven`: a bridge's deck
    short of the line). Counted and reported; laid once the trial look says so (the coordinator, 2026-12-03)."""
    from bake.side_pieces import hold_proofs
    rs = [result] + [f["result"] for f in framed]
    by = {e["key"]: e for e in edges}
    for e in edges:
        for k in ("a", "b"):
            if e.get(k):
                by.setdefault("%s:%s|" % (e[k], e.get("dir_" + k) or sc.opposite(e.get("dir_a") or "")), e)
    stated = {k for r in rs for k in (r.get("open_by") or {})}
    stated |= {k for r in rs for recs in (r.get("sides") or {}, r.get("composed") or {}) for k, rec in recs.items() if rec.get("open_by")}
    out = {k: v for r in rs for k, v in (r.get("unproven") or {}).items()}
    for r in rs:
        for k, why in (r.get("held") or {}).items():
            proof = hold_proofs.header_proof(why, by.get(k))
            if proof is False and not (hold_proofs.HOLD_PROOFS.get(why) == hold_proofs.OPEN_BY and k in stated):
                out.setdefault(k, why)
    return out


def holds_report(result, framed, edges):
    """The report's line of the holds with no proof (unproven_holds()), by reason."""
    from bake.side_pieces import hold_proofs
    counts = Counter(unproven_holds(result, framed, edges).values())
    waiting = Counter(v for r in [result] + [f["result"] for f in framed] for v in (r.get("held") or {}).values() if v in hold_proofs.HOLD_TICKETS)
    return "holds unproven (FIX.799 E4, not laid yet): %d%s\n" % (sum(counts.values()), "  " + ", ".join("%s %d" % kv for kv in counts.most_common()) if counts else "") \
        + "".join("holds waiting on a ticket: %s %d (%s)\n" % (k, n, hold_proofs.HOLD_TICKETS[k]) for k, n in sorted(waiting.items()))


def report_text(framed, table=None):
    counts, kinds = Counter(), Counter()
    for f in framed:
        r = f["result"]
        counts["course"] += len(r["course"])
        course = set(r["course"])
        counts["laid"] += sum(1 for k in course if r["pieces"].get(k))
        counts["pieces"] += sum(len(ps) for ps in r["pieces"].values())
        counts["city"] += len(r["interface"])
        counts["kit"] += len(r.get("kit") or ())
        counts["kit_laid"] += sum(1 for k in r.get("kit") or () if r["pieces"].get(k))
        counts["kit_ways"] += sum(1 for k in r.get("entrances") or ())
        counts["kit_pieces"] += sum(len(r["pieces"].get(k) or ()) for k in r.get("kit") or ())
        counts["client"] += len(r.get("client") or ())
        counts["ways"] += len(r.get("ways") or ())
        counts["ways_framed"] += sum(1 for k in r.get("ways") or () if k in (r.get("entrances") or {}))
        counts["plank"] += len(r.get("plank") or ())
        counts["rings"] += len(r.get("rings") or ())
        counts["ring_pieces"] += sum(len(r["pieces"].get(k) or ()) for k in r.get("rings") or ())
        counts["canopy"] += sum(1 for k, rec in r["composed"].items() if rec.get("blocker") == "canopy" and r["pieces"].get(k))
        counts["kit_unlaid"] += sum(1 for k in r.get("kit") or () if not r["pieces"].get(k))
        counts["open_ways"] += len(r.get("open_ways") or ())
        kinds.update(rec["blocker"] for k, rec in r["composed"].items() if k in r["pieces"] and r["pieces"][k] and "blocker" in rec)
    fails = failures(framed)
    world = [f for f in framed if not f["frame"]]
    lines = ["side frames (FEAT.67 P2.2 S3.4 B, C1, D): %d frames, %d storeys; the world's storeys off 0 (S4 B2): %d, kit sides %d, laid %d" % (
                 len({f["frame"] for f in framed if f["frame"]}), len({(f["frame"], f["storey"]) for f in framed if f["frame"]}), len(world),
                 sum(len(f["result"]["kit"]) for f in world), sum(1 for f in world for k in f["result"]["kit"] if f["result"]["pieces"].get(k))),
             "course sides %d: laid %d (%d pieces in all), a city's interface %d; ways framing nothing (open) %d" % (counts["course"], counts["laid"], counts["pieces"], counts["city"], counts["open_ways"]),
             "kit sides %d: laid %d (%d pieces, %d ways framed), with no piece %d; kit-faced sides another pass lays %d"
             % (counts["kit"], counts["kit_laid"], counts["kit_pieces"], counts["kit_ways"], counts["kit_unlaid"], counts["client"]),
             "ways through courses %d: framed (an entrances row) %d; plank doors' walls %d" % (counts["ways"], counts["ways_framed"], counts["plank"]),
             "palisade rings %d (%d pieces: run, corners, gate); tree rooms' sides laid as their canopy %d" % (counts["rings"], counts["ring_pieces"], counts["canopy"]),
             "kinds: " + ", ".join("%s %d" % kv for kv in kinds.most_common()),
             "failures %d%s" % (len(fails), "  e.g. " + ", ".join(str(x) for x in fails[:6]) if fails else "")]
    return "\n".join(lines) + "\n"


def inside_only(parts):
    shown = side_small.shown_in(r for _, _, r in parts)
    return {k: sorted(shown[k]) for k in sorted(shown)}


WAYS_FILE = "side_ways.json.gz"
WAYS_VERSION = 2


def ways_doc(result, framed=()):
    """The corridors file (WAYS_FILE) of a stage's result: `ways` every corridor T3 held, [key, frame, storey, deck, cx, cy, ax, ay, hw, hl, h,
    lets] (side_pieces.way_row(); frame the index into side_pieces.bin's header `frames`, as its tile rows; a frame laying nothing named after
    them), a face split() dropped `open` (result["way_through"]) under its far face's corridor too, and `decks` the deck of each key
    laid off deck 0 (storey_decks(): T3 asks a deck's corridors over its own pieces). A corridor a frame judged beside another pass on its
    layer (`beside_checks`, side_pieces.verify()) is one row with the land's: the same corridor on the same frame, storey and deck lets what either
    pass let. The census of the drawn file
    (bake/tools/place_walls_census.py stage_ways()) reads it, never the game: it is no part of side_pieces.bin's header, which the game parses at
    every start."""
    parts = [("", 0, 0, result)] + [(f["frame"], int(f["storey"]), int(f.get("deck") or 0), f["result"]) for f in framed]
    names = [""] + sorted({p[0] for p in parts[1:] if p[0] and any(p[3]["pieces"].values())})
    names += sorted({p[0] for p in parts[1:] if p[0] and p[3].get("way_checks")} - set(names))
    numbers = {name: i for i, name in enumerate(names)}
    ways = [[k, numbers[frame], storey, deck] + row for frame, storey, deck, r in parts for k, row in (r.get("way_checks") or {}).items()]
    ways += [[row[0], numbers[frame], storey, deck] + row[1:] for frame, storey, deck, r in parts for row in r.get("beside_checks") or ()]
    lets = {}
    for w in ways:
        lets.setdefault(tuple(w[:-1]), set()).update(w[-1])
    ways = [list(k) + [sorted(v)] for k, v in lets.items()]
    to = {}
    for near, far in (result.get("way_through") or {}).items():
        to.setdefault(far, []).append(near)
    ways += [[near] + w[1:] for w in ways if w[0] in to for near in to[w[0]]]
    return {"what": "the corridors the side stage held (T3), by frame, storey and deck (bake/side_pieces/side_frames.py ways_doc())", "version": WAYS_VERSION, "frames": names,
            "ways": sorted(ways),
            "decks": dict(sorted((k, deck) for _, _, deck, r in parts if deck for k, ps in r["pieces"].items() if ps))}


def write(path, result, framed=(), memo=None):
    """side_pieces.bin at `path` (encode()) and the corridors file beside it (WAYS_FILE, ways_doc()): the stage's one writer (side_pieces.extras(),
    the bake's, and main(), every trial's)."""
    data = encode(result, framed, memo)
    with open(path, "wb") as handle:
        handle.write(data)
    with gzip_writer(os.path.join(os.path.dirname(os.path.abspath(path)), WAYS_FILE), "wt") as handle:
        handle.write(json.dumps(ways_doc(result, framed), separators=(",", ":")))
    return data


EDGE_CLOSED, EDGE_JOINED, EDGE_KIT, EDGE_PLAIN = 1, 2, 4, 8


def wall_spans(kit, entrance, length=grid.CELL_UNITS):
    half = length / 2
    if entrance is None:
        count = max(1, round(length / sk.SEGMENT))
        spans = [(-half + i * length / count, -half + (i + 1) * length / count, "wall") for i in range(count)]
    else:
        way = str(entrance[3]).removeprefix("kit:") if kit and len(entrance) > 3 else ""
        width = sk.WAY_GAP if kit else (0.0 if entrance[2] == "model" else float(np.float32(entrance[1])))
        gap = min(width / 2, half)
        spans = [(-half, -gap, "wall"), (-gap, gap, "gate" if way not in ("", "-") else "gap"), (gap, half, "wall")]
    return [{"kind": kind, "from": start, "to": end, "face": grid.CELL_UNITS / 2 - sk.FACE_DEPTH, "top": sk.LOOK_SIZE[1]} for start, end, kind in spans]


def index_part(bits, rows, counts):
    from bake.side_pieces import side_pieces as sp
    pieces = bits[rows["role"] & (sp.CLOSES_BIT - 1)]
    flags = np.zeros(int(rows["edge"].max()) + 1, np.uint8)
    np.bitwise_or.at(flags, rows["edge"], pieces)
    tiles, ends, banks, start = [], [], [], 0
    for count in counts:
        block = rows[start:start + count]
        edges = block["edge"]
        if np.any(edges[1:] < edges[:-1]):
            raise ValueError("side tile must be ordered by edge")
        keys, lengths = np.unique(edges, return_counts=True)
        tiles.append(keys.tolist())
        ends.append(lengths.cumsum().tolist())
        banks.append(np.flatnonzero(block["bank"]).tolist())
        start += count
    walls = rows[(pieces & (EDGE_KIT | EDGE_PLAIN)) != 0]
    profiles = defaultdict(dict)
    for edge, z, h in zip(walls["edge"].tolist(), walls["z"].tolist(), walls["h"].tolist()):
        profile = profiles[edge]
        profile[z] = max(profile.get(z, 0), h)
    return flags, tiles, dict(profiles), ends, banks


def index_parts(bits, tiles, rec, names, memo):
    from bake.side_pieces import side_pieces as sp
    bank = sp.MESHES.index("mound")
    groups = {}
    for _, _, start, count, frame, storey in tiles:
        groups.setdefault((frame, storey), (start, []))[1].append(count)
    inputs, offsets, views = {}, {}, {}
    for (frame, storey), (start, counts) in groups.items():
        key = "%s|%d" % (names[frame] if names else frame, storey)
        block = rec[start:start + sum(counts)]
        fields = ("edge", "role", "z", "h")
        rows = np.empty(len(block), dtype=[(k, rec.dtype[k]) for k in fields] + [("bank", "?")])
        for name in fields:
            rows[name] = block[name]
        rows["bank"] = block["mesh"] == bank
        offset = int(rows["edge"].min())
        rows["edge"] -= offset
        offsets[key] = (offset, storey)
        inputs[key] = (rows, counts)
        if memo is not None:
            views[key] = struct.pack("<I", len(counts)) + np.asarray(counts, "<u4").tobytes() + rows.tobytes()

    def compute(keys):
        return {key: index_part(bits, *inputs[key]) for key in keys}

    parts = compute(inputs) if memo is None else memo.by_view("side_index", views, compute, bits.tobytes(), part=128)
    for key, (offset, storey) in offsets.items():
        yield offset, storey, parts[key]


def side_index(edges, roles, tiles, rec, entrances, held, room_drawn, take, names=None, memo=None, line_spans=None):
    from bake.side_pieces.side_stretches import KIT_ROLES

    courses = {"core", "hero", "cover", "small", "filler", "kit_plain"} | KIT_ROLES
    bits = np.array([EDGE_CLOSED | (EDGE_JOINED if r not in courses else 0) | (EDGE_KIT if r in KIT_ROLES else 0) |
                     (EDGE_PLAIN if r == "kit_plain" else 0) for r in roles], np.uint8)
    flags = np.full(len(edges), EDGE_CLOSED, np.uint8)
    for i, key in enumerate(edges):
        if held.get(key) in room_drawn:
            flags[i] = 0
    tile_edges, tile_ends, tile_banks = [], [], []
    profiles = defaultdict(dict)
    for offset, storey, (part, members, walls, ends, banks) in index_parts(bits, tiles, rec, names, memo):
        flags[offset:offset + len(part)] |= part
        tile_edges.extend([[offset + edge for edge in tile] for tile in members])
        tile_ends.extend(ends)
        tile_banks.extend(banks)
        for edge, heights in walls.items():
            profile = profiles[offset + edge]
            for z, h in heights.items():
                profile[storey, z] = max(profile.get((storey, z), 0), h)
    spans_by_kind = {}
    shapes, layouts, lookup = [], [], {}
    walls = [-1] * len(edges)
    for edge, profile in profiles.items():
        kit = int(flags[edge]) & EDGE_KIT
        entrance = entrances.get(edges[edge])
        length = (line_spans or {}).get(edges[edge], (0.0, 0.0, grid.CELL_UNITS))[2]
        signature = (kit, tuple(entrance[1:4]) if entrance is not None else None, length)
        if signature not in spans_by_kind:
            spans_by_kind[signature] = wall_spans(kit, entrance, length)
        spans = spans_by_kind[signature]
        if spans not in shapes:
            shapes.append(spans)
        layout = (shapes.index(spans), tuple((storey, z, h) for (storey, z), h in sorted(profile.items())))
        if layout not in lookup:
            lookup[layout] = len(layouts)
            layouts.append(layout)
        walls[edge] = lookup[layout]
    taken = [take(key, bool(flags[i] & EDGE_KIT), key in entrances) for i, key in enumerate(edges)]
    return {"role_flags": bits.tolist(), "flags": flags.tolist(), "shell": taken, "tile_edges": tile_edges, "tile_ends": tile_ends,
            "tile_banks": tile_banks, "walls": walls, "layouts": layouts, "shapes": shapes}


def tile_rows(order, tx, ty, frame, storey):
    if not len(order):
        return []
    x, y, f, z = (column[order] for column in (tx, ty, frame, storey))
    split = (x[1:] != x[:-1]) | (y[1:] != y[:-1]) | (f[1:] != f[:-1]) | (z[1:] != z[:-1])
    bounds = np.r_[0, np.flatnonzero(split) + 1, len(order)]
    first = bounds[:-1]
    return np.column_stack((x[first], y[first], first, np.diff(bounds), f[first], z[first])).tolist()


def encode(result, framed=(), memo=None):
    from bake.side_pieces import side_pieces as sp
    from bake.side_pieces import gap_rule, kit_batches, side_variants
    parts = [("", 0, result)] + [(f["frame"], int(f["storey"]), f["result"]) for f in framed]
    names = [""] + sorted({p[0] for p in parts[1:] if p[0] and any(p[2]["pieces"].values())})
    numbers = {name: i for i, name in enumerate(names)}
    keys, ps, cols = [], [], defaultdict(list)
    for frame, storey, r in parts:
        if frame not in numbers:
            continue
        k, p, c = sp.flat(r)
        if not p:
            continue
        cols["edge"].append(c["edge"] + len(keys))
        for name in ("x", "y", "z", "wr", "h", "yaw", "tint", "role", "closes", "deep"):
            cols[name].append(c[name])
        cols["frame"].append(np.full(len(p), numbers[frame], np.int64))
        cols["storey"].append(np.full(len(p), storey, np.int64))
        keys += k
        ps += p
    c = {name: np.concatenate(v) if v else np.zeros(0) for name, v in cols.items()}
    n = len(ps)
    mesh = sk.mesh_index(ps, sp.MESHES) if n else np.zeros(0, np.uint16)
    drawn = set(keys)
    interface = list(dict.fromkeys(k for _, _, r in parts for k in r.get("interface") or () if k not in drawn))
    reserved = drawn.union(interface)
    land = [k for k in result.get("land") or () if k not in reserved]
    reserved.update(land)
    held = dict(item for _, _, r in parts for item in (r.get("held") or {}).items())
    held = {k: v for k, v in sorted(held.items()) if k not in reserved}
    inside = inside_only(parts)
    if n:
        tx, ty = np.floor(c["x"] / sp.TILE).astype(np.int64), np.floor(c["y"] / sp.TILE).astype(np.int64)
        order = np.lexsort((c["edge"], tx, ty, c["storey"], c["frame"]))
    else:
        tx = ty = order = np.zeros(0, np.int64)
    rec = np.zeros(n, sp.RECORD)
    if n:
        rec["mesh"], rec["role"] = mesh[order], c["role"][order] | np.where(c["closes"][order].astype(bool), sp.CLOSES_BIT, 0)
        rec["x"] = np.clip(np.round((c["x"][order] - tx[order] * sp.TILE) / sp.TILE * 65535), 0, 65535)
        rec["y"] = np.clip(np.round((c["y"][order] - ty[order] * sp.TILE) / sp.TILE * 65535), 0, 65535)
        rec["z"] = np.clip(np.round(c["z"][order] * 100), -32768, 32767)
        rec["yaw"] = np.round(((np.mod(c["yaw"][order], 2 * math.pi)) / (2 * math.pi)) * 65535)
        rec["w"] = np.clip(np.round(c["wr"][order] * 200), 0, 65535)
        rec["h"] = np.clip(np.round(c["h"][order] * 100), 0, 65535)
        tint = c["tint"][order].astype(np.int64)
        rec["rgb"] = np.stack([(tint >> 16) & 255, (tint >> 8) & 255, tint & 255], axis=1)
        rec["edge"] = c["edge"][order]
        rec["variant"] = side_variants.column(ps, [keys[e] for e in c["edge"]], c["closes"], result.get("places"))[order]
    tiles = tile_rows(order, tx, ty, c.get("frame"), c.get("storey"))
    edges = keys + interface + land + list(held)
    entrances = {k: v for _, _, r in parts for k, v in (r.get("entrances") or {}).items() if k in drawn}
    line_spans = {k: v for _, _, r in parts for k, v in (r.get("line_spans") or {}).items() if k in drawn}
    split_spans = {k: line_spans[k][:2] for _, _, r in parts for k in r.get("split_spans", ()) if k in line_spans}
    index = side_index(edges, sp.ROLES, tiles, rec, entrances, held, hold_proofs.ROOM_DRAWN, result.get("shell_take") or sp.shell_take(frozenset(), {}), names, memo, line_spans)
    kit_names = sk.names(ps)
    kits = sk.table(kit_names)
    sizes = [kit_batches.kit_size(kits["meshes"][name]) for name in kit_names]
    buffers = kit_batches.encode(tiles, rec, c["deep"][order] if n else np.zeros(0), names, len(sp.MESHES), sizes, sp.TILE, memo)
    head = json.dumps({"schema": sp.SCHEMA, "what": "side pieces by frame, storey and tile (bake/side_pieces/side_pieces.py, bake/side_pieces/side_frames.py)", "tile": sp.TILE,
                       "plan_shift": sp.PLAN_SHIFT, "meshes": sp.MESHES + kit_names, "kits": kits, "roles": sp.ROLES, "frames": names,
                       "edges": edges, "side_index": index, "interface": interface, "land": land, "held": held, "room_drawn": list(hold_proofs.ROOM_DRAWN), "listing": result.get("listing") or {},
                       "ring": dict(sorted((k, v) for _, _, r in parts for k, v in city_ring.header((r.get("ring") or {})).items())),
                       "arches": sorted({k for _, _, r in parts for k in r.get("arches") or () if k in drawn}),
                       "ring_towns": dict(sorted((k, v) for _, _, r in parts for k, v in ((r.get("ring") or {}).get("towns") or {}).items())),
                       "over_ways": dict(sorted(((k, v) for _, _, r in parts for k, v in (r.get("over_ways") or {}).items()))),
                       "under_ways": dict(sorted(((k, v) for _, _, r in parts for k, v in (r.get("under_ways") or {}).items()))),
                       "twin_ways": dict(sorted(((k, v) for _, _, r in parts for k, v in (r.get("twin_ways") or {}).items()))),
                       "open_sides": {k: w for k, w in sorted((result.get("open_gaps") or {}).items()) if w >= gap_rule.GAP_MOST},
                       "bodies": result.get("bodies") or {}, "entrances": entrances,
                       "inside_only": inside, "concealed_frames": result.get("concealed_frames") or {}, "frame_ways": result.get("frame_ways") or {}, "tiles": tiles,
                       **({"split_spans": split_spans} if split_spans else {}),
                       "rests": {k: line_spans[k][:2] for k in sorted(line_spans) if side_key.is_rest(k)},
                       "past_stretch": dict(sorted((k, v) for _, _, r in parts for k, v in (r.get("past_stretch") or {}).items())),
                       "model_unreached": sorted({k for _, _, r in parts for k in r.get("model_unreached") or () if k in drawn}),
                       "line_owners": sorted({k for _, _, r in parts for k in r.get("line_owners") or () if k in drawn}),
                       "unoffered": sorted({k for k, v in held.items() if v == sp.stretches.HELD}.difference(*(r.get("offered") or () for _, _, r in parts))),
                       "over_wall": dict(sorted((k, v) for _, _, r in parts for k, v in (r.get("over_wall") or {}).items())),
                       "open_world_kits": "model_inside",
                       "count": n,
                       "record": "variant u8 (index into the mesh family's models, data/props/side_families.json), role u8 (the index in roles, | 0x80 where the piece closes its side), x u16, y u16 (of TILE units from the tile's south-west), z i16/100 (off the storey's level in a frame), "
                                 "yaw u16/65535 turns, w u16 (footprint diameter *100), h u16 (*100), rgb u8x3, edge u32 (index into edges), mesh u16 (index into meshes); little endian, 23 bytes; "
                                 "a tile row [tx, ty, first, count, frame (index into frames, 0 the world), storey]; "
                                 "after the records, when any kit piece is drawn: 'KTB1', u32 tile count, u32 cumulative block end per tile, and per tile its "
                                 "batches (u32 n, n u32 record indices within the tile, n x 12 f32 MultiMesh 3D rows): the only poses the game draws kit pieces with"}, separators=(",", ":")).encode("utf-8")
    raw = b"SIDP" + struct.pack("<I", len(head)) + head + rec.tobytes() + buffers
    try:
        from compression import zstd
        return b"Z" + zstd.compress(raw, 12)
    except ImportError:
        import zlib
        return b"D" + zlib.compress(raw, 9)


def main(argv=None):
    import argparse
    import time
    here = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    parser = argparse.ArgumentParser(description="the sides of local frames over an edge table with `frames`: the report")
    parser.add_argument("--map", required=True)
    parser.add_argument("--edges", required=True)
    parser.add_argument("--overlays", default=os.path.join(here, "data", "overlays"))
    args = parser.parse_args(argv)
    t0 = time.time()
    table = pw.read_edges(args.edges)
    sk.use(table)
    framed = lay(args.map, table, args.overlays, os.path.dirname(os.path.abspath(args.edges)))
    print(report_text(framed, table))
    print("%.0f s" % (time.time() - t0))
    return 1 if failures(framed) else 0


if __name__ == "__main__":
    sys.exit(main())
