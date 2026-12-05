"""The sides of local frames (FEAT.67 P2.2 S3.4 step B, the S3.4 plan's section 2): instances, hidden places, legends' homes and
spaces entered up or down draw like the world, only in another space (the user, 2026-11-08). Each frame's rooms (data/world/edges.json.gz
`frames`, src/shared/map/frame_geometry.gd, written by the edge bake) are a world of their own, one per storey, on flat ground: the floor of the
room whose rectangle holds a point (GroundHeight.room_floor(): the spaces' solve raising or sinking it), the lower floor beyond the rooms. The
land's own code composes and lays it (side_compose.compose(), side_pieces.run() and verify()), so a course in a frame is chosen, laid, closed
(T0), stood (T1) and kept out of ways (T3) exactly as on the land, and its seeds are the land's (seed_of(edge key, kind)).

Laid here (step B1): the closed and void sides whose every face is a course (FrameGeometry.wall_of() "-": a hedge, a wood's edge, rocks, a bank),
of rooms at their cell's full size. Step C1: the kit walls (caves, buildings, dressed stone) by the land's rule and code (side_kits.decide(), lay(),
lay_posts(), way_through()): each face's facts (KitFace.of(), the edge bake's `kit_a`/`kit_b`) give a cave's or a building's side its kit's walls
back to back, its corner posts and its looks, a way through it its doorway, gap or mouth (kit_door, kit_mouth) with the entrance row the room hangs
the leaf by; a stone side between open rooms is the low field wall (a course). Not laid: a city's sides and its interface (the land's pass lists
them, S3.2 and S4b B6: the city draws its outer walls, gates and entrances; every other side of a city is laid here), a face with no facts (the room's kit builders keep the side), a kit wall standing in an exit's way.
Step D1: the ways through a frame's courses (an opening's or a door's enclosure run and frame, the land's side_frame.py, with its `entrances`
row: the room hangs only the leaf), but none under a way-in model standing in the frame (`frames[f].models`, FrameGeometry.models_of(): a cave
mouth or a hut inside an instance is its own frame, FIX.381); and a hand's plank door (`door_leaves` {side: "plank"}, FIX.133: the Farm House's
east door, 117467) in a way out of the frame, plank_pieces(): the plain wall of the kit's stone round the gap, keyed by the frame room's face
alone (face_key()), as the way's other face stands in another frame. Step D2b: a room up a tree's closed sides
(the letter ALOFT: its canopy, side_canopy.lay(), at its floor) and a palisaded settlement's ring (`frames[f].rings`, city_ring.plan_ring(): PalisadeRing
.inside()'s run, corners and gate, keyed ring_key()). Step S4c C1: a way out of the frame (its other face in another frame or the world) is laid on this
face alone (bake/side_portals.py, keyed face_key()), as a way of one face. FIX.417: each edge stands on the stretch its two rooms share (coarse_bodies.stretch_of()); the rest of a wider room's side
is its own wall or course (rests(), keyed rest_key()). Left to the room's own builders, unlisted: a tree room's ways. A room drawn smaller than its cell (a miniature realised into a frame) is laid on its own rectangle at its scale, as the world's (bake/side_small.py, FEAT.210 step 2). A frame's piece is in the frame's own coordinates (cell X's middle at 16 X), its z off
its storey's level (floor - storey * LEVEL_HEIGHT), its tile row [tx, ty, first, count, frame, storey] (encode()).
FIX.418: the flat ground knows the frame's water rooms and deathtraps (flat_ground(): never drawn, a hole), so no piece stands in the water or over
the drop (T9, the footing), and a side with no floor either side (over_drop()) is the drop's (DROP, the header's `held`): nothing is kept
on it, whatever the seeded laying did (drop_keys(), FIX.439).

    python3 -m bake.side_frames --map MAP [--edges FILE] [--out FILE]     the report over data/world (with --out, side_pieces.bin with frames)
"""
from __future__ import annotations

import json
import math
import os
import struct
import sys
from collections import Counter, defaultdict

import numpy as np

from bake import way_records
from bake import coarse_bodies as cb
from bake import grid
from bake import side_city
from bake import city_ring
from bake import side_hand
from bake import side_compose as sc
from bake import side_kits as sk
from bake import side_small
from bake import side_checks
from bake import side_bodies as sb

from bake.grid import LEVEL_HEIGHT  # noqa: E402  (FIX.800: the one home; Grid.LEVEL_HEIGHT: a storey's step)
SIDES = ("west", "north", "east", "south")     # Grid.SIDES: the order of a room row's wall letters
COURSE = "-"                  # FrameGeometry.LETTER: the land's course on the side
RING = "r"                    # FrameGeometry.LETTER: the side a palisade ring stands on (rings_of())
KIT = "k"                     # FrameGeometry.LETTER's default: the room's kit walls it (wall_of(): kit_cave, kit_building, kit_stone)
ALOFT = "a"                   # FrameGeometry.LETTER: a room up a tree (RoomFacts.canopy_of()): its side is the tree's canopy at the platform (D2b)
DROP = "drop"                 # the header's `held` for a side with no floor either side (over_drop()): the deathtrap's hole shows it, the client stands down
LAID = (COURSE, ALOFT)        # the letters whose closed sides the land's code composes and lays (a tree room's: side_canopy.lay())
FULL = 0.999                  # a room at its cell's full size (MapLayout.RECT_EPSILON)
PER = grid.FINE              # ground points a cell, as height_fine
MARGIN = 2                    # cells of flat ground round a storey's rooms
SPREAD = 2 * PER              # points a room's floor reaches past its rectangle (the lower of two wins)
DECK_PAST = 0.25              # cells (4 units, past side_kits.FLOOR_IN): an upper deck's floor reaches this far past its rooms (flat_ground())
STOREY_SIDES = COURSE * 4     # a world room's sides off storey 0, each the land's course letter: a side with kit facts gets its kit walls (kit_edge()), the rest its course (world_storeys())
COURSE_KINDS = ("closed", "void")
WAY_KINDS = ("opening", "drawn")
KIT_WAY_KINDS = sk.WAY_KINDS  # a way through a kit wall (KitFace.WALLED_KINDS but closed): the kit's doorway, gap or mouth (S3.3 C)
ROW = ("west", "south", "width", "height", "storey", "floor", "scale", "walls", "sky", "terrain", "water", "opens")   # frame_land.ROW (FEAT.231 A)
PLANK = "plank"               # a hand's stated leaf (MapPresentation.stated_leaf(), the edge bake's door `leaf_said`) that stands in a plain wall
PLANK_WALL = (0.6, 4.4)       # the plain wall's depth and height round a plank door: as the kit walls it meets (FIX.133)
PLANK_GAP = 1.2               # half the gap the plain wall leaves about the side's middle
PLANK_OVER = 2.5              # the gap's head: the plain wall closes over it up to PLANK_WALL's height


def rect_of(row):
    """A room row's rectangle on side_compose's lattice [west, south, east, north] (a cell c of the layout spans [c - 0.5, c + 0.5); the
    lattice corner of cell c is c's south-west)."""
    w, s = float(row[0]) + 0.5, float(row[1]) + 0.5
    return (w, s, w + float(row[2]), s + float(row[3]))


SURFACE_WATER = tuple(t for t in cb.WET_TERRAINS if t not in sb.UNDER_WATER)     # FIX.793 r8b: a room whose water is drawn at its floor (room_floors: "UNDERWATER keeps its bottom"): T9 keeps a frame's pieces out of it; an underwater room's walls stand on its bottom, under the water as the room is (a sunken wreck's hold, 116554 S)


def flat_ground(rooms, deck=0, land=None, storey=0):
    """The storey's ground as side_pieces.Ground: each room's floor under its rectangle, spreading SPREAD points past it (the lower floor where
    two reach), beyond that the frame's own land (`land`, bake/frame_land.py's Land of a frame with storeys, FEAT.231: off storey `storey`'s
    level), the lowest floor where the frame has none. Rooms stacked in one cell (coarse_bodies.decks_of()): the floor of deck `deck`'s room wins under its
    rectangle, so that deck's walls stand on their own floor (FEAT.67 S3.4 C1b: 110120's walls over 119851 in Rivendell stood on the lower floor).
    Its `closed` (side_water.WATER, PIT; FIX.418) marks, under the room that wins there, a water room (SURFACE_WATER) and a deathtrap
    (never drawn: a hole with no floor, the falls among them): the map's facts, as the land's water sheet and chasms are, so T9 and the footing
    keep a frame's pieces dry and off the drop."""
    from bake import side_pieces as sp
    from bake import side_water as sw
    xs = [r["rect"][0] for r in rooms.values()] + [r["rect"][2] for r in rooms.values()]
    ys = [r["rect"][1] for r in rooms.values()] + [r["rect"][3] for r in rooms.values()]
    west, east = int(math.floor(min(xs))) - MARGIN, int(math.ceil(max(xs))) + MARGIN       # ground cells (centres), lattice corner c - 0.5
    south, north = int(math.floor(min(ys))) - MARGIN, int(math.ceil(max(ys))) + MARGIN
    wide, deep = east - west + 1, north - south + 1
    grid = np.full((deep * PER, wide * PER), np.nan)
    closed = np.zeros(grid.shape, np.uint8)
    px = (west - 0.5) + (np.arange(wide * PER) + 0.5) / PER + 0.5         # the points on the lattice
    py = (north + 0.5) - (np.arange(deep * PER) + 0.5) / PER + 0.5
    for rid in sorted(rooms, key=lambda r: (rooms[r].get("deck", 0) == deck, -rooms[r]["floor"])):   # the lower floor last: it wins where two touch
        x0, y0, x1, y1 = rooms[rid]["rect"]
        cols = (px >= x0) & (px <= x1)
        rows = (py >= y0) & (py <= y1)
        grid[np.ix_(rows, cols)] = rooms[rid]["floor"]
        closed[np.ix_(rows, cols)] = sw.PIT if rooms[rid].get("deathtrap") else sw.WATER if rooms[rid].get("terrain") in SURFACE_WATER else 0
    if deck > 0:        # FIX.793 r6 ("two storeys keep their own walls"): round an upper deck's rooms, as far as a side reads a floor beside its line
        own = [rid for rid in sorted(rooms) if rooms[rid].get("deck", 0) == deck]       # (side_kits.FLOOR_IN), the ground is its floor: its walls stand
        for rid in sorted(own, key=lambda r: rooms[r]["floor"]):                         # on it, never drawn down over the storey under it, whose own
            x0, y0, x1, y1 = rooms[rid]["rect"]                                          # walls (the lower deck's pass) close the face under it
            cols = (px >= x0 - DECK_PAST) & (px <= x1 + DECK_PAST)
            rows = (py >= y0 - DECK_PAST) & (py <= y1 + DECK_PAST)
            grid[np.ix_(rows, cols)] = np.fmax(np.nan_to_num(grid[np.ix_(rows, cols)], nan=-np.inf), rooms[rid]["floor"])
        for rid in sorted(own, key=lambda r: -rooms[r]["floor"]):        # its own rooms keep their own floors (the lower last, as above)
            x0, y0, x1, y1 = rooms[rid]["rect"]
            grid[np.ix_((py >= y0) & (py <= y1), (px >= x0) & (px <= x1))] = rooms[rid]["floor"]
    for _ in range(SPREAD):
        if not np.isnan(grid).any():
            break
        pad = np.pad(grid, 1, constant_values=np.nan)
        near = np.fmin.reduce([pad[:-2, 1:-1], pad[2:, 1:-1], pad[1:-1, :-2], pad[1:-1, 2:]])
        grid = np.where(np.isnan(grid), near, grid)
    if land is not None:
        grid = np.where(np.isnan(grid), land.at_points(west, north, grid.shape) - storey * LEVEL_HEIGHT, grid)
    low = min(r["floor"] for r in rooms.values())
    grid = np.where(np.isnan(grid), low, grid)
    ground = sp.Ground(grid.astype(np.float32), west, north, wide, deep, PER)
    ground.closed = closed if closed.any() else None
    ground.land_wet = land.water_points(west, north, grid.shape) if land is not None else None     # the frame land's sea and bodies (city_ring.open_shore())
    return ground


def letters(frame_rooms, rid):
    row = frame_rooms.get(rid)
    return row[7] if row is not None and len(row) > 7 else ""


def row_sky(frame_rooms, rid):
    row = frame_rooms.get(rid)
    return row[ROW.index("sky")] if row is not None and len(row) > ROW.index("sky") else ""


def course_edge(e, frame_rooms, here):
    """Whether closed or void edge `e` is a course of this storey's rooms: every face is a room of `here` and its side's letter is COURSE or ALOFT
    (a room up a tree: side_compose makes the side its canopy, side_canopy.lay() at the platform, the room's floor in the frame)."""
    if e.get("kind") not in COURSE_KINDS or e.get("dir_a") not in cb.SIDES or e.get("through"):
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
    if e.get("dir_a") not in cb.SIDES or e.get("through") and e.get("kind") in COURSE_KINDS:
        return None         # a way through open ground (EdgeWays R2: a road, water) in a kit wall is laid as the land lays it, its doorway or gap (S4b B11)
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
    if not way_edge(e, here) or e.get("dir_a") not in cb.SIDES or e.get("through") and not e.get("across") and not sc.open_framed(e) and not sc.coursed(e):
        return False
    return all(not room or (side in SIDES and letters(frame_rooms, room)[SIDES.index(side)] == COURSE) for room, side in faces(e))


def field_way(e, here):
    """Whether way `e` (an opening or a drawn way) crosses a stone side between two open rooms of this storey (side_kits.decide() 'field': the low
    field wall, a course here as on the land, Q2): framed by the land's code as any way through a course, its gate in the course (S4b B11); a way
    out of the frame on its one face too (side_portals.py, S4c C1)."""
    return way_edge(e, here, "field") and bool(e.get("b") or e.get("across")) and e.get("dir_a") in cb.SIDES \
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
    no kit module, so the room's door path is the plain wall's, not a kit arch's."""
    from bake import side_pieces as sp
    r = world["rooms"][room]
    p, q = cb.corners_of(r, side)
    p, q = min(p, q), max(p, q)
    g = sp.Geo(key, sp.plan_to_world(p), sp.plan_to_world(q), cb.SIDES[side], -PLANK_WALL[0] / 2.0, PLANK_WALL[0] / 2.0, sc.run_course(key, 1, 1.0))
    rec = sk.record(world, {"key": key, "a": room, "kit_a": facts})       # FIX.793 T2: the face's kit through the one resolver (file_of(), as parapet()); a face with none stops the bake (NoKit), never a default pack
    mesh = sk.mesh_name(sk.file_of(rec["family"], sk.WALL, rec["faces"]["a"], key, "a", 0)) + ":box"
    look = sk.look_of([str(facts.get("palette") or ""), facts.get("saturation", -1.0), "", list(facts.get("tint") or [1.0, 1.0, 1.0])])
    yaw, floor, mid = math.atan2(g.nx, -g.ny), float(r["floor"]), g.L / 2.0
    out = []
    for lo, hi, foot, tall in ((0.0, mid - PLANK_GAP, 0.0, PLANK_WALL[1]), (mid + PLANK_GAP, g.L, 0.0, PLANK_WALL[1]),
                               (mid - PLANK_GAP, mid + PLANK_GAP, PLANK_OVER, PLANK_WALL[1] - PLANK_OVER)):
        out.append(sk.piece(sp, g, mesh, sk.PLAIN, (lo + hi) / 2.0, 0.0, hi - lo, tall, yaw, look, 1, floor + foot, foot > 0.0))      # the slab over the gap is lifted: T1 and T3 ask it as a lintel
    return out


def storey_decks(base, frame_rooms, rids):
    """The decks of one storey of a frame (coarse_bodies.decks_of(): rooms stacked in one cell a wall's height apart), lowest first."""
    return sorted({r["deck"] for r in cb.decks_of(storey_rooms(base, frame_rooms, rids)).values()}) or [0]


def storey_world(base, frame_rooms, rids, models=()):
    """The world of one storey of a frame: its rooms with their rectangle, floor and the map's facts (terrain, words, region), a room drawn smaller
    than its cell with its `scale` (world["scales"]: its sides on its own rectangle at its scale, bake/side_small.py, FEAT.210 step 2); `models`
    the faces ("room:dir") the frame's way-in models stand on (side_bodies.model_of()); `aloft` its rooms up a tree (the export's letter ALOFT, the one
    canopy rule RoomFacts.canopy_of(): side_canopy.platform_of())."""
    rooms = storey_rooms(base, frame_rooms, rids)
    world = cb.make_world(rooms, filler=base["filler"], regions=base["biomes"])
    world.update(hill=set(base.get("hill") or ()) & set(rooms), plates={}, landforms={}, town_cells=set(),
                 scales={rid: r["scale"] for rid, r in rooms.items() if "scale" in r},      # FEAT.210 step 2: drawn smaller than their cell, laid at their scale
                 aloft={rid for rid in rooms if ALOFT in letters(frame_rooms, rid)}, models=frozenset(models), framed=True,
                 over={r: k for r, k in (base.get("over") or {}).items() if r in rooms},     # the rooms a model stands over, of the whole table (lay(), table_rooms())
                 buildings=base.get("buildings") or {},      # their buildings, of the whole table (a building's rooms in other storeys too, FIX.768)
                 model_paths=base.get("model_paths") or {},
                 way_sides=base.get("way_sides") or {},       # FIX.793 S3: the windows its ways open at (side_compose.window_for())
                 open_world=bool(base.get("open_world")),      # the world's storeys off 0 (world_storeys(): the land pass's world) keep no kit wall but a model's inside (FEAT.271 step 5)
                 underground=frozenset(rid for rid in rooms if row_sky(frame_rooms, rid) == "underground"))   # under the rock: no window panels (side_kits.solid_under_rock())
    if base.get("city_rooms") is None:
        base["city_rooms"] = frozenset(side_city.city_rooms(base))
    world["city_rooms"] = base["city_rooms"]      # its settlements' rooms too (the base's landmarks): a side touching one is a city's (S4c C5)
    world["hand_sides"] = base.get("hand_sides") or {}    # the hand's lines (side_hand.hand_sides()): side_compose and the ring read them in a frame too
    world["sea_cliffs"] = base.get("sea_cliffs") or set()
    world["frame_rows"], world["frame_facts"] = frame_rooms, base["rooms"]    # every storey's rows and the map's facts: a battlement room's storey, sky and what lies beyond its sides (bake/battlements.py)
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


def rest_key(room, side, i):
    """The pseudo side of room `room`'s own wall on its side `side` past the stretches its ways share (rests()): "rest:<side>/<room>#<i>", shown with
    `room` (SidePieces.rooms_of())."""
    return "rest:%s/%s#%d" % (side, room, i)


REST_LEAST = 0.01             # cells: a rest shorter than this is a rounded rectangle's sliver (117719's 0.001 at Bree), nothing stands on it


def rests(here, rects, edges, deck=0, city=frozenset()):
    """The closed edges of a storey's rooms' own walls past their ways (FIX.417): a room wider than a cell met by fewer rooms across than its side is
    long has an edge per room across, each on the stretch the two share (coarse_bodies.stretch_of()), and the rest of the side, where no edge stands,
    is the room's own wall or course by its side's letter, as a side with no way (a closed edge with no room across): one edge per stretch left,
    keyed rest_key(), with the room's face facts (kit, closure) and its `stretch`. Stretches are read on `here`'s rooms, as the laying reads them;
    `rects` the storey's rooms' rectangles (a side met by a room of another deck has no rest: that room's own); `edges` the edges
    of `here`'s rooms; none on a side whose edge is a city's (`city`). The stretches of one line are the edges on it whichever room's they are (a room across with no way here has its own)."""
    geo = {rid: dict({"rect": r}, **({"scale": here[rid]["scale"]} if "scale" in here[rid] else {})) for rid, r in rects.items() if rid in here}  # as the laying reads a stretch
    lines, mine = defaultdict(list), defaultdict(list)    # (fixed coordinate index, value) -> [(lo, hi, deck)]; (room, side) -> [(lo, hi, edge)]
    for e in edges:
        st = cb.stretch_of(geo, e) if e.get("dir_a") in cb.SIDES else None
        if st is None:
            continue
        (p, q), k = st, 1 if e["dir_a"] in ("north", "south") else 0
        lines[(k, round(p[k], 4))].append((p[1 - k], q[1 - k], edge_deck(here, e), e))
        for room, side in faces(e):
            if room in geo and side in cb.SIDES:
                r, t = sorted(cb.corners_of(geo[room], side))
                on = abs(r[k] - p[k]) < 1e-6 and side in (("north", "south") if k == 1 else ("east", "west")) \
                    and min(q[1 - k], t[1 - k]) - max(p[1 - k], r[1 - k]) > 1e-6
                mine[(room, side)].append((p[1 - k], q[1 - k], e) if on else (r[1 - k], t[1 - k], e))     # a long way: the face's whole side
    out = []
    for rid in sorted(here):
        if here[rid].get("deck", 0) != deck or rid not in geo:
            continue
        for side in SIDES:
            p, q = sorted(cb.corners_of(geo[rid], side))
            k = 1 if side in ("north", "south") else 0
            own = mine.get((rid, side)) or []
            if not own or any(x[2]["key"] in city for x in own):
                continue
            if any(o not in here for x in own for o in (x[2].get("a"), x[2].get("b")) if o in rects):
                continue                                      # a side met by a room of another deck: that room's own
            spans = [(lo, hi) for lo, hi, _ in own] + [(lo, hi) for lo, hi, d, o in lines.get((k, round(p[k], 4)), ()) if d == deck and not under(here, rid, o)]
            cover = sorted((max(lo, p[1 - k]), min(hi, q[1 - k])) for lo, hi in spans if min(hi, q[1 - k]) - max(lo, p[1 - k]) > 1e-6)
            at, left = p[1 - k], []
            for lo, hi in cover:
                if lo - at > REST_LEAST:
                    left.append((at, lo))
                at = max(at, hi)
            if q[1 - k] - at > REST_LEAST:
                left.append((at, q[1 - k]))
            face = own[0][2]
            f = "a" if face.get("a") == rid and face.get("dir_a") == side else "b"
            for i, (lo, hi) in enumerate(left):
                st = [[lo, p[1]], [hi, p[1]]] if k == 1 else [[p[0], lo], [p[0], hi]]
                rest = {"key": rest_key(rid, side, i), "a": rid, "dir_a": side, "kind": "closed", "kind_by": "the room's own wall past its ways (FIX.417)",
                        "stretch": st, "rest": face["key"]}
                for name in ("kit", "closure", "outdoors"):
                    if face.get(name + "_" + f) is not None:
                        rest[name + "_a"] = face[name + "_" + f]
                if rest.get("kit_a"):
                    rest["side_kit"] = rest["kit_a"].get("face_kit")
                out.append(rest)
    return out


def over_drop(here, e):
    """Whether every face of edge `e` is a deathtrap of the storey's rooms `here` (never drawn: a hole, flat_ground()'s PIT) or nobody, one at least a
    deathtrap: no floor either side of the line, nothing for a piece to stand on or to close (FIX.418)."""
    rooms = [room for room, _ in faces(e) if room]
    return bool(rooms) and all(room in here and here[room].get("deathtrap") for room in rooms)


def drop_keys(course, sides, edge_of, here, listed=frozenset(), held=None):
    """The course keys of a storey that are the drop's (DROP): a composed course (its record has a blocker, no plate) whose edge is over_drop(),
    not a city's or interface side nor a model's room. Decided from the map alone, before and whatever the laying: no piece is kept on such a
    side, so whether it shows the drop never rests on where the seeded stones happened to fall (FIX.439: a taller wall's draws turned two such
    sides from a stray stone into the drop and one back)."""
    held = held or {}
    out = set()
    for key in course:
        rec = sides.get(key) or {}
        if "blocker" in rec and not rec.get("plate") and key not in listed and held.get(key) != "model" and key in edge_of \
                and over_drop(here, edge_of[key]):
            out.add(key)
    return out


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
    from bake import side_pieces as sp
    return sp.leaf_way(world, e) and way_left(e, frame_rooms) != RING_HELD


def lay_storey(base, frame_rooms, rids, edges_of, city=frozenset(), deck=0, models=(), own=None, land=None):
    """One deck of one storey of a frame (storey_decks(): rooms stacked in one cell a wall's height apart each have their own sides, laid on their own
    floor): compose and lay its course sides and its kit walls. None where it has neither, else the side_pieces result, its
    pieces only on those edges, with `course` (course keys, a stone side's field wall among them), `kit` (kit wall keys: closed sides and ways
    through them), `client` (kit-faced keys another pass lays: the faced room is in another storey, frame or the land; no record here), `ways` (ways through courses framed, D1) and `plank` (face keys of a plank
    door's wall, plank_pieces()). `city`: keys the land's pass lists as a city's or its interface (no piece). `models`: the frame's way-in models.
    `own`: the keys the land's pass gives the city itself (side_city.own_keys(): its outer walls, gates and entrances, S4b B6), `city` when None."""
    from bake import side_pieces as sp
    world = storey_world(base, frame_rooms, rids, models)
    world["city_own"] = frozenset(city if own is None else own)     # the land's answer: the storey holds only its own rooms (S4b B6)
    world["town_edge"] = base.get("town_edge")                        # the towns' stated edges (side_city.town_edges())
    world["ring"] = base.get("ring")                                  # the towns and their ring's kind (city_ring.towns(), FIX.535)
    ring_sides = city_ring.outline(world["ring"])
    here = world["rooms"]
    if not here:
        return None
    seen, chosen, course, kit, client, ways, planks = set(), [], set(), set(), set(), set(), {}
    own = [sc.void_way(e) for rid in sorted(here) for e in edges_of.get(rid, ())]      # a void face with an exit is a way of its face (FIX.833)
    world["ring_edges"] = [e for e in own if edge_deck(here, e) == deck]      # FIX.535: the ring reads every edge of the storey's rooms (a way out to the land is its gate)
    world["storey_edges"] = own                # decision 10: the ways of every deck of the storey (a cellar's door under the ring, city_ring.shared_ways())
    for e in own + rests(here, {rid: rect_of(frame_rooms[rid]) for rid in rids}, own, deck, city):
        if e["key"] in seen or edge_deck(here, e) != deck:
            continue
        seen.add(e["key"])
        plank = plank_face(e, here)
        if plank:
            planks[face_key(*plank[:2])] = (plank_pieces(world, plank[0], plank[1], plank[2], face_key(*plank[:2])), plank_look(e))
            continue
        how = kit_edge(world, e)
        if (e.get("kind") in COURSE_KINDS or sc.hand_bordered(world, e) or sc.hand_walled(world, e)) and e["key"] not in city and side_hand.hand_of(world.get("hand_sides"), [(r, None, d) for r, d in faces(e) if r]):
            course.add(e["key"])        # a hand line decides the side over the room's kit wall (MAPEDIT.914: the Rocky Crag's cave walls); over the layout hand's border-off too (Fable's call C)
        elif how == "lay" and e["key"] not in city:
            kit.add(e["key"])
        elif e.get("kind") in COURSE_KINDS and (how == "field" or how is None and (course_edge(e, frame_rooms, here) or city_ring.lettered(e, ring_sides, here))):
            course.add(e["key"])        # a palisaded settlement's lettered side too: the ring is its pieces (city_ring.plan_ring(), FIX.535)
        elif how == "client":
            one = sk.lone_face(world, e, way=True) if e["key"] not in city else None      # S4 B2: the faced room's wall alone (its face key where the room across keeps its side); S4b B11 its way too
            if not one:
                client.add(e["key"])        # FIX.799 E4: a face whose kit wall another pass lays (its faced room in another storey, frame or the land): no record here; held_rows() fails one no pass lays
                continue
            else:
                kit.add(one["key"])
        elif not way_edge(e, here, how):
            continue
        elif e["key"] not in city and (how is None and course_way(e, frame_rooms, here) or how == "field" and field_way(e, here) or seat_way(world, e, frame_rooms)):
            ways.add(e["key"])        # FIX.907: a way with a leaf is framed by the pass of its face, its seat course with it (seat_way())
        chosen.append({k: v for k, v in e.items() if k != "coarse"})
    kept = course | kit | ways
    if not kept and not planks:     # nothing to lay; a way chosen here still has its row (a tree room's door out: `aloft`) and its corridor
        left_ways = {e["key"]: way_left(e, frame_rooms) for e in chosen if e.get("kind") in WAY_KINDS}
        corridors = sp.flagged_ways(world, [e for e in chosen if e["key"] in left_ways], {})      # FIX.833: the window of each flagged way, nothing laid in it
        return dict(empty_result(), open_ways=left_ways, way_checks={k: sp.way_row(w, ()) for k, w in corridors.items()}) if left_ways else None
    composed = sc.compose(world, chosen)
    doc = {"sides": composed["sides"], "runs": composed["runs"]}
    ground = flat_ground(here, deck, land, int(frame_rooms[rids[0]][4]) if rids else 0)
    result = sp.run(world, chosen, doc, ground)
    edge_of = {e["key"]: e for e in chosen}
    # FIX.532: a side with no exit beside a town left the interface (side_city.interface_keys()) for its own closure; one over a drop (a
    # deathtrap's fall, never drawn: Tharbad's Off the Tower-roof 11585, 11587, 11588) stays on it, nothing laid as before: it would join
    # the `drop` row of T0's listing, which only falls (tests/side_unlisted_ratchet.json) and moves by the user's word alone.
    drops = drop_keys(course, doc["sides"], edge_of, here, set(result["city"]) | set(result["interface"]), result["held"])
    beside = drops & (side_city.near_keys(world, chosen) - side_city.city_keys(world, chosen))
    result["interface"], drops = list(result["interface"]) + sorted(beside), drops - beside
    result["pieces"] = {k: ps for k, ps in result["pieces"].items() if (k in kept or k.startswith("ring:")) and k not in drops | beside}       # a way out of a course's run is the room's: none laid, none checked
    result["failures"] = {t: [f for f in fs if f[0] in kept and f[0] not in drops] for t, fs in result["failures"].items()}
    # T7/T8 for the ways the frame lays (a kit wall's way with its pieces); one left to the room (in another way's line) is the room's
    for key, (ps, _look) in planks.items():         # a plank door's wall: the gap at the side's middle, the room's leaf in it (a door, not a model's);
        result["pieces"][key] = ps                  # laid before the checks, so T3 asks its way as every other (FIX.833 hole 2c: its head slab stood unasked)
    result = sp.verify(result, world, [e for e in chosen if result["pieces"].get(e["key"]) or e.get("kind") not in WAY_KINDS + ("open",)], doc, ground)
    result["entrances"] = {k: v for k, v in (result.get("entrances") or {}).items() if k in kit | ways and result["pieces"].get(k)}
    for key, (_ps, look) in planks.items():
        result["entrances"][key] = [0.0, round(2.0 * PLANK_GAP, 3), "door", "", look]
    result["land"] = []
    # S4 B4: a twin (two rooms on one cell line, side_compose's `same_as`) shows its twin's pieces laid here, as on the land (K2's `held`)
    kept_holds = {k: v for k, v in result["held"].items() if v in ("model", sp.stretches.HELD)}     # a model's room keeps its "model" hold (side_small.under_model()); a line another key lays keeps "stretch" (FIX.793 S4a)
    result["held"] = {**kept_holds, **sp.stretches.twin_holds(world, doc["sides"], {e["key"]: e for e in chosen if e.get("kind") in COURSE_KINDS},
                                                              set(result["city"]) | set(result["interface"]), result["pieces"], None, kept_holds, result.get("ceded"))}
    result["failures"]["T0"] = [f for f in result["failures"]["T0"] if not str(f[1]).startswith("held ")] + sp.unproven_holds(result, world, chosen)      # B5: the holds as final here
    result["city"] = [k for k in result["city"] if k in kept]
    result["interface"] = [k for k in result["interface"] if k in kept]
    result["interface"] += sorted(k for k in kept - set(result["interface"]) if (doc["sides"].get(k) or {}).get("same_as") in result["interface"]
                                  and not result["pieces"].get(k))       # a twin on an interface side's line: nothing, as its twin (S4c C5)
    corridors = result["ways"]       # run()'s corridors of the ways (side_stretches.way_spans()): `ways` below is the keys' list
    result["course"], result["kit"], result["client"], result["ways"], result["plank"] = sorted(course), sorted(kit), sorted(client), sorted(ways), sorted(planks)
    result["open_ways"] = {e["key"]: way_left(e, frame_rooms) for e in chosen if e.get("kind") in WAY_KINDS and e["key"] not in kept | set(planks)}
    listed = set(result["city"]) | set(result["interface"])
    sides = result.get("sides") or doc["sides"]          # the records run() laid (a plate's course, a kit_client's own wall: FIX.799 E4)
    empty = []
    for key in sorted(kept):
        rec = sides.get(key) or {}
        twin = rec.get("same_as")
        if key in drops:
            result["held"][key] = DROP         # FIX.418/439: no floor either side (a deathtrap's, or nobody): nothing laid, the drop shows it
            result.setdefault("open_by", {})[key] = DROP        # FIX.799 E4: its decider (over_drop()) states why nothing closes it
            continue
        if result["pieces"].get(key) or (twin and result["pieces"].get(twin)) or key in listed or result["held"].get(key) in ("model", sp.stretches.HELD):
            continue
        if key in ((result.get("ring") or {}).get("tower_sides") or ()):
            continue        # FIX.540: a gate tower stands over it (city_ring.tower_spans(), in_tower()): the tower is its wall
        if rec.get("reason") == sc.UNSTATED:
            result["held"][key] = sc.UNSTATED     # Fable E1: nothing states a closure here (side_compose.unstated()): nothing laid, its row says so
            continue
        empty.append(key)
    # FIX.799 E4: no key is "kept by the room's builders" (the old `left`, held frame_left, which the client stood down for): each key that laid
    # nothing gets the reason that is true, or fails T0
    owned_by = sp.stretches.edges_of(edge_of, dict(result["pieces"], **{k: () for k in empty}))
    for key in empty:
        rec, e = sides.get(key) or {}, edge_of.get(key) or {}
        if key in ways or "entrance" in rec or e.get("kind") in WAY_KINDS:
            result["open_ways"][key] = way_left(e, frame_rooms)       # a way that frames nothing: open ground (WAY, side_checks.is_way())
        elif rec.get("reason") in sp.chk.HOLD_PROOFS:
            result["held"].setdefault(key, rec["reason"])      # its own reason is its row (fall_air ..., hand_unlaid), proven by HOLD_PROOFS
            continue
        elif sp.stretches.covered(here, owned_by, result["pieces"], key, sp.chk.COVER_MOST, corridors, (), result.get("joined")):
            result["held"][key] = sp.stretches.HELD        # the other keys' courses on its line close it (COVERED)
        else:
            result["failures"]["T0"].append((key, "no piece"))      # nobody would draw it
    result["composed"] = doc["sides"]
    return result


def lay(map_path, table, overlays_dir, city=frozenset(), town=None, edges=None, land=None, memo=None):
    """Every frame's storeys with course sides or kit walls: [{"frame", "storey", "result"}], sorted by frame and storey. `city`: the keys the land's
    pass lists as a city's own or its interface (the city draws its outer walls, gates and entrances, S3.2 and S4b B6: no piece there); `town`
    the towns' stated edges (side_city.town_edges(), read from the map when None); `edges` the land pass's edges (side_portals.split(): a way
    between two frames as its two faces, each laid in its own frame, S4c C1), the table's when None. `land`: (the folder whose world water
    names a body's kind, the folder frame_land.bin is written into or None, the land pass's world rooms): the frames' own land is made first
    (bake/frame_land.py, FEAT.231 B), and a storey's ground past its rooms is that land."""
    frames = table.get("frames") or {}
    if not frames:
        return []
    ids = {rid for f in frames.values() for rid in f["rooms"]}
    base = cb.load_world(map_path, {rid: 0.0 for rid in ids}, overlays_dir, land_dir=land[0] if land else None)
    base["town_edge"] = side_city.town_edges(map_path, overlays_dir) if town is None else town
    base["over"] = side_small.table_over(table)        # a frame's model rooms, as the land's (a portal's room may lie in another storey)
    base["buildings"] = side_small.table_buildings(table)      # their buildings, of the whole table (FIX.768: a storey's stair may lie in another part)
    base["model_paths"] = table.get("models") or {}     # their models' files: a model's drawn footprint (side_small.model_boxes(), decision 9 by spans)
    base["way_sides"] = way_records.sides(table)        # every way's window (FIX.793 S3: the edge step's rows), as the land's plan reads them
    base["hand_sides"] = side_hand.hand_sides(overlays_dir)     # the hand's lines decide a frame's sides as the land's (MAPEDIT.750, 914: they were read on the land only)
    base["sea_cliffs"] = side_hand.sea_cliffs(map_path, overlays_dir)
    lands = None
    if land is not None:
        from bake import frame_land
        lands = frame_land.run(table, base["rooms"], land[0], land[2], land[1], overlays_dir, memo)      # `memo`: side_keys.Memo (make_all())
    return lay_frames(base, table, city, edges, lands, memo)


def lay_frames(base, table, city=frozenset(), edges=None, lands=None, memo=None):
    """lay() on `base`, a world (coarse_bodies.make_world()) holding the frames' rooms with the map's facts (terrain, name, text, region); `lands`
    {frame: frame_land.Land}."""
    frames = table.get("frames") or {}
    ids = {rid for f in frames.values() for rid in f["rooms"]}
    base["ring"] = city_ring.towns(table, base["rooms"], base.get("town_edge"))      # FIX.535: the towns' rings, one owner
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
              "edges_of": edges_of, "city": city, "own": None, "lands": lands or {}}
    out = lay_storeys(base, common, jobs, memo)
    if out:     # a side the ring stands on, with no piece of its own, is the ring's: its row (the palisade half a cell out, city_ring.plan_ring())
        drawn = {k for f in out for k, ps in f["result"]["pieces"].items() if ps}
        out[0]["result"].setdefault("held", {}).update({k: RING_HELD for k in sorted(ringed_sides(table) - drawn)})
    out.sort(key=lambda f: (f["frame"], f["storey"], f["deck"]))
    return out


def off_storey(rows):
    """{room: storey} of heights.json's `rows` the story keeps off storey 0 (bake/spaces.py off_land()): the world's rooms the land's pass lays
    nothing of (FIX.411), laid by world_storeys()."""
    return {str(rid): int(row["storey"]) for rid, row in rows.items() if int(row.get("storey") or 0) != 0}


def world_storeys(world, storeys, edges, taken=frozenset(), own=frozenset()):
    """The kit walls of the world's rooms off storey 0 (FEAT.67 S4 B2: a cellar, a cave under the land, an attic or an upper floor): laid as a frame's
    storey is (lay_storey(): side_kits' walls back to back, corner posts, a way through with its doorway and entrance row), each storey and deck on its
    rooms' own floors, their pieces in the world's frame at that storey (frame "", a tile row [tx, ty, first, count, 0, storey]; z off the storey's
    level, as a frame's). `world`: the land pass's world (each room where the game draws it, cb.drawn_at(), at its drawn floor; a room drawn smaller
    than its cell at its `scale`, FEAT.210 step 2); `storeys` {room: storey} (off_storey()); `taken`: keys another drawer has (the land
    pass's pieces and lists, a city's and its interface; `own` the city's own of them, side_city.own_keys()). Rooms up a tree are the land pass's canopy. Courses are not laid here (no room of the
    world's has a frame's course letter): a course side off storey 0 keeps its reason."""
    from bake import side_pieces as sp
    aloft = world.get("aloft")
    aloft = sp.cn.aloft_rooms() if aloft is None else aloft
    rooms = {}
    for rid, storey in storeys.items():
        room = world["rooms"].get(rid)
        if room is None or rid in aloft:
            continue
        x0, y0, x1, y1 = room.get("rect") or (room["x"], room["y"], room["x"] + 1, room["y"] + 1)
        rooms[rid] = [x0 - 0.5, y0 - 0.5, x1 - x0, y1 - y0, storey, float(room["floor"]) - storey * LEVEL_HEIGHT, float(room.get("scale", 1.0)), STOREY_SIDES]
    edges_of = defaultdict(list)
    for e in edges:
        for face in (e.get("a"), e.get("b")):
            if face in rooms:
                edges_of[face].append(e)
    by_storey = defaultdict(list)
    for rid, row in rooms.items():
        by_storey[row[4]].append(rid)
    jobs = [("", storey, deck, by_storey[storey]) for storey in sorted(by_storey) for deck in storey_decks(world, rooms, by_storey[storey])]
    common = {"rooms": {"": rooms}, "models": {"": world.get("models") or ()}, "edges_of": edges_of, "city": frozenset(taken), "own": frozenset(own)}
    return lay_storeys(world, common, jobs)


def lay_storeys(base, common, jobs, memo=None):
    """[{"frame", "storey", "deck", "result"}] of lay_storey() for each (frame, storey, deck, rooms) of `jobs` with a result, in their order;
    `common` the frames' rows and models by frame, edges_of, city and own. The storeys are independent of one another (each composes and lays its
    own world): with BAKE_JOBS > 1 they run in a fork pool (bake/ctx.py pmap_shared: `base` and `common` set before the fork, only the jobs
    pickled), the same results as one after another. Each storey is laid against a look list of its own (side_kits.LOOKS) and renumbered in
    job order, its prop depths (side_kits.PROPS) and the model sizes it read registered here, pooled or not (storey_alone()). `memo`: a
    bake.side_keys.Memo: a storey from the piece store where its view (storey_view()) is the same."""
    from bake import ctx
    if base.get("city_rooms") is None:          # storey_world()'s one lazy fact of the base, made once before any fork
        base["city_rooms"] = frozenset(side_city.city_rooms(base))
    shared = dict(common, base=base)

    def compute(js):
        workers = ctx.machine_jobs() if len(js) >= 8 else 1
        if workers > 1:
            return list(ctx.pmap_shared(_pooled_storey, js, workers, shared))
        return [storey_alone(shared, job) for job in js]
    if memo is None:
        packed = compute(jobs)
    else:
        from bake import side_keys
        keyed = {job_key(job): job for job in jobs}
        common_view = side_keys.canon({"base": {k: v for k, v in base.items() if k != "rooms"}, "facts": base.get("rooms")})       # a model's size: memo.models_changed()
        frames = {}      # a frame's part of its storeys' views, made once a frame (a city's hundreds of rooms in each of its storeys)
        got = memo.by_view("frame_storeys", {k: storey_view(shared, job, frames) for k, job in keyed.items()},
                           compute_many=lambda keys: dict(zip(keys, compute([keyed[k] for k in keys]))), common=common_view)
        packed = [got[job_key(job)] for job in jobs]
    results = []
    for result, looks, props, models, kits in packed:
        sk.PROPS.update(props)
        sk._BOXES.update(models.get("boxes") or {})
        side_small._BOUNDS.update(models.get("sizes") or {})
        results.append(renumber_looks(result, looks, kits))
    return [{"frame": fid, "storey": storey, "deck": deck, "result": result} for (fid, storey, deck, _), result in zip(jobs, results) if result is not None]


def job_key(job):
    fid, storey, deck, _ = job
    return "%s|%s|%s" % (fid, storey, deck)


def storey_view(shared, job, frames=None):
    """What lay_storey() reads of one job beyond the base (lay_storeys()' common view): its frame's rows, the edges of the frame's rooms, the
    frame's models and land and the land pass's city keys naming one of the frame's rooms (the frame's part, made once a frame in `frames`),
    and the job's rooms, storey and deck."""
    from bake import side_keys
    fid, storey, deck, rids = job
    if frames is None or fid not in frames:
        rows = shared["rooms"][fid]
        named = lambda k: any(half.split(":")[0] in rows for half in str(k).split("|"))
        part = side_keys.canon({"rows": rows, "models": shared["models"][fid], "edges": {rid: shared["edges_of"].get(rid, []) for rid in sorted(rows)},
                                "land": (shared.get("lands") or {}).get(fid), "city": sorted(k for k in shared["city"] if named(k)),
                                "own": None if shared["own"] is None else sorted(k for k in shared["own"] if named(k))})
        if frames is None:
            frames = {}
        frames[fid] = part
    return frames[fid] + b"|" + side_keys.canon({"rids": list(rids), "storey": storey, "deck": deck})


def _storey_job(shared, job):
    fid, _, deck, rids = job
    return lay_storey(shared["base"], shared["rooms"][fid], rids, shared["edges_of"], shared["city"], deck, shared["models"][fid], shared["own"],
                      land=(shared.get("lands") or {}).get(fid))


def storey_alone(shared, job):
    """One storey laid against a look list of its own: (result, its looks in order of first use, the prop depths it registered, the model sizes
    it read {"boxes", "sizes"}); the process's LOOKS and PROPS as they were before (lay_storeys() registers them in job order)."""
    saved, props = list(sk.LOOKS), dict(sk.PROPS)
    boxes, sizes = set(sk._BOXES), set(side_small._BOUNDS)
    sk.LOOKS[:] = []
    try:
        result = _storey_job(shared, job)
        looks = list(sk.LOOKS)
    finally:
        sk.LOOKS[:] = saved
    added = {f: d for f, d in sk.PROPS.items() if props.get(f, None) != d}
    for f in added:
        if f in props:
            sk.PROPS[f] = props[f]
        else:
            del sk.PROPS[f]
    models = {"boxes": {f: v for f, v in sk._BOXES.items() if f not in boxes}, "sizes": {f: v for f, v in side_small._BOUNDS.items() if f not in sizes}}
    return result, looks, added, models, kit_pieces(result)


def _pooled_storey(_, shared, job):
    """storey_alone() in a pool worker: its prop depths and model sizes come back with it (a house row laid only in a worker had no prop depth
    in the header before: the pool returned LOOKS alone)."""
    return storey_alone(shared, job)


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
        return result       # every number stays: nothing to walk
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


def lay_all(map_path, table, overlays_dir, result, world, heights_rows, edges, land=None, memo=None):
    """Every side laid apart from the land's pass `result`: the local frames' (lay()) and the world's storeys off storey 0 (world_storeys()).
    `land` (the folder of the bake's world water, the folder frame_land.bin goes into or None): the frames' own land first (lay())."""
    city = set(result["city"]) | set(result["interface"])
    taken = city | {k for k, ps in result["pieces"].items() if ps} | set(result.get("land") or ()) | set(result.get("held") or ())
    land = (land[0], land[1], world["rooms"]) if land is not None else None
    return lay(map_path, table, overlays_dir, city, world.get("town_edge"), edges, land, memo) + world_storeys(world, off_storey(heights_rows), edges, taken, result["city"])


def table_rooms(world, table, map_path, overlays_dir):
    """The land pass's facts of the edge table's rooms, set on `world`: `unframed` (unframed_rooms()), `scales` (side_small.scales_of(): the world's rooms drawn smaller than their
    cell, laid on their own rectangle at their scale; a plate of them stands there too, cb.drawn_at()), `frame_of` (side_city.frames_of(): a city's
    ways between frames are its entrances, S4b B6) and `town_edge` (side_city.town_edges(): a town's stated edge is its own)."""
    world.update(unframed=unframed_rooms(table, world["rooms"]), frame_of=side_city.frames_of(table), stands=side_city.stands_of(table),
                 town_edge=side_city.town_edges(map_path, overlays_dir), scales=side_small.scales_of(table),
                 over=side_small.table_over(table),        # the rooms a model stands over (side_small.model_rooms()), laid in any storey or frame
                 buildings=side_small.table_buildings(table),      # their buildings (side_small.building_of()), of the whole table
                 model_paths=table.get("models") or {},     # their models' files (side_small.model_boxes(), decision 9 by spans)
                 hand_sides=side_hand.hand_sides(overlays_dir))      # the hand's lines: the land's town rings read them (city_ring.hand_open())
    world["ring"] = city_ring.towns(table, dict(world.get("plates") or {}, **world["rooms"]), world["town_edge"])      # FIX.535
    for rid in world["scales"]:
        if rid in (world.get("plates") or {}) and "rect" not in world["plates"][rid]:
            cb.drawn_at(world["plates"][rid], table["world"][rid])


def unframed_rooms(table, world_rooms):
    """The rooms whose sides the client does not take from an edge framed on the world's land (SidePieces.framed_here()): those the edge table
    places neither in the world nor in a frame (a realised miniature's, an instance's: the
    catalogue draws them elsewhere than the cell the plan sees). S4b B10: an edge on one of them gets plain joins (side_pieces.lay_side())."""
    placed = set(table.get("world") or ()) | {rid for f in (table.get("frames") or {}).values() for rid in f["rooms"]}
    return {rid for rid in world_rooms if rid not in placed}


def empty_result():
    """A storey's result with no side laid (a ring's storey whose rooms' sides are all the rooms' or a city's)."""
    from bake import side_pieces as sp
    return {"pieces": {}, "failures": {t: [] for t in sp.FAILURES}, "entrances": {}, "land": [], "city": [],
            "interface": [], "course": [], "kit": [], "client": [], "ways": [], "plank": [], "composed": {}}


# =================================================================================================================================
# a palisaded settlement's ring in its frame (FEAT.200/201, FEAT.67 S3.4 D2b): PalisadeRing.inside()'s ring, laid by the bake
# =================================================================================================================================
RING_HELD = "ring"                                 # the held reason of a side the ring stands on (lay_frames())


def failures(framed):
    """[(frame, storey, test, key, why)] of every frame's kept failures."""
    return [(f["frame"], f["storey"], t, *item) for f in framed for t, fs in f["result"]["failures"].items() for item in fs]


def ringed_sides(table):
    """The keys of the closed sides a palisade ring stands on (a frame room's side with the letter RING, FrameGeometry.rings_of()): the ring's
    pieces are those sides (city_ring.plan_ring()), keyed by the ring."""
    rows = {rid: row for f in (table.get("frames") or {}).values() for rid, row in f["rooms"].items()}
    return {e["key"] for e in table.get("edges") or () if e.get("kind") in COURSE_KINDS
            and any(side in SIDES and RING == letters(rows, room)[SIDES.index(side):SIDES.index(side) + 1] for room, side in faces(e) if room in rows)}


def listing_of(result, framed, edges, doc, ringed=frozenset()):
    """T0's listing over the land's pass `result` and the frames' `framed` (FEAT.67 S4 K2): {reason: count} of every closed side, not a city's
    nor its interface, with no piece of its own (side_checks.listing()). `ringed`: the sides a palisade ring stands on (ringed_sides())."""
    from bake import side_checks as chk
    rs = [result] + [f["result"] for f in framed]
    city = {k for r in rs for k in list(r.get("city") or ()) + list(r.get("interface") or ())}
    drawn = {k for r in rs for k, ps in r["pieces"].items() if ps}
    held, why = {k: v for r in rs for k, v in (r.get("held") or {}).items()}, result.get("why") or {}
    laid_empty = {k for r in rs for k, ps in r["pieces"].items() if not ps}       # laid, and nothing stands (a way's course cleared, its frame a model's)
    sides = result.get("sides") or doc["sides"]          # the records laid (S4 B1: a side re-composed on the flat)
    named = [("pieces", drawn), ("land", set(result.get("land") or ()))]
    named += [(v, {k for k, w in held.items() if w == v}) for v in sorted(set(held.values()))]
    named += [("ring", set(ringed))]          # S4 B3: a frame room's side the village palisade stands on (city_ring.plan_ring())
    named += [("no_destination", {e["key"] for e in edges if e.get("kind_by") == "no destination"}),     # S4 B4: an exit to a room the map lacks: the room's way out
              ("eased", {e["key"] for e in edges if e.get("eased")})]          # S4 B4: the ground eases across (a climb left as a slope): the map's opening
    named += [(v, {k for k, w in why.items() if w == v}) for v in sorted(set(why.values()))]
    named += [(v, {k for k, rec in sides.items() if rec.get("reason") == v}) for v in sorted({rec["reason"] for rec in sides.values() if "reason" in rec})]
    named += [("plate", {k for k, rec in sides.items() if rec.get("plate") or rec.get("kit")}), ("no_record", {e["key"] for e in edges} - set(sides))]
    unstated = {k for k, v in held.items() if v == sc.UNSTATED} | {k for k, rec in sides.items() if rec.get("reason") == sc.UNSTATED}
    closed = [e["key"] for e in edges if e.get("kind") in ("closed", "void") and e["key"] not in city and e["key"] not in unstated]     # E1: an unstated side is open
    return dict(Counter(chk.listing(closed, named, {k: rec["same_as"] for k, rec in sides.items() if rec.get("same_as")}).values()))


DECIDED = ("closed", "void", "opening", "drawn")     # the edge kinds with a side to decide: a closed side, a way through one (an open floor is the table's own row)
OPEN_HELD = side_checks.OPEN_HELD                       # a way the bake lays nothing for: open ground (no record of its own, or one with nothing to stand)


def held_rows(result, framed, edges, dropped=None, ringed=frozenset()):
    """{key: reason} of every closed side and way face the passes decided with no row of its own in the file's header (the study of
    2026-11-11: every side and way the bake decides gets a header row, its pieces or a held reason): of `edges` (side_portals.split()'s, the
    keys the client looks up) of a DECIDED kind, and `dropped` (split()'s faces laid nothing for). The reason is the one the bake decided by:
    the ring's (`ringed`), the ground easing across (`eased`), an exit to a room the map lacks (`no_destination`), the land pass's own
    (`why`: small_room ...), the composed record's, its twin's row (`twin`), and for a way
    with no composed record, nothing to stand in it or nothing left standing once laid (its course cleared for the way, its frame a way-in
    model's), `open` (open ground: the yard before a hut's door, a fall's edge, a through-way over water). A closed side with none of these gets no row: tests/test_side_rows.py names it.
    FIX.799 E4: `kit_client` (a face "the room's kit builders keep") is no reason: a way's face no pass lays is `open`, a closed side no pass
    lays fails T0 (result["failures"]), never a hold the client stands down for."""
    rs = [result] + [f["result"] for f in framed]
    rows = {k for r in rs for k, ps in r["pieces"].items() if ps} | set(result.get("land") or ())
    rows |= {k for r in rs for k in list(r.get("city") or ()) + list(r.get("interface") or ()) + list(r.get("held") or ())}
    why = dict(result.get("why") or {})
    sides = dict(result.get("sides") or {})
    for r in rs[1:]:
        for k, rec in (r.get("composed") or {}).items():
            sides.setdefault(k, rec)
    laid_empty = {k for r in rs for k, ps in r["pieces"].items() if not ps}       # laid, and nothing stands (a way's course cleared, its frame a model's)
    out = {k: v for k, v in (dropped or {}).items() if k not in rows}
    for r in rs[1:]:
        out.update({k: v for k, v in (r.get("open_ways") or {}).items() if k not in rows})      # a way a frame's storey frames nothing for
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
    """FIX.799 E4: {key: reason} of every held side whose hold has no proof (side_checks.HOLD_PROOFS): a reason the table does not name, a
    WAY reason on a face with no way, an OPEN_BY reason with no stated reason (the edge's closure `open_by`, or its decider's: compose's
    fall, over_drop()'s drop), a DRAWER reason with no drawer's row, and the stage's own failed proofs (a pass's `unproven`: a bridge's deck
    short of the line). Counted and reported; laid once the trial look says so (the coordinator, 2026-12-03)."""
    from bake import side_checks as chk
    rs = [result] + [f["result"] for f in framed]
    by = {e["key"]: e for e in edges}
    for e in edges:
        for k in ("a", "b"):
            if e.get(k):
                by.setdefault("%s:%s|" % (e[k], e.get("dir_" + k) or sc.opposite(e.get("dir_a") or "")), e)
    stated = {k for r in rs for k in (r.get("open_by") or {})}
    stated |= {k for r in rs for recs in (r.get("sides") or {}, r.get("composed") or {}) for k, rec in recs.items() if rec.get("open_by")}
    out = {k: v for r in rs for k, v in (r.get("unproven") or {}).items()}
    book = result.get("receipts") or {}
    for r in rs:
        for k, why in (r.get("held") or {}).items():
            proof = chk.header_proof(why, by.get(k))
            if chk.HOLD_PROOFS.get(why) == chk.HAND:
                proof = side_hand.refused(book, k)      # the hand line's own receipt: waiting, unlaid (side_hand.note_fates(), the one book)
            if proof is False and not (chk.HOLD_PROOFS.get(why) == chk.OPEN_BY and k in stated):
                out.setdefault(k, why)
    return out


def holds_report(result, framed, edges):
    """The report's line of the holds with no proof (unproven_holds()), by reason."""
    from bake import side_checks as chk
    counts = Counter(unproven_holds(result, framed, edges).values())
    waiting = Counter(v for r in [result] + [f["result"] for f in framed] for v in (r.get("held") or {}).values() if v in chk.HOLD_TICKETS)
    return "holds unproven (FIX.799 E4, not laid yet): %d%s\n" % (sum(counts.values()), "  " + ", ".join("%s %d" % kv for kv in counts.most_common()) if counts else "") \
        + "".join("holds waiting on a ticket: %s %d (%s)\n" % (k, n, chk.HOLD_TICKETS[k]) for k, n in sorted(waiting.items()))


def report_text(framed, table=None):
    counts, kinds = Counter(), Counter()
    for f in framed:
        r = f["result"]
        counts["course"] += len(r["course"])
        counts["laid"] += sum(1 for k, ps in r["pieces"].items() if ps and k in set(r["course"]))
        counts["pieces"] += sum(len(ps) for ps in r["pieces"].values())
        counts["city"] += len(r["city"]) + len(r["interface"])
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
             "course sides %d: laid %d (%d pieces in all), a city's %d; ways framing nothing (open) %d" % (counts["course"], counts["laid"], counts["pieces"], counts["city"], counts["open_ways"]),
             "kit sides %d: laid %d (%d pieces, %d ways framed), with no piece %d; kit-faced sides another pass lays %d"
             % (counts["kit"], counts["kit_laid"], counts["kit_pieces"], counts["kit_ways"], counts["kit_unlaid"], counts["client"]),
             "ways through courses %d: framed (an entrances row) %d; plank doors' walls %d" % (counts["ways"], counts["ways_framed"], counts["plank"]),
             "palisade rings %d (%d pieces: run, corners, gate); tree rooms' sides laid as their canopy %d" % (counts["rings"], counts["ring_pieces"], counts["canopy"]),
             "kinds: " + ", ".join("%s %d" % kv for kv in kinds.most_common()),
             "failures %d%s" % (len(fails), "  e.g. " + ", ".join(str(x) for x in fails[:6]) if fails else "")]
    return "\n".join(lines) + "\n"


# =================================================================================================================================
# the file: side_pieces.bin with a frame table (the S3.4 plan, section 2.4)
# =================================================================================================================================
def inside_only(parts, drawn):
    """The header's `inside_only`: {edge key: the building model's rooms} of every kit wall laid under a building model (side_small.under_model(),
    side_pieces.run()'s `inside`) that carries pieces; the client shows them only while the body stands in one of those rooms, as the model is taken
    off (MapRoof.take_off()): from outside the model is all one sees (the user, 2026-11-11 and 2026-11-17, MAPEDIT.971-975). A doorway in such a wall
    keeps its entrance row as any kit doorway (the room hangs the bake's leaf in it, shown and hidden with the wall: InsideOnly.tag_leaves());
    typed "model" it hung no leaf at all, and every door of a building FEAT.271 gave a model stood leafless inside (FIX.632, 48 doors).
    Each list is its whole building's rooms as each part gave it (side_small.whole_buildings() on the whole table's buildings, building_of():
    a storey's room up its stair too), never the side's own room alone (FIX.653); nothing is joined here (FIX.768: a second join across the
    parts made one building of two houses beside each other)."""
    every = defaultdict(set)
    for _, _, r in parts:
        for k, v in (r.get("inside") or {}).items():
            every[k].update(v)
    return {k: sorted(every[k]) for k in sorted(every) if k in drawn}


WAYS_FILE = "side_ways.json.gz"       # FIX.833 hole 2c: the corridors T3 held, beside side_pieces.bin; bake and census only (bake/manifest.py)
WAYS_VERSION = 2                       # FIX.833 d: every flagged way's corridor (a frame laying nothing, a yard's face through the house's side)


def ways_doc(result, framed=()):
    """The corridors file (WAYS_FILE) of a stage's result: `ways` every corridor T3 held, [key, frame, storey, deck, cx, cy, ax, ay, hw, hl, h,
    lets] (side_pieces.way_row(); frame the index into side_pieces.bin's header `frames`, as its tile rows; a frame laying nothing named after
    them), a face split() dropped `open` (result["way_through"]) under its far face's corridor too, and `decks` the deck of each key
    laid off deck 0 (storey_decks(): T3 asks a deck's corridors over its own pieces). The census of the drawn file
    (tools/place_walls_census.py stage_ways()) reads it, never the game: it is no part of side_pieces.bin's header, which the game parses at
    every start."""
    parts = [("", 0, 0, result)] + [(f["frame"], int(f["storey"]), int(f.get("deck") or 0), f["result"]) for f in framed]
    names = [""] + sorted({p[0] for p in parts[1:] if p[0] and any(p[3]["pieces"].values())})       # encode()'s `frames`
    names += sorted({p[0] for p in parts[1:] if p[0] and p[3].get("way_checks")} - set(names))      # FIX.833: a frame that lays nothing still has its ways' corridors (none in the header: no piece stands in them)
    ways = [[k, names.index(frame), storey, deck] + row for frame, storey, deck, r in parts for k, row in (r.get("way_checks") or {}).items()]
    to = {}
    for near, far in (result.get("way_through") or {}).items():       # side_portals.split()'s `through`: a yard's face walked through the house's side
        to.setdefault(far, []).append(near)
    ways += [[near] + w[1:] for w in ways if w[0] in to for near in to[w[0]]]
    return {"what": "the corridors the side stage held (T3), by frame, storey and deck (bake/side_frames.py ways_doc())", "version": WAYS_VERSION, "frames": names,
            "ways": sorted(ways),
            "decks": dict(sorted((k, deck) for _, _, deck, r in parts if deck for k, ps in r["pieces"].items() if ps))}


def write(path, result, framed=()):
    """side_pieces.bin at `path` (encode()) and the corridors file beside it (WAYS_FILE, ways_doc()): the stage's one writer (side_pieces.extras(),
    the bake's, and main(), every trial's)."""
    import gzip
    data = encode(result, framed)
    with open(path, "wb") as handle:
        handle.write(data)
    with gzip.open(os.path.join(os.path.dirname(os.path.abspath(path)), WAYS_FILE), "wt", encoding="utf-8") as handle:
        json.dump(ways_doc(result, framed), handle, separators=(",", ":"))
    return data


def encode(result, framed=()):
    """The file's bytes (side_pieces.encode()'s format, bake/side_pieces.py): the land's pieces (frame 0, storey 0) and each frame's, records sorted by
    (frame, storey, tile); the header's `frames` names the frames (index 0 the world) and a `tiles` row is [tx, ty, first, count, frame, storey]."""
    from bake import side_pieces as sp
    from bake import side_checks as chk
    parts = [("", 0, result)] + [(f["frame"], int(f["storey"]), f["result"]) for f in framed]
    names = [""] + sorted({p[0] for p in parts[1:] if p[0] and any(p[2]["pieces"].values())})      # "" the world, its storeys off 0 too (S4 B2)
    keys, ps, cols = [], [], defaultdict(list)
    for frame, storey, r in parts:
        if frame and frame not in names:
            continue
        k, p, c = sp.flat(r)
        if not p:
            continue
        cols["edge"].append(c["edge"] + len(keys))
        for name in ("x", "y", "z", "wr", "h", "yaw", "tint", "role", "closes"):
            cols[name].append(c[name])
        cols["frame"].append(np.full(len(p), names.index(frame), np.int64))
        cols["storey"].append(np.full(len(p), storey, np.int64))
        keys += k
        ps += p
    c = {name: np.concatenate(v) if v else np.zeros(0) for name, v in cols.items()}
    n = len(ps)
    mesh = sk.mesh_index(ps, sp.MESHES) if n else np.zeros(0, np.uint8)
    drawn = set(keys)
    city = list(dict.fromkeys(k for _, _, r in parts for k in r.get("city") or () if k not in drawn))
    interface = list(dict.fromkeys(k for _, _, r in parts for k in r.get("interface") or () if k not in drawn and k not in set(city)))
    land = [k for k in result.get("land") or () if k not in drawn and k not in set(city) and k not in set(interface)]
    held = dict(item for _, _, r in parts for item in (r.get("held") or {}).items())      # S4 B4: the frames' twins too (lay_storey())
    held = {k: v for k, v in sorted(held.items()) if k not in drawn and k not in set(city) | set(interface) | set(land)}
    inside = inside_only(parts, drawn)
    if n:
        tx, ty = np.floor(c["x"] / sp.TILE).astype(np.int64), np.floor(c["y"] / sp.TILE).astype(np.int64)
        order = np.lexsort((c["edge"], tx, ty, c["storey"], c["frame"]))
    else:
        tx = ty = order = np.zeros(0, np.int64)
    rec = np.zeros(n, sp.RECORD)
    if n:
        rec["mesh"], rec["role"] = mesh[order], c["role"][order] | np.where(c["closes"][order].astype(bool), sp.CLOSES_BIT, 0)      # FIX.505
        rec["x"] = np.clip(np.round((c["x"][order] - tx[order] * sp.TILE) / sp.TILE * 65535), 0, 65535)
        rec["y"] = np.clip(np.round((c["y"][order] - ty[order] * sp.TILE) / sp.TILE * 65535), 0, 65535)
        rec["z"] = np.clip(np.round(c["z"][order] * 100), -32768, 32767)
        rec["yaw"] = np.round(((np.mod(c["yaw"][order], 2 * math.pi)) / (2 * math.pi)) * 65535)
        rec["w"] = np.clip(np.round(c["wr"][order] * 200), 0, 65535)
        rec["h"] = np.clip(np.round(c["h"][order] * 100), 0, 65535)
        tint = c["tint"][order].astype(np.int64)
        rec["rgb"] = np.stack([(tint >> 16) & 255, (tint >> 8) & 255, tint & 255], axis=1)
        rec["edge"] = c["edge"][order]
    tiles, start = [], 0
    tk = list(zip(c["frame"][order].tolist(), c["storey"][order].tolist(), tx[order].tolist(), ty[order].tolist())) if n else []
    while start < n:
        end = start
        while end < n and tk[end] == tk[start]:
            end += 1
        tiles.append([tk[start][2], tk[start][3], start, end - start, tk[start][0], tk[start][1]])
        start = end
    head = json.dumps({"schema": sp.SCHEMA, "what": "side pieces by frame, storey and tile (bake/side_pieces.py, bake/side_frames.py)", "tile": sp.TILE,
                       "plan_shift": sp.PLAN_SHIFT, "meshes": sp.MESHES + sk.names(ps), "kits": sk.table(sk.names(ps)), "roles": sp.ROLES, "frames": names,
                       "edges": keys + city + interface + land + list(held), "city": city, "interface": interface, "land": land, "held": held, "room_drawn": list(sp.chk.ROOM_DRAWN), "listing": result.get("listing") or {},      # FIX.799 E4: the held reasons the room's own builder draws (the client's one list)
                       "ring": dict(sorted((k, v) for _, _, r in parts for k, v in city_ring.header((r.get("ring") or {})).items())),      # FIX.535: the towns' outline: [kind, why no ring, gate, laid]
                       "tower_ways": sorted({k for _, _, r in parts for k in ((r.get("ring") or {}).get("tower_ways") or ())}),      # FIX.540: ways under a gate tower: no leaf
                       "ring_towns": dict(sorted((k, v) for _, _, r in parts for k, v in ((r.get("ring") or {}).get("towns") or {}).items())),      # FIX.536: every settlement: [the ring's kind, by what, rooms]
                       "over_ways": dict(sorted(((k, v) for _, _, r in parts for k, v in (r.get("over_ways") or {}).items()))),      # FIX.532: whole walls the layout draws a way across
                       "twin_ways": dict(sorted(((k, v) for _, _, r in parts for k, v in (r.get("twin_ways") or {}).items()))),      # ... and walls with no exit opened for the way of a room on their own rectangle
                       "open_sides": {k: w for k, w in sorted((result.get("open_gaps") or {}).items()) if w >= chk.GAP_MOST},      # FIX.496: no exit, drawn walkable
                       "bodies": result.get("bodies") or {}, "entrances": {k: v for _, _, r in parts for k, v in (r.get("entrances") or {}).items() if k in drawn},
                       "inside_only": inside, "tiles": tiles,      # MAPEDIT.971: a building model's kit walls, drawn while the body is in one of its rooms (SideKitDraw)
                       "past_stretch": dict(sorted((k, v) for _, _, r in parts for k, v in (r.get("past_stretch") or {}).items())),      # FIX.666: sides with pieces past their own stretch (none)
                       "model_unreached": sorted({k for _, _, r in parts for k in r.get("model_unreached") or () if k in drawn}),      # decision 9 (batch D4b): model rooms' sides the drawn model does not reach, laid from their words
                       "over_wall": dict(sorted((k, v) for _, _, r in parts for k, v in (r.get("over_wall") or {}).items())),      # FIX.833: {way key: the wall's key}: a way drawn as its marker, the wall whole
                       "open_world_kits": "model_inside",      # FEAT.271 step 5: the world's frame lays kit walls only as a building model's inside (side_kits.model_inside())
                       "count": n,
                       "record": "mesh u8, role u8 (the index in roles, | 0x80 where the piece closes its side), x u16, y u16 (of TILE units from the tile's south-west), z i16/100 (off the storey's level in a frame), "
                                 "yaw u16/65535 turns, w u16 (footprint diameter *100), h u16 (*100), rgb u8x3, edge u32 (index into edges); little endian, 21 bytes; "
                                 "a tile row [tx, ty, first, count, frame (index into frames, 0 the world), storey]"}, separators=(",", ":")).encode("utf-8")
    raw = b"SIDP" + struct.pack("<I", len(head)) + head + rec.tobytes()
    try:
        from compression import zstd
        return b"Z" + zstd.compress(raw, 12)
    except ImportError:
        import zlib
        return b"D" + zlib.compress(raw, 9)


def main(argv=None):
    import argparse
    import time
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    parser = argparse.ArgumentParser(description="the sides of local frames over an edge table with `frames`: the report")
    parser.add_argument("--map", required=True)
    parser.add_argument("--edges", default=os.path.join(here, "data", "world", "edges.json.gz"))
    parser.add_argument("--overlays", default=os.path.join(here, "data", "overlays"))
    args = parser.parse_args(argv)
    t0 = time.time()
    table = cb.read_edges(args.edges)          # (the one edge loader keeps the kit table)
    framed = lay(args.map, table, args.overlays)
    print(report_text(framed, table))
    print("%.0f s" % (time.time() - t0))
    return 1 if failures(framed) else 0


if __name__ == "__main__":
    sys.exit(main())
