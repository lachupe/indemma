"""Kit modules on the sides of the world's land (FEAT.67 P2.2 S3.3: B1 the cave kit's rock, B2 buildings and dressed stone).

A closed side whose faces the room's own builders wall with a kit (tools/found_gd/edges/kit_face.gd, written by the edge bake as `kit_a` and `kit_b` on
data/world/edges.json.gz, the wall kits' files as its `kit_table`) gets the kit's modules from the bake, laid as MapRoomView.build_cave_boundary()
lays them and RoomMaterials.dress_walls() dresses them: four wall segments a side, ONE module a slot (FIX.793 C2: one wall a stretch, two
finishes, ADR 0403), the owner face's (owner_of()) standing in its own half of the line, and on the other face, where a room or the land looks at
it, that face's LINING: its own piece as a veneer LINING_DEPTH deep flush on the line (role kit_lining, mesh "kit:<file>:lining", built flat by
the game: lining_name()), never a second module; now and then the broken wall in place of one, mirrored end to end half the time, a spur of rock against a natural wall's joins
(soften_seams()), each in one of the shades; each face finished in the wall kit of the room it looks into, or of its walls' own look (timber,
rough stone, earth, cloth: WallPieces), in that room's palette and tint; and one post at each corner of a side whose kit has one (build_end_posts()). SideDraw draws them
(src/runtime/world/side_draw.gd and side_kit_draw.gd) and the room's builders stand down there (SidePieces.kit_drawn()): one drawer a side.

  which edges   decide(): every face of the edge stands on the world's land and has kit facts, and one of them is a cave's or a building's
                (`lay`); a stone side between rooms of the open land is the bake's low field wall, never the room-high kit wall (the user,
                2026-11-08, Q2: `field`, side_compose lays a drystone wall), also where a room MMapper calls INDOORS is under the open sky (a
                deathtrap's fall: KitFace's `built` honours outdoors(), S4 B5) unless it stands over another room (a tower's top: grounded()); a face
                with none while the other has some (a small room, a room up
                a tree) leaves the edge to the room's builders (`client`: no piece, no record, `kit_client`). On the world's land and its storeys
                (`open_world`) only a building model's inside keeps its kit walls (model_inside(), FEAT.271 step 5): every other side is the land's
  heights       each segment stands on the lowest ground under it on either side of the line (RoomGroundFrame.lowest_ground()'s rule); over a
                drop it is stretched from the lower floor to the module's height over the higher one, as RoomSides.build_side() stretches a
                wall standing in a face, at most STRETCH_MOST; past that it stands at its own height on the floor of each built room
                (MapPresentation.built_room(): a cave is one), the lower one stacked up to the drop, on the higher floor where neither is built
                (RoomSides.stand_in_tiers(), FIX.103); the room's face between the floors stays the room's (RoomFaces), but a built
                room under the rock, or beside a higher room with no wall of its own, has a course on its own floor too (tiers()'
                `fronted`), an open room's under a higher house one the whole drop up (`housed`), and a room's wall with nobody
                across is on its own room's floor (stands_on())
  the file      a module is a side_pieces.bin record: mesh "kit:<file>" (":m" its mirrored copy; <file> under assets/, "cavekit/template-wall",
                "wallkits/dwarven/wall", or "look/<look>/<piece>" for a wall look WallPieces builds), role kit_wall, kit_seam or kit_post, w
                the footprint along the side (the module's width times its stretch), h its height in units, rgb the look (r << 8 | g, an index
                into the header's kits `looks`: [palette, saturation, wall look, tint [r, g, b]] of the room the face looks into) and b the
                shade (0..4, MapRoomView.SHADES). The header's `kits` table: {"meshes": {name: {path, width, height, depth, mirror, own?, look?,
                piece?}}, "looks"}. `depth` is the scale a wall of the file stands at across the side (module_depth(); the scale a piece is
                drawn at is the piece's own, Piece.deep: a doorway's is fitted to the wall it stands in, a small room's is the room's);
                `own` the tint a kit's piece keeps its own colours in (WallKitRule.own_colour(), tint_of()); a look's piece has no path, its
                `look` and `piece` name it (WallPieces.mesh()).

  ways through  (sub-step C) an opening, an open way or a drawn way through a kit wall (KitFace.annotate()'s `doorway` on the edge) is the
                kit's too: a wall at each end, a half wall either side of the middle and between them the doorway's piece (KitFace.doorway(): a
                door's arch, the rock's mouth, an open archway: role kit_door or kit_mouth, single, as deep as the wall it stands in) or a bare gap, as
                CaveKit.segments() lays them; the entrance stands at the side's middle and its row in the header's `entrances` carries the
                piece's mesh (door_mesh()): the room hangs the leaf in it (RoomSides.build_side(), DoorArch). A secret's wall runs whole and
                is not framed (the user, 2026-11-08, D4). A tunnel's way into a cavern narrows to the mouth on the cavern's side (R4b): its
                walls meet the opening as any doorway's. Way-in models (FIX.381) are their own frame: no kit piece under one.
"""
from __future__ import annotations

import copy
import itertools
import math
import os
import random
import re

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.inputs import open_air
from bake.room_rules import wall_kits
from bake.room_rules.side_records import frame_rect, split_way
from bake.shared import code_ran, glb, grid, kit_ways, meet, side_key
from bake.side_pieces import battlements as bl
from bake.side_pieces import model_floor, walk_line
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_frame as fr
from bake.side_pieces import side_one_wall as one_wall
from bake.side_pieces.ruined_kits import RUINED_KITS
from bake.side_plan import side_stand as sstand
from bake.surface import desolation as dz

KIT = "kit_wall"
LINING = "kit_lining"
LINED = "lining"
LINING_DEPTH = 0.15
FLAT = "flat"
LOOK_WALL_DEPTH = 0.7
WAY_KINDS = ("opening", "drawn", "open")
PLAIN = "kit_plain"
ROLES = ("kit_wall", "kit_seam", "kit_post", "kit_door", "kit_mouth", PLAIN, LINING)
TILED = (KIT, LINING, PLAIN)
BOX = "box"
CUT = "cut"
WAY_ROLES = {"gate": "kit_door", "gate_open": "kit_door", "gate_rock": "kit_mouth"}
ROOT = "res://assets/%s.glb"
HERE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MODULES = {
    "cavekit/template-wall": (4.0, 4.05), "cavekit/template-wall-detail-a": (4.0, 4.4), "cavekit/template-detail": (2.64, 4.35),
    "dungeonkit/template-wall": (4.0, grid.WALL_HEIGHT), "dungeonkit/template-wall-detail-a": (4.0, 4.23), "dungeonkit/template-detail": (1.79, 4.23),
}
WALL, DETAIL, HALF = "template-wall", "template-wall-detail-a", "template-wall-half"
WAY_GAP = 4.0
GAP_STEP = 2.0
TILE_LEAST = 0.05
GAP_TRIES = 4
WAY_ACROSS = 0.9
GAP_MOST = 0.5
LOOK = "look/"
LOOK_SIZE = (4.0, grid.WALL_HEIGHT)
LOOK_GATE = (4.4, grid.WALL_HEIGHT)
SEGMENT = 4.0
FACE_DEPTH = 0.5
DETAIL_SHARE = 0.35
SHADES = 5
STRETCH_MOST = 1.5
SHORT_BAND = 0.05
BODY_SPAN = 0.85
SEAM_STEP = 0.01
PARAPET_SINK = 0.05
TIER_SINK = 0.35
STACKED = "stacked"
SEAM_SINK = 0.1
SEAM_SHARE = 0.55
POST_TOP = 4.4
ACROSS = (0.0, 0.5, 1.0)
FLOOR_IN = 3.0
LIFT_IN = 1.0
KIT_SIDE = "k"
LETTERED = ("west", "north", "east", "south")
COVERS = 1.8
ALONG = (-0.45, -0.2, 0.0, 0.2, 0.45)

LOOKS: list = []
TABLE: dict = {}
_BOXES: dict = {}
_SHORT: dict = {}
READ = None
PROPS: dict = {}
ELVEN_LOW = "elven_low"
CRESTS = {"earth": ("../house_parts/earth_walls/bank-crest", 1.2, 1.0),
          "rivendell_rail": ("../house_parts/rivendell/balustrade-run", 1.0, 1.0),
          "rivendell_trellis": ("../house_parts/rivendell/trellis", 1.05, 1.0),
          "rivendell_dark_rail": ("../house_parts/rivendell/balustrade-dark", 1.0, 1.0),
          "havens_rail": ("../house_parts/grey_havens/balustrade-run", 1.0, 1.0),
          "palisade": ("../house_parts/bree_line/palisade-a", 2.4, 1.0),
          "wood_rail": ("../house_parts/woodsman/rail", 0.99, 1.0),
          "havens_barricade": ("../house_parts/havens_harbour/archer-barricade", 1.0, 1.0),
          "rivendell_wood_rail": ("../house_parts/rivendell/wooden-balustrade-run", 1.0, 1.0),
          "lorien_rail": ("../house_parts/lorien/guard-rail", 1.0, 1.0),
          "woodsman_rail": ("../house_parts/woodsman/rail", 0.98, 1.0),
          "lorien_screen": ("../house_parts/lorien/screen-slits", 2.08, 1.0),
          "orc_rail": ("../house_parts/orc_camp/rail", 1.0, 1.0),
          ELVEN_LOW: ("../house_parts/rivendell/garden-wall", 1.0, 1.0)}
RAILS = frozenset(CRESTS) - {"earth"}
PROPS.update({wall_kits.kit_file(file): depth for file, _, depth in list(bl.PIECES.values()) + list(CRESTS.values())})


def use(doc):
    """The edges of edge file `doc`, its wall kits' table kept for laying (TABLE)."""
    TABLE.clear()
    TABLE.update(doc.get("kit_table") or {})
    return doc["edges"]


@code_ran.memo()
def bounds(file):
    """(width, height, middle x, middle z) of module `file` (under assets/, no extension): MODULES, a look's built piece, else its model's first mesh
    (as CaveKit.loaded() takes it), read from the .glb."""
    if file in MODULES:
        out = MODULES[file] + (0.0, 0.0)
    elif file.startswith(LOOK):
        out = {"wall_half": (LOOK_SIZE[0] / 2.0, LOOK_SIZE[1]), "gate": LOOK_GATE}.get(file.rsplit("/", 1)[1], LOOK_SIZE) + (0.0, 0.0)
    else:
        lo, hi = box(file)
        out = (round(hi[0] - lo[0], 3), round(hi[1] - lo[1], 3), round((hi[0] + lo[0]) / 2.0, 3), round((hi[2] + lo[2]) / 2.0, 3))
    return out


def box(file):
    """(lo, hi) corners [x, y, z] of model `file`'s first mesh (as CaveKit.loaded() takes it), read from the .glb under assets/."""
    if READ is not None:
        READ.add(("box", file))
    _BOXES[file] = glb.measure(os.path.join(HERE, "assets", file + ".glb"), _first_mesh_box)
    return _BOXES[file]


def _first_mesh(doc):
    nodes, order = doc["nodes"], []
    stack = list(reversed(doc["scenes"][doc.get("scene", 0)]["nodes"]))
    while stack:
        i = stack.pop()
        order.append(i)
        stack.extend(reversed(nodes[i].get("children", [])))
    return doc["meshes"][next(nodes[i]["mesh"] for i in order if "mesh" in nodes[i])]


def _first_mesh_box(doc):
    mesh = _first_mesh(doc)
    lo, hi = [1e9] * 3, [-1e9] * 3
    for prim in mesh["primitives"]:
        acc = doc["accessors"][prim["attributes"]["POSITION"]]
        lo, hi = [min(a, b) for a, b in zip(lo, acc["min"])], [max(a, b) for a, b in zip(hi, acc["max"])]
    return lo, hi


def stone_short(file):
    if file.startswith(LOOK):
        return 0.0, 0.0
    if READ is not None:
        READ.add(("short", file))
    _SHORT[file] = glb.measure_corners(os.path.join(HERE, "assets", file + ".glb"), _first_mesh, short_of_box)
    return _SHORT[file]


def short_of_box(triangles):
    points = triangles.reshape(-1, 3)
    lo, hi = points.min(axis=0), points.max(axis=0)
    wide, tall = hi[0] - lo[0], hi[1] - lo[1]
    starts = np.concatenate([triangles[:, i] for i in range(3)])
    ends = np.concatenate([triangles[:, (i + 1) % 3] for i in range(3)])
    rise = ends[:, 1] - starts[:, 1]
    level = np.abs(rise) < 1e-9
    count = max(1, int(tall / SHORT_BAND))
    left, right = 0.0, 0.0
    for low, high in ((lo[1] + tall * i / count, lo[1] + tall * (i + 1) / count) for i in range(count)):
        inside = (np.minimum(starts[:, 1], ends[:, 1]) <= high) & (np.maximum(starts[:, 1], ends[:, 1]) >= low)
        if not inside.any():
            continue
        a, b, flat = starts[inside], ends[inside], level[inside]
        climb = np.where(flat, 1.0, rise[inside])
        at = [a[:, 0] + (b[:, 0] - a[:, 0]) * np.where(flat, end, np.clip((edge - a[:, 1]) / climb, 0.0, 1.0)) for end, edge in ((0.0, low), (1.0, high))]
        first, last = float(np.min(at)), float(np.max(at))
        if last - first >= BODY_SPAN * wide:
            left, right = max(left, first - float(lo[0])), max(right, float(hi[0]) - last)
    return round(left, 3), round(right, 3)


def laid_width(file, along, mirror=False):
    width = bounds(file)[0]
    left, right = stone_short(file)
    scale = along / (width - left - right)
    shift = (right - left) / 2.0 * scale
    return width * scale, -shift if mirror else shift


def stone_of(p):
    file, mirrored = p.mesh.removeprefix("kit:").removesuffix(":m"), p.mesh.endswith(":m")
    if not p.mesh.startswith("kit:") or ":" in file:
        return p.x, p.y, p.ar
    left, right = stone_short(file)
    if not left and not right:
        return p.x, p.y, p.ar
    scale = 2.0 * p.ar / bounds(file)[0]
    shift = (left - right) / 2.0 * scale if mirrored else (right - left) / 2.0 * scale
    return p.x - shift * math.cos(p.yaw), p.y - shift * math.sin(p.yaw), p.ar - (left + right) / 2.0 * scale


def step_apart(g, courses):
    for at, laid in enumerate(courses):
        for p in laid if at % 2 else ():
            p.v += SEAM_STEP
            p.x, p.y = g.xy(p.u, p.v)


def along_of(g, yaw):
    (x0, y0), (x1, y1) = g.xy(0.0, 0.0), g.xy(1.0, 0.0)
    return math.copysign(1.0, math.cos(yaw) * (x1 - x0) + math.sin(yaw) * (y1 - y0))


def stone_share(rec, key):
    faces = rec["faces"]
    chosen = [(k, face, None, WALL, file_of(WALL, faces[face], key, face, 0)) for k, face in enumerate(("a", "b"))
              if face in faces and not faces[face].get("rock_behind")]
    if not chosen:
        return 1.0
    file = owner_of(chosen, rec)[4]
    return 1.0 - sum(stone_short(file)) / bounds(file)[0]


def mesh_name(file, mirror=False):
    return "kit:%s%s" % (file, ":m" if mirror else "")


def cut_name(file, cut):
    return "kit:%s:%s:%.3f:%.3f" % (file, CUT, *cut)


def cut_of(made):
    kind, _, window = made.partition(":")
    if kind != CUT:
        return None
    wide, low = window.split(":")
    return float(wide), float(low)


def cut_box(file, cut):
    lo, hi = box(file)
    wide, low = cut
    return (-wide / 2.0, 0.0, lo[2]), (wide / 2.0, hi[1] - lo[1] - low, hi[2])


def lining_name(file):
    """The mesh of `file` laid as a lining, LINING_DEPTH deep whatever the model's depth: its header row's `flat` (table()) is the share of the
    model's depth the game builds the mesh at (SideKitDraw.flattened(): its normals turned with it), drawn at depth 1.0, so the instance's pose
    squashes nothing (a MultiMesh turns normals by the pose itself, not its inverse transpose)."""
    return "kit:%s:%s" % (file, LINED)


def depth_of(file):
    """The depth across the side of module `file` at scale 1: its model's box, LOOK_WALL_DEPTH for a look's built piece."""
    if file.startswith(LOOK):
        return LOOK_WALL_DEPTH
    lo, hi = box(file)
    return max(hi[2] - lo[2], 0.01)


def look_of(row):
    """The index of look row [palette, saturation, wall look, tint] in LOOKS."""
    row = [str(row[0] or ""), round(float(row[1]), 3), str(row[2] if len(row) > 2 else ""), list(row[3]) if len(row) > 3 else [1.0, 1.0, 1.0]]
    if row not in LOOKS:
        LOOKS.append(row)
    return LOOKS.index(row)


def owner_family(e, given):
    owner = (e.get("owned_by") or {}).get("room")
    return next((f["family"] for k, f in given.items() if e.get(k) == owner), next(iter(given.values()))["family"])


def packed(*faces):
    return all(f["family"] in wall_kits.packs() for f in faces)


def leaf_row(row):
    """Whether way row `row` (ways.json.gz "sides") is a way with a leaf the game draws (WayObject): drawer way_object, a leaf of a kind."""
    return row.get("drawer") == "way_object" and (row.get("leaf") or {}).get("kind", "none") not in ("none", "")


def leaf_way(world, e):
    """Whether edge `e` (a pair, or one face of a split way, its row's key in `edge`) is a way whose row has a leaf (leaf_row()): the seat's
    demand (FIX.907): its line is its own in the plan (owners_before()), its kit wall falls back to its course (candidates())."""
    row = (world.get("way_sides") or {}).get((e or {}).get("edge") or (e or {}).get("key"))
    return bool(row) and leaf_row(row)


def decide(world, e):
    """Who lays edge `e`'s kit facts: 'lay' where the bake lays kit modules on it, 'field' where the side is a stone side between rooms of the open
    land (a low field wall: the land's course, Q2), 'client' where a face's kit wall is another pass's (its room in another storey, frame or the
    plates) or one face's alone (lone_face()), None where nobody lays a kit there: no face of the edge has kit facts, the open world outside a
    model's inside, or a way with a leaf (leaf_way()) between rooms of this world whose kit no pass has modules for (a face with no
    facts, a family with no pack): the seat's side always closes (FIX.907), so it is the room's way through its course, composed as any way
    (FIX.793 r8b: the answer the passes lay by, never undone after by stripping its facts). A battlement room's face is read through
    bake/side_pieces/battlements.py (with_facts(): its `low` run or kerb, FEAT.322)."""
    e = bl.with_facts(world, e)
    rooms = world["rooms"]
    faces = [e.get("kit_a")] + ([e.get("kit_b")] if e.get("b") else [])
    if not any(faces):
        return None
    on_land = e.get("a") in rooms and (not e.get("b") or e["b"] in rooms)
    named = named_way(world, e)
    if not named and not any(f.get("low") for f in faces if f) and not any(f.get("look") == "earth" for f in faces if f) and all(f.get("cause", "cave") == "stone" for f in faces + [across_of(world, e)] if f) and grounded(world, e) and not (on_land and way_in(world, e)):
        return "field" if on_land and all(faces) else None
    if world.get("open_world") and not named and not model_inside(world, e):
        return None
    if not on_land:
        return "client"
    if not all(faces) or not packed(*faces):
        return None if e.get("kind") in WAY_KINDS and leaf_way(world, e) and not lone_face(world, e, way=True) else "client"
    return "lay"


def named_ways():
    """The edge keys tools/place_by_hand/house_exceptions.json names under `kit_ways` (bake/shared/kit_ways.py): ways of the open land the user asked
    to have a kit wall and its gate (an exception to the open world's rule, ADR 0135), each with his words as its evidence."""
    return frozenset(kit_ways.kits())


def named_way(world, e):
    """Whether edge `e` is one of `world`'s `kit_ways` (named_ways(), set by side_compose.land_world() and side_pieces): the land's rule does not
    apply to it and decide() goes on as for any kit edge: the whole side a kit wall with the kit's gate in it. Only a way (it has a doorway)."""
    return bool(e.get("doorway")) and e.get("key") in (world.get("kit_ways") or ())


def model_inside(world, e):
    """Whether a model stands over a room of edge `e` (`world`'s `over`, side_small.model_rooms()): the one place the open world keeps kit facts,
    as that building's inside (side_small.under_model(): its kit walls seen from inside only, the model its outside; the rest held "model").
    FEAT.271 step 5 (the user, 2026-11-25: no kit walls in the open world; decided by the worker, 2026-11-26): on the world's land and its storeys
    (`open_world`, set by side_compose.land_world(), side_pieces and side_frames.world_storeys()) every other side with kit facts is the land's
    own, composed as any land side (its words, terrain, landforms; a way through it the land's way), never a kit wall: decide() None there.
    tests/test_open_world_kits.py forbids a kit module the bake lays on the world's frame outside a building model."""
    over = world.get("over") or {}
    return any(r in over for r in (e.get("a"), e.get("b")) if r)


def across_of(world, e):
    """The kit facts of the face across a way of one face split off a way between two frames (side_portals.one_face(): `kit_across`), where the
    pair's own verdict needs them: an open room's stone side whose other face is a building's or a cave's wall is that wall, room high with its
    doorway, as decide() lays the pair, not the low field wall (FEAT.67 S4c C1), in a frame's storey (`framed`: an instance, a world storey off 0,
    where the rooms' kit walls stood); None on the world's land (an open field's side onto a way in is its course with the gap, as the land border
    drew it: a room-high wall would stand alone in the field), under a way-in model (the model is the front) and for any other edge."""
    if e.get("b") or not e.get("kit_across") or not world.get("framed"):
        return None
    from bake.side_pieces import side_bodies as sb
    return None if sb.model_of(e["key"], world.get("models") or frozenset()) else e["kit_across"]


def way_in(world, e):
    """Whether open-land way `e` of one face (a Portal's way in split off by side_portals.one_face()) leads into built stone or a cave (its
    `kit_across` a building's or a cave's), with no way-in model or front of its own (side_bodies.model_of(), the portal's look "model": that
    front stays, D5 answer 6) and no secret (D4): the stone side it crosses is that building's or cave's front, the kit's arch or mouth in its
    wall (decide() 'lay'), not the low field wall's gap (FEAT.211, the user 2026-11-09). Only on the world's land: a frame's storey asks
    across_of()."""
    if world.get("framed") or e.get("b") or e.get("kind") not in WAY_KINDS or (e.get("kit_across") or {}).get("cause") not in ("building", "cave"):
        return False
    if (e.get("discovery") or {}).get("secret") or (e.get("door") or {}).get("secret") or (e.get("portal") or {}).get("look") == "model":
        return False
    from bake.side_pieces import side_bodies as sb
    return not sb.model_of(e["key"], world.get("models") or frozenset())


def grounded(world, e):
    """Whether every face of edge `e` whose room is one MMapper calls INDOORS that the game draws under the open sky (the edge bake's `outdoors_a`/
    `outdoors_b`, KitFace.outdoors(): its stone side is no building's, Q2) and has kit facts stands where a course can: a room of `world`'s
    rooms, not a plate, on the lowest deck of storey 0, and not under a coarse body (whose side_bodies.geo_of() leaves an INDOORS room's side to
    the room). A tower's top, battlements, a roof over another room or a ruin's room under a body: the low field wall cannot stand there, and
    their stone side stays the building's room-high wall (decide() 'lay'), FEAT.67 S4 B5."""
    for k in ("a", "b"):
        if e.get("outdoors_" + k) and e.get("kit_" + k):
            room = world["rooms"].get(e.get(k))
            if room is None or room.get("deck", 0) or room.get("z", 0) or e.get("coarse"):
                return False
    return True


def lone_face(world, e, way=False):
    """The edge to lay where closed kit edge `e` is 'client' only because one face is a full room of `world` with kit facts and the other is not
    (FEAT.67 S4 B2): that room's wall alone, its outer face plain (record()), as an edge of one face; None for any other edge. Keyed by the edge
    where the room across is a full room of `world` with no facts (an open room beside a building: the wall closes both sides), else by the faced
    room's face alone ("room:dir|", side_frames.face_key()): the room across is drawn smaller than its cell (FEAT.210) or stands in another
    storey or frame, and keeps its own side there. `way`: a way through such a wall too (S4b B11: a house's or a cave's door onto an open room,
    side_compose.plan_openings()), its doorway kept, only where the room across is a full room of `world` (a way to another frame is split into
    its faces first, bake/side_pieces/side_portals.py, S4c C1). None too where the face's look is copied from the room across and that room's
    own wall closes this side (wall_across()): the two would be one wall twice on one line."""
    crossing_way = way and e.get("kind") in WAY_KINDS and e.get("doorway") and (e.get("doorway") or {}).get("piece") != "client"
    if (e.get("kind") not in ("closed", "void") and not crossing_way) or not e.get("b") or (e.get("through") and not crossing_way) or e.get("dir_a") not in sc.SIDES:
        return None
    rooms = world["rooms"]
    full = {k: e[k] in rooms for k in ("a", "b")}
    faced = [k for k in ("a", "b") if full[k] and e.get("kit_" + k)]
    if len(faced) != 1:
        return None
    k = faced[0]
    o = "b" if k == "a" else "a"
    f = e["kit_" + k]
    if (f.get("cause", "cave") == "stone" and grounded(world, e)) or not packed(f) or (full[o] and e.get("kit_" + o)):
        return None
    if crossing_way and (not full[o] or not split_way.share_a_line(rooms[e["a"]], e["dir_a"], rooms[e["b"]], e.get("dir_b") or sc.opposite(e["dir_a"]))):
        return None
    here = e[k]
    side = e["dir_a"] if k == "a" else (e.get("dir_b") or sc.opposite(e["dir_a"]))
    if not crossing_way and wall_across(world, e, k, o, side):
        return None
    key = e["key"] if full[o] else "%s:%s|" % (here, side)
    one = {n: v for n, v in e.items() if n not in ("b", "dir_b", "kit_b", "closure_b") + (() if crossing_way else ("doorway", "door"))}
    one.update(key=key, a=here, dir_a=side, kit_a=f, closure_a=e.get("closure_" + k), edge=e["key"])
    st = pw.stretch_of(rooms, e)
    if st is not None:
        one["stretch"] = [list(st[0]), list(st[1])]
    return one


def wall_across(world, e, k, o, side):
    """Whether face `k` ("a" or "b") of closed edge `e`, its room's `side`, needs no wall of its own: its look is copied from the room across
    (bake/edges/kit_face.py pair_outside_faces(): `of`), that room `o` is one of the frame's rows but not of `world`'s rooms (another storey or
    deck of the same frame), and that room lays its wall on this line over the whole stretch: a kit side in its row with a look of its own and
    no low run, its foot at or under this room's floor and its top COVERS or more over it. False wherever one of these fails: a side is never
    left open."""
    f, g, rows = e["kit_" + k], e.get("kit_" + o), world.get("frame_rows") or {}
    mine, other = rows.get(e[k]), rows.get(e[o])
    if f.get("of") != e[o] or not g or g.get("of") or g.get("low") or g.get("cause", "cave") == "stone" or not packed(g) or not mine or not other or e[o] in world["rooms"]:
        return False
    if other[7][LETTERED.index(pw.OPPOSITE[side])] != KIT_SIDE:
        return False
    a, b = frame_rect.lattice_rect(mine), frame_rect.lattice_rect(other)
    axis = 1 if side in ("north", "south") else 0
    far = side in ("north", "east")
    if not meet.on_one_line(a[axis + 2 * far], b[axis + 2 * (not far)]) or b[1 - axis] > a[1 - axis] + meet.MEET_WITHIN or b[3 - axis] < a[3 - axis] - meet.MEET_WITHIN:
        return False
    floor, foot = (row[5] + row[4] * grid.LEVEL_HEIGHT for row in (mine, other))
    return foot <= floor and foot + grid.WALL_HEIGHT * min(other[6], 1.0) >= floor + COVERS


def ruined_of(world, room, kit, razed=""):
    """`kit`'s ruined variant where room `room` is ruined or razed in the record and the edge file's kit table has the variant, else `kit`."""
    ruined = razed or RUINED_KITS.get(kit)
    return ruined if ruined and ruined in TABLE and dz.ruined(world.get("desolation"), room) else kit


def airless(world, e, faces):
    rows, facts = world.get("frame_rows") or {}, world.get("frame_facts") or world["rooms"]
    stretch = pw.stretch_of(world["rooms"], e)
    if stretch is None or not any(wall_kits.windowed(f["kit"]) for f in faces.values() if f["kit"]):
        return []
    here, there, side = e.get("a"), e.get("b"), e.get("dir_a")
    axis = 0 if side in ("north", "south") else 1
    start, end = ((point[axis] - 0.5) * sc.CELL for point in stretch)
    spans = []
    for room, way in open_air.lookers(rows, [(here, side), (there, e.get("dir_b") or pw.OPPOSITE[side])]):
        stands = open_air.before(rows, room, way, facts, world.get("stands_before"))
        spans += open_air.shut_spans(stands, start, end, open_air.floor_of(rows[room]) + open_air.WINDOW_UP)
    return sorted(spans)


def walled_up(rec, u, length):
    return any(low <= u / length <= high for low, high in rec.get("airless") or ())


def record(world, e):
    e = bl.with_facts(world, e)
    given = {k: e["kit_" + k] for k in ("a", "b") if e.get("kit_" + k) and (k == "a" or e.get("b"))}
    if not given:
        raise ValueError("kit edge %s has no kit facts on either face (KitFace.of()): the edge bake owns them" % e.get("key"))
    roofed = len(given) == 2 and all(f.get("roofed") for f in given.values())
    rock = e.get("rock_face") if len(given) == 2 else None
    given = {k: f for k, f in given.items() if k != rock}
    faces = {}
    for k, f in given.items():
        kit = ruined_of(world, (e.get("owned_by") or {}).get("room") or e.get(k), str(f.get("face_kit", f.get("kit", "")) or ""),
                        str(f.get("ruin_kit", "")))
        faces[k] = {"look": [str(f.get("palette") or ""), f.get("saturation", -1.0), str(f.get("look") or ""), list(f.get("tint") or [1.0, 1.0, 1.0])],
                    "built": bool(f.get("built")), "kit": kit, "bare": False, "cause": str(f.get("cause", "cave")),
                    "under_rock": e.get(k) in (world.get("underground") or ()), "walls": str(f.get("walls") or ""),
                    "family": str(f.get("family") or ""), "pack": str(f.get("pack") or "")}
        if f.get("rock_kit"):
            faces[k]["rock_kit"] = str(f["rock_kit"])
        if f.get("roofed"):
            faces[k]["roofed"] = True
        if f.get("inner") or (not e.get("b") and (e.get("owned_by") or {}).get("room") not in (None, e.get("a"))):
            faces[k]["inner"] = True
        for name in ("across", "battlement", "art", "spike_height", "glazed"):
            if f.get(name):
                faces[k][name] = f[name]
        if f.get("crest") in CRESTS:
            faces[k]["crest"] = f["crest"]
            if f.get("crest_gaps"):
                faces[k]["crest_gaps"] = f["crest_gaps"]
    faces = slabbed(world, e, faces)
    lows = [float(f["low"]) for f in given.values() if f.get("low")]
    for k, o in (("b", "a"), ("a", "b")):
        if k not in faces and o in faces:
            outside = e.get("outside_kit") if o == "a" and "outside_kit" in e else (wall_kits.outer_kit(faces[o]["kit"]) or wall_kits.outside_kit(faces[o]["kit"]))
            faces[k] = outer_face(faces[o], outside, bool(e.get("outside_bare")) if o == "a" else False) if k != rock else rock_face(faces[o], e["kit_" + k])
    sill = front_sill(world, e)
    if sill is not None:
        faces = {k: dict(f, slab=sill) for k, f in faces.items()}
    deep = round(FACE_DEPTH * 2.2, 2)
    room = world["rooms"].get(e["a"], {})
    front = any((TABLE.get(f["kit"]) or {}).get("front") for f in faces.values()) and not roofed
    shut = airless(world, e, faces)
    return {"blocker": KIT, "family": owner_family(e, given), "by": "kit", "closing": True, "land": False, "plate": False, "fallback": False, "low": min(lows) if lows else 0.0,
            "hewn": any(f.get("hewn") for f in given.values()), "faces": faces, "post": str(e.get("side_kit") or ""), "storey": room.get("z", 0),
            "run": None, "i": 0, "at": [0.0, sc.CELL], "forward": True, "secondary": [],
            "depth": {"total": deep, "a": deep / 2.0, "b": deep / 2.0, "beyond": 0.0}, "seed": sc.seed_of(e["key"], KIT),
            **({"front": True} if front else {}), **({"blind": dict(e["blind"])} if e.get("blind") else {}), **({"airless": shut} if shut else {}), **({"rock_side": True} if rock else {})}


def outer_face(face, outside, bare):
    return {"look": [face["look"][0], face["look"][1], "" if outside else face["look"][2], [1.0, 1.0, 1.0]], "built": False, "kit": str(outside or ""),
            "bare": bare, "outer": True, "under_rock": face["under_rock"], "walls": face["walls"], "family": face["family"], "pack": face["pack"],
            "rock_behind": bool(face["under_rock"])}


def rock_face(face, cave):
    """The face of a side the cave's own rock draws (rock_sides.py): no kit of its own, whatever wall the room across, whose face is `face`, keeps. Of the `cave`
    room's own face it has whether a floor of its stands there (stands_on(): the built wall keeps its courses, so its arch never stands without wall round it) and
    `inner` (side_one_wall.two_insides(): a hand's gate of another kit may stand there)."""
    return dict(outer_face(face, "", False), rock_behind=True, built=bool(cave.get("built")), **({"inner": True} if cave.get("inner") else {}))


def kitted(e, rooms):
    return bool(rooms) and all(e.get("kit_" + k) for k in ("a", "b") if e.get(k) in rooms)


def inside_record(world, e, rec=None):
    if "entrance" not in (rec or {}):
        return dict(record(world, e), by="kit")
    plan = dict(rec, entrance={k: v for k, v in rec["entrance"].items() if k not in ENTRANCE_LOOK})
    return sc.with_look(e, dict(way_through(world, e, plan), by="kit"))


ENTRANCE_LOOK = ("frame", "leaf", "material", "opening", "found_leaf", "found_material")


def way_through(world, e, opening):
    """The kit's record of a way through kit edge `e` (KitFace.doorway() on the edge: decide() 'lay'), side_compose's plan of the opening `opening`
    kept for its entrance (at the side's middle: the doorway's place), whether it is a secret, and the frame; None where the room keeps it (the
    doorway swaps its own meshes: 'client')."""
    if (e.get("doorway") or {}).get("piece") == "client":
        return None
    rec = record(world, e)
    from bake.side_pieces import side_bodies as sb
    rec.update({"doorway": doorless(e), "door": bool(e.get("door")), "entrance": dict(opening["entrance"], width=WAY_GAP), "secret": bool(opening.get("secret")),
                "model": sb.model_of(e["key"], world.get("models") or frozenset()),
                "frame": opening.get("frame", "land"), "kind": e["kind"]})
    walk = walk_line.crossing(world, e)
    if e.get("door") and (e.get("flight_a") or e.get("flight_b")):
        rec = dict(rec, flight=True)
    return dict(rec, walk=walk) if walk else rec


def doorless(e):
    """The doorway of a way through kit edge `e`: the edge bake's (KitFace.doorway(), the one chooser of the piece and its file), read as it is
    (r8a: this decided the doorless arch a second time, in another order: a doorway prop in a kit with its own gate came out a gate here and a
    gap there). A copy, so the plan's record may carry it."""
    return dict(e["doorway"])


def slab_floors(surface):
    """{room: floor} of the plates of surface.json that are slabs (bake/sockets/waterway.py slabs()): the land under them is not their floor."""
    return {rid: float(p["f"]) for rid, p in ((surface or {}).get("plates") or {}).items() if p.get("slab")}


def slabbed(world, e, faces):
    """`faces` with `slab` on each face whose room (`e`'s a or b) stands on a slab (world["slabs"], slab_floors())."""
    slabs = world.get("slabs") or {}
    return dict(faces, **{k: dict(f, slab=slabs[e[k]]) for k, f in faces.items() if e.get(k) in slabs})


def front_sill(world, e):
    from bake.side_pieces import frame_hill
    if not e.get("front_door") or not world.get("slope"):
        return None
    hill, storey = world["slope"]
    if not hill.holds(e["a"]):
        return None
    return round(frame_hill.floor_at(hill, e["a"], e["front_door"], storey), 3)


def stand_on_slabs(world, sides, by_key, lone):
    """slabbed() the records of `sides` composed before the slabs were read (sides.json); a `lone` face's record is record()'s here."""
    for key, rec in sides.items():
        if rec.get("faces") and key in by_key and key not in lone:
            faces = slabbed(world, by_key[key], rec["faces"])
            if faces != rec["faces"]:
                sides[key] = dict(rec, faces=faces)


def on_slab(lows, faces):
    """Whether the higher floor of `lows` (ground_sides()) is a face's slab."""
    return any("slab" in faces.get(k, {}) and lows[i] >= max(lows[:2]) for i, k in enumerate("ab"))


def ground_sides(g, ground, u, half, faces=None, walls=True):
    """[a's floor, b's floor, the lowest ground under it] of a segment at u (half its width along): each room's floor FLOOR_IN beside the line
    (face a's room at v < 0), the lowest ground within ACROSS of the line either side. A face of `faces` with a `slab` has that floor. Read on
    `ground.floors` where the ground has one (side_frames.floors_beside()), for a wall's modules (`walls`): a way's arch reads `ground`."""
    us = [u + t * 2.0 * half for t in ALONG]
    out = []
    groups = ([-FLOOR_IN], [FLOOR_IN], [s * v for v in ACROSS for s in (-1.0, 1.0)])
    pts = [g.xy(x, v) for across in groups for x in us for v in across]
    every = (getattr(ground, "floors", ground) if walls else ground).at([p[0] for p in pts], [p[1] for p in pts])
    k = 0
    for across in groups:
        heights = every[k:k + len(us) * len(across)]
        k += len(us) * len(across)
        out.append(float(np.median(heights)) if len(across) == 1 else float(min(heights)))
    return [(faces or {}).get(face, {}).get("slab", out[i]) for i, face in enumerate("ab")] + [min(out)]


def seat(pieces, ground):
    """FIX.792, the one seat of every kit piece (a wall's module, a post, a doorway, a parapet, a seam; a full room's side or a small room's, shrunk
    into the world): its base never over the support (bake/side_pieces/support.py) under its own length, read along its yaw at the footing ring's points as
    the hanging rule reads it; a piece over it is drawn down to it and as much taller (a built floor's land wanders in from its rect, a step
    slopes under a lifted wall). A lower course then ends at its slot's lifted course as tiers() ends it, TIER_SINK into the lifted one's foot
    wherever seating drew that foot down (ADR 0403: one module a slot; under_lifted()). A post over a room of a lower storey (`ground.under`) is held
    out of it (over_lower_room()), drawn down or raised, and a course wholly inside it is taken out. Then each return is sized (closed_steps()).
    `pieces` {key: [Piece]}, after every side is laid (side_pieces.run())."""
    from bake.side_pieces import piece_footing
    stands = {}
    for key in sorted(pieces):
        own = ground.of(key)
        stands.setdefault(id(own), (own, []))[1].extend(p for p in pieces[key] if p.role.startswith("kit_") and getattr(p, "joins", None) is None)
    lows = []
    for own, ps in stands.values():
        if not ps:
            continue
        x, y, yaw = np.array([p.x for p in ps]), np.array([p.y for p in ps]), np.array([p.yaw for p in ps])
        half, tiled = np.array([max(p.wr, p.r) for p in ps]), np.array([p.role in TILED for p in ps], bool)
        under = piece_footing.line_feet(own, x, y, half, yaw, tiled).min(axis=1)
        lows.extend((p, low, own) for p, low in zip(ps, under))
    if not lows:
        return 0
    drawn, inside = 0, set()
    for p, low, own in lows:
        foot = float(low) if p.z > low and not getattr(p, "held_up", False) else p.z
        if p.role == "kit_post":
            foot = piece_footing.over_lower_room(p, foot, float(low), ground, own.at)
        if foot == p.z:
            continue
        raised = foot > p.z
        p.h, p.z = p.h + p.z - foot, round(foot, 3)
        if not raised:
            drawn += 1
        elif p.h <= TIER_SINK:
            inside.add(id(p))
        elif p.lift <= 0.0:
            p.held_up, p.lift = STACKED, 0.01
    for key in sorted(pieces):
        gone = under_lifted([p for p in pieces[key] if getattr(p, "joins", None) is None]) | {id(p) for p in pieces[key] if id(p) in inside}
        if gone:
            pieces[key] = [p for p in pieces[key] if id(p) not in gone]
        if any(getattr(p, "joins", None) is not None for p in pieces[key]):
            pieces[key] = closed_steps(pieces[key])
    return drawn


def modules_near(pieces):
    from bake.side_pieces import side_stretches as stretches
    cells = {}
    for key in sorted(pieces):
        for p in pieces[key]:
            if p.role == KIT and getattr(p, "joins", None) is None:
                cells.setdefault((math.floor(p.x / stretches.SLOT_CELL), math.floor(p.y / stretches.SLOT_CELL)), []).append((key, p))

    def near(p):
        cx, cy = math.floor(p.x / stretches.SLOT_CELL), math.floor(p.y / stretches.SLOT_CELL)
        return [row for dx, dy in itertools.product((-1, 0, 1), repeat=2) for row in cells.get((cx + dx, cy + dy), ())]
    return near


def under_lifted(ps):
    """One key's pieces `ps` (seat()): each unlifted module (TILED roles) ends TIER_SINK over the lowest foot of the lifted modules at its slot (one
    u), as tiers() lays it on the line's own floors; a lower course's STACKED ones end there too, though lifted off the land for T1. Returns the
    ids of those left no taller than TIER_SINK: the lifted course alone walls the slot."""
    feet = {}
    for p in ps:
        if p.role in TILED and p.lift > 0.0 and getattr(p, "held_up", False) != STACKED:
            feet[round(p.u, 3)] = min(feet.get(round(p.u, 3), p.z), p.z)
    gone = set()
    for p in ps:
        top = feet.get(round(p.u, 3)) if p.role in TILED and (p.lift <= 0.0 or getattr(p, "held_up", False) == STACKED) else None
        if top is not None and p.z + p.h > top + TIER_SINK:
            p.h = top + TIER_SINK - p.z
            if p.h <= TIER_SINK:
                gone.add(id(p))
    return gone


def lifted_in(lows):
    """Where across the line a wall lifted onto the higher floor stands (`lows` as ground_sides(): a's floor, b's, the line's): LIFT_IN inside
    the higher room's side (face a's room at v < 0), on its floor, not over the line's lower ground (FIX.792)."""
    return -LIFT_IN if lows[0] >= lows[1] else LIFT_IN


def stands_on(key, faces):
    """[whether the wall of side `key` stands on a's floor, on b's] (tiers()' `built`): each face's `built`, and a room's wall with nobody across
    (`key` "room:dir|") its own room's floor, however high the land outside."""
    alone = not key.split("|")[-1]
    return [alone or faces["a"]["built"], faces.get("b", {}).get("built", False)]


def tiers(lows, height, built, shared=True, slab=False, fronted=(False, False), housed=(False, False)):
    """[(foot, height, lifted)] of a segment whose ground is `lows` (a's side, b's, the line's), by B5's one rule (bake/side_plan/side_stand.py): a drop of
    FACE_STEP or more between the floors is the higher room's wall on its floor (the lower room's side is the face between); a smaller step is one
    wall stretched from the lowest ground, at most STRETCH_MOST (it reaches both floors), else a course of each room's own on its floor. Floors that
    agree (FLOOR_AGREE): one wall stretched over the drop from the lowest ground, or past STRETCH_MOST one on each built floor (the lower one
    stacked() up to the drop where both stand), on the higher floor where neither is built; `built` is stands_on()'s. `shared`: a wall of two rooms across the line (not a way's, nor a
    room's alone beside land), where that rule reads both floors. A lower course under a lifted one ends at the higher floor (FIX.793 C2: it
    rose a full height beside the lifted course, two slabs in one slot). `slab`: the higher floor is a slab (on_slab()), so past STRETCH_MOST a
    course under it always carries the wall down to the land. `fronted`: the bank beside (a's, b's) room is no face to show it -- it lies under the
    rock (FIX.1754), or the room across has no wall of its own, its face the plain outer one (FIX.1920): across a drop of FACE_STEP or more that
    room, if lower and built, has a course on its own floor too. `housed`: the room across (a's, b's) is a house over an open one (FIX.1907): no
    land bank stands under its floor, so it has that course as well. Either carries the wall the whole drop (FIX.1977: stacked())."""
    lo, hi, low = lows[2], max(lows[:2]), min(lows[:2])
    rise = hi - lo
    if shared and hi - low >= sstand.FACE_STEP:
        upper = (hi - TIER_SINK, height + TIER_SINK, True)
        lower = 0 if lows[0] < lows[1] else 1
        return [*stacked(lo, hi, height), upper] if built[lower] and (fronted[lower] or housed[lower]) else [upper]
    if (rise + height) / height <= STRETCH_MOST:
        return [(lo, height + rise, False)]
    return apart_courses(lows, height, built, shared, slab)


def apart_courses(lows, height, built, shared, slab):
    lo, hi, low = lows[2], max(lows[:2]), min(lows[:2])
    if slab or (shared and hi - low > sstand.FLOOR_AGREE):
        return [(lo, hi - lo, False), (hi - TIER_SINK, height + TIER_SINK, True)]
    high = 0 if lows[0] >= lows[1] else 1
    out = []
    if built[1 - high]:
        out += stacked(lo, hi, height) if built[high] else [(lo, height, False)]
    if built[high] or not any(built):
        out.append((hi - TIER_SINK, height + TIER_SINK, True))
    return out


def side_tiers(rows, built, shared, fronted, housed):
    """[(parts, set in)] of every segment of one side, `rows` [(lows, height, slab)]: tiers()' parts, and how far a lifted part stands off the line
    (lifted_in(), 0.0 on a slab with a course under it). Stretched or lifted is chosen once for the side: where one segment is lifted and another
    stretched over more than FLOOR_AGREE, every segment is lifted, on the lifted ones' side of the line. The side stays as tiers() says where that
    cannot be for them all: the higher floor takes no wall, or the floors of two segments step opposite ways."""
    laid = [tiers(lows, height, built, shared, slab, fronted, housed) for lows, height, slab in rows]
    alone = [(parts, 0.0 if slab and len(parts) > 1 else lifted_in(lows)) for (lows, _, slab), parts in zip(rows, laid, strict=True)]
    lifted = [v for parts, v in alone if parts[-1][2]]
    over = [max(lows[:2]) - lows[2] for (lows, _, _), parts in zip(rows, laid, strict=True) if not parts[-1][2]]
    if len(set(lifted)) != 1 or not over or max(over) <= sstand.FLOOR_AGREE:
        return alone
    out = []
    for (lows, height, slab), (parts, _) in zip(rows, alone, strict=True):
        if not parts[-1][2]:
            parts = apart_courses(lows, height, built, shared, slab)
            steps = abs(lows[0] - lows[1]) > sstand.FLOOR_AGREE
            if not parts or not parts[-1][2] or (steps and lifted[0] and lifted_in(lows) != lifted[0]):
                return alone
            if max(lows[:2]) - lows[2] <= TIER_SINK:
                parts = parts[-1:]
        out.append((parts, lifted[0]))
    return out


def stacked(lo, hi, height):
    """The courses [(foot, height, False)] of a wall from `lo` up to `hi`, as many as keep each within STRETCH_MOST of module height `height`, the
    upper ones sunk TIER_SINK into the one below (foot_course.lay()'s stack)."""
    count = max(1, math.ceil((hi - lo) / (height * STRETCH_MOST) - 1e-6))
    tall = (hi - lo + (count - 1) * TIER_SINK) / count
    return [(lo + i * (tall - TIER_SINK), tall, False) for i in range(count)]


def lay(P, g, rec, ground, index=None, left=None, over=None, shared=None, apart=None, yielded=()):
    """The pieces of kit edge `rec` on side frame `g` (P: bake/side_pieces/side_pieces.py, for its Piece): Piece objects with z set. Where the whole wall would
    stand in an exit's way (`index`: side_pieces' corridors by cell, T3), the way left clear (S4 B5): another room's way that crosses the side's line
    (two rooms on one cell line, a room drawn beside a tower's stair) gets a gap in the wall there, half walls either side as a kit doorway's but no
    doorway piece (the way is not this side's), widened until no piece stands in it. [] where it cannot be: a bridge's way along or over the side
    (its deck and approach, T9), or a way that does not cross the line or runs along it (the gaps would take more than GAP_MOST of the side;
    the closed side is then laid as its course, side_pieces.kit_course()). A side that is itself a way through keeps its doorway at its middle and leaves the other way its gap beside it, as any
    kit wall (modules(): the doorway's gap one of the gaps; a long way's face on a line another room's way out crosses, the catacombs' 95233
    north under 123147's way south, 2026-11-11). A way beside the side's end that does not cross it (a door of a room drawn smaller than its cell
    near the corner of the room it opens into, FEAT.210: 117674's door by 117719's north wall in Bree) first has the wall modules near it laid as
    half walls, whose narrower footprint keeps out of its way (split_near()). `left`, a list, gets the spans [(lo, hi)] along the side the wall
    leaves clear for other rooms' ways (side_pieces' `wall_extra`: the enclosure checks, T8 by a doorway, do not count them as gaps).
    FIX.532 (decided by Fable, 2026-11-15; the user on 93651 east: "there is NO exit leading east. Walls are completelly broken"; 2026-11-13:
    exits decide passage): a side with no exit is opened only for the way of a room drawn on its own rectangle (`shared`, a predicate of the
    way: side_small.same_place(); the two are one place there and the exit is real). Any other way across its line -- a one-face way of the
    room beside it that leads elsewhere, a way of a room a storey below or above, a room the layout drew on another's way -- is the layout's
    fault, never a hole in the wall: the wall stands whole and `over`, a dict, gets under "over" {the side's key: those ways' keys}
    (side_pieces' `over_ways`: T3 does not count the wall's pieces in those ways; the header lists them for the layout), and under "twin"
    the sides with no exit opened for a twin's way (the header's `twin_ways`). `apart`, a predicate of a way: a way on another storey
    (side_small.storey_apart(): their height ranges do not meet) is no way across the side at all: no gap, no `over` listing.
    One exception to "the wall stands whole", made after this layout (way_mouths.cut(), FIX.2030): where an exit in sight passes under the
    wall's room, a storey or a floor down, the wall starts at that room's floor across the mouth and the foot below it (the skirt) is cut; such a
    way leaves `over_ways` and is listed under `under_ways`. A hidden way never cuts. `yielded`
    [(lo, hi)]: the stretches of the line another key owns (side_stretches.plan()): the modules tile up to each, as round a gap, so none stands
    half over the owner's course (FIX.793 C2: a module kept by its centre outside the span reached 1.4 into 120171's wall in Bree)."""
    if rec.get("row"):
        from bake.side_pieces import side_houses
        return side_houses.lay(P, g, rec, ground, index, yielded)
    plan = layout(P, g, rec, ground, index, shared, apart, yielded)
    if plan is None:
        return []
    out, gaps, ignored = plan
    if ignored and over is not None:
        over.setdefault("over", {})[g.key] = sorted(ignored)
    if left is not None:
        left.extend((max(0.0, c - h), min(g.L, c + h)) for c, h in gaps.values())
    if gaps and over is not None and not rec.get("doorway"):
        over.setdefault("twin", {})[g.key] = sorted(gaps)
    return out


def stands(P, g, rec, ground, index=None, shared=None, apart=None):
    """Whether kit edge `rec` lays any module on side frame `g` (lay()'s answer before it lays: layout()): False where every module would stand in
    an exit's way (a way along the side, a bridge's: `kit_in_way`). The one predicate lay() and side_stretches' owners (side_pieces.owners_before():
    a kit way that lays nothing has no reason to own its line) ask; it reads the corridors (`index`) and the modules, both known before laying."""
    if rec.get("row"):
        return True
    plan = layout(P, g, rec, ground, index, shared, apart)
    return plan is not None and bool(plan[0])


def layout(P, g, rec, ground, index=None, shared=None, apart=None, yielded=()):
    """(modules, gaps {way key: (at, half)}, ignored way keys) of kit edge `rec` on side frame `g` (lay()'s rule, below), or None where the wall
    cannot stand clear of the ways (lay() []). Pure: no list or dict of the caller is written."""
    ignored = set()

    def hits_of(ps):
        return [w for w in ways_hit(P, g, ps, ground, index, apart) if w["key"] not in ignored]

    ceded = [((lo + hi) / 2.0, (hi - lo) / 2.0) for lo, hi in yielded]
    out = modules(P, g, rec, ground, ceded=ceded)
    hit = ways_hit(P, g, out, ground, index, apart) if index is not None and out else []
    if hit and not rec.get("doorway"):
        ignored = {w["key"] for w in hit if not w.get("bridge") and crossing(g, w) is not None and abs(w["ax"] * g.nx + w["ay"] * g.ny) >= WAY_ACROSS
                   and not (shared is not None and shared(w))}
        hit = [w for w in hit if w["key"] not in ignored]
    if hit and not rec.get("doorway") and all(not w.get("bridge") and crossing(g, w) is None for w in hit):
        split = split_near(g, hit, ceded, stone_share(rec, g.key))
        halved = modules(P, g, rec, ground, split=split, ceded=ceded) if split else []
        if halved and not hits_of(halved):
            return halved, {}, ignored
    gaps: dict = {}
    for _ in range(GAP_TRIES):
        if not hit:
            break
        if any(w.get("bridge") or crossing(g, w) is None for w in hit):
            if rec.get("low") and out and not any(w.get("bridge") for w in hit) and all(crossing(g, w) is None for w in hit):
                return out, {}, ignored
            return None
        for w in hit:
            gaps[w["key"]] = (crossing(g, w), gaps.get(w["key"], (0.0, WAY_GAP / 2.0 - GAP_STEP))[1] + GAP_STEP)
        if sum(min(g.L, c + h) - max(0.0, c - h) for c, h in gaps.values()) > g.L * GAP_MOST:
            return None
        out = modules(P, g, rec, ground, list(gaps.values()), ceded=ceded)
        hit = hits_of(out)
    if hit:
        return None
    return out, gaps, ignored


def split_near(g, ways, ceded=(), share=1.0):
    x1, y1 = g.xy(g.L, 0.0)
    tx, ty = (x1 - g.px) / g.L, (y1 - g.py) / g.L
    reach = [((w["cx"] - g.px) * tx + (w["cy"] - g.py) * ty, abs(w["ax"] * tx + w["ay"] * ty) * w["hl"] + abs(w["ax"] * g.nx + w["ay"] * g.ny) * w["hw"])
             for w in ways]
    return frozenset(round(m, 3) for m, mod, w in gapped_slots(g.L, ceded, share) if mod == WALL and any(abs(m - u) <= r + w / 2.0 for u, r in reach))


def crossing(g, w):
    """Where way `w` crosses side `g`'s line, as an offset along the side snapped to the half wall's width (so the modules tile it), None where the
    way's middle is off the line or past the side's ends."""
    x1, y1 = g.xy(g.L, 0.0)
    tx, ty = (x1 - g.px) / g.L, (y1 - g.py) / g.L
    dx, dy = w["cx"] - g.px, w["cy"] - g.py
    u, v = dx * tx + dy * ty, dx * g.nx + dy * g.ny
    if abs(v) > 0.5 or u < -w["hw"] or u > g.L + w["hw"]:
        return None
    return min(max(round(u / GAP_STEP) * GAP_STEP, 0.0), g.L)


def gapped_slots(length, gaps=(), share=1.0):
    cuts = sorted((max(0.0, c - h), min(length, c + h)) for c, h in gaps)
    merged = []
    for lo, hi in cuts:
        if merged and lo <= merged[-1][1]:
            merged[-1] = (merged[-1][0], max(merged[-1][1], hi))
        else:
            merged.append((lo, hi))
    edges = [0.0] + [x for lo, hi in merged for x in (lo, hi)] + [length]
    out = []
    for s, e in zip(edges[::2], edges[1::2]):
        if e - s <= TILE_LEAST:
            continue
        n = max(1, int(math.floor((e - s) / (GAP_STEP * share) + 0.5)))
        k = (e - s) / (n * GAP_STEP)
        walls, half = divmod(n, 2)
        start = s + GAP_STEP * k if half and s > 0.0 else s
        if half:
            out.append(((s if s > 0.0 else e - GAP_STEP * k) + GAP_STEP * k / 2.0, HALF, GAP_STEP * k))
        out += [(start + (i + 0.5) * SEGMENT * k, WALL, SEGMENT * k) for i in range(walls)]
    return sorted(out)


def in_ways(P, g, ps, ground, index):
    """Whether any of `ps` stands in the way of an exit near side `g` (way_clear.corridor_hits(), verify()'s T3)."""
    return bool(ways_hit(P, g, ps, ground, index))


def thin_of(p):
    """How far piece `p` reaches to each side of the line it lies along (way_clear.corridor_hits()'s THIN): a wall's module and a lining their
    model's depth as drawn, every other piece its visible radius."""
    if p.role not in (KIT, LINING) or not p.mesh.startswith("kit:"):
        return p.wr
    file, _, made = p.mesh[4:].partition(":")
    if file.startswith(LOOK):
        deep = LOOK_WALL_DEPTH / 2.0
    else:
        lo, hi = box(file)
        deep = max(abs(lo[2]), abs(hi[2]))
    return deep * (LINING_DEPTH / depth_of(file) if made == LINED else p.deep)


def thins(ps):
    known = {}
    for p in ps:
        of = p.role, p.mesh, p.deep, p.wr
        if of not in known:
            known[of] = thin_of(p)
    return [known[p.role, p.mesh, p.deep, p.wr] for p in ps]


def ways_hit(P, g, ps, ground, index, apart=None):
    """The ways of exits near side `g` (side_pieces' corridors) that any of `ps` stands in (way_clear.corridor_hits(), verify()'s T3), none on
    another storey (`apart`: side_small.storey_apart()); a doorway piece (way_clear.NONBLOCK_ROLES) stands in any way, as T3 lets it."""
    from bake.side_pieces import way_clear
    if not ps:
        return []
    x1, y1 = g.xy(g.L, 0.0)
    xs, ys = [p.x for p in ps] + [g.px, x1], [p.y for p in ps] + [g.py, y1]
    ps = [p for p in ps if p.role != LINING]
    blocking = [p for p in ps if p.role not in way_clear.NONBLOCK_ROLES]
    if not blocking:
        return []
    cols = [np.array([getattr(p, f) for p in blocking]) for f in ("x", "y", "wr", "h", "z")]
    out = []
    for w in P.corridors_near(index, min(xs), min(ys), max(xs), max(ys)):
        if apart is not None and apart(w):
            continue
        lying = None if w.get("bridge") else (np.array([p.yaw for p in blocking]), np.array([thin_of(p) for p in blocking]))
        sill = w.get("sill")
        at = ground.at if sill is None else lambda X, Y, z=sill: np.full(len(X), z)
        hit = way_clear.corridor_hits(*cols, at, w["cx"], w["cy"], w["ax"], w["ay"], w["hw"], w["hl"], lying=lying, head=w.get("head", way_clear.HEAD_ROOM))
        if sill is not None:
            hit = hit[(cols[4] + cols[3])[hit] > sill]
        if len(hit):
            out.append(w)
    return out


def solid_panel(row, file, blind):
    """`file` (a kit's file under wallkits/, without the folder), or the solid wall panel of kit `row` (its `wall`) in place of a panel with a
    window (wall_kits.windows()) where the face takes no window (`blind`): it looks into a room under the rock, or its room's words fill it
    with art (KitFace's `art`). A kit whose own wall has a window keeps it (none does)."""
    solid = (row.get("files") or {}).get("wall", "")
    if blind and file in wall_kits.windows() and solid and solid not in wall_kits.windows():
        return solid
    return file


def whole_file(file):
    """FIX.793 S1: whether `file` (under assets/, no extension) is a wall kit's WHOLE wall (the kit table's `whole` pieces, KitFace.table() from
    WallKitRule.whole_file(): a model carved all round, the desolation models' ruined runs): finished on both faces, it owns its slot at its
    full depth and takes no lining (owner_of(), modules())."""
    return any(file == wall_kits.kit_file((row.get("files") or {}).get(piece, "")) for row in TABLE.values() for piece in row.get("whole") or ())


def of_a_pair(face):
    kit = str(face.get("kit", ""))
    return bool(wall_kits.inside_kit(kit)) or wall_kits.is_inside(kit)


def wall_kit(face, key, side):
    """The kit a face's plain wall is cut from, by file_of()'s own choice: the face's kit or rock kit, else own_kit()."""
    kit = str(face.get("kit") or face.get("rock_kit") or "")
    row = TABLE.get(kit) or {}
    return kit if "wall" in (row.get("files") or {}) else own_kit(face, key, side)


def file_of(module, face, key, side, i, blind=None, drawn_by=None, paired=False):
    """The file a face's module is built of (RoomMaterials.dress_walls()): its walls' look's piece where it has one (dress_piece(): WallPieces), else
    its wall kit's piece where the kit stands in for the face's family (dress_in_kit(): a broken wall one of the kit's variants by the kit's share, else its
    plain wall; a bare outer face the plain wall; under the rock or behind art never a window, solid_panel()), else the family's own module."""
    piece = {DETAIL: "wall_detail", HALF: "wall_half"}.get(module, "wall")
    if face["look"][2]:
        return LOOK + face["look"][2] + "/" + piece
    row = TABLE.get(face["kit"] or face.get("rock_kit", "")) or {}
    if row:
        files, variants = row.get("files") or {}, (row.get("variants") or {}).get("wall_detail") or []
        source = drawn_by or face
        if source.get("bare") and "wall" in files:
            return wall_kits.kit_file(files["wall"])
        if piece == "wall_detail" and source.get("glazed"):
            return wall_kits.kit_file(solid_panel(row, wall_kits.window_file(face["kit"]), bool(blind or source.get("art"))))
        if blind is None:
            blind = bool(source.get("under_rock") or source.get("art"))
        if piece == "wall_detail" and variants:
            keep = random.Random(sc.seed_of(key, side, "variant", i)).random() < float(row.get("share", 1.0))
            return wall_kits.kit_file(solid_panel(row, variants[(sc.seed_of(key, side, "variants") + i) % len(variants)] if keep else files.get("wall", variants[0]), blind))
        if piece in files:
            return wall_kits.kit_file(solid_panel(row, files[piece], blind))
    if paired:
        raise ValueError("wall kit %s has no %s for its inside pair" % (str(face.get("kit", "")), piece))
    return own_module(module, face, key, side)


class NoKit(ValueError):
    """A worked face the edge bake gave neither a kit nor a look (FIX.793 T2): KitFace.room_kit() answers every worked face, so this is a bug
    there or in the edge's facts, and the bake stops with the edge named rather than draw the dungeon kit's slabs."""


def module_depth(file):
    """The scale across the side a wall's module `file` stands at: a whole wall its full depth, any other FACE_DEPTH of it."""
    return 1.0 if whole_file(file) else FACE_DEPTH


def own_kit(face, key, side):
    """The kit of a face its kit has no file for: the cave wall where the face is rock (the natural family or the cave pack), else the hewn
    wall; the kits of wall_kits.json's retired.natural_face. A worked face with no kit, no look and no stated dungeon stops the bake."""
    row = TABLE.get(face.get("kit")) or {}
    rock = face.get("pack") == wall_kits.packs()["natural"] or (not face.get("pack") and row.get("base") == "natural")
    natural = face.get("family") == "natural" or (rock and row.get("stone") != "hewn")
    if not (natural or face.get("pack") or face.get("kit")):
        raise NoKit("FIX.793 T2: the %s face of edge %s is worked with no kit, no look and no stated dungeon (KitFace.room_kit())" % (side, key))
    return wall_kits.natural_face("", "cave" if natural else "hewn")


def own_module(module, face, key, side):
    """The piece of a face its kit has no file for, from own_kit()."""
    piece = {DETAIL: "wall_detail", HALF: "wall_half"}.get(module, "wall")
    files = wall_kits.row(own_kit(face, key, side))["files"]
    return wall_kits.kit_file(files.get(piece) or files["wall"])


def draws_details(face):
    return float((TABLE.get(face["kit"]) or {}).get("share", 1.0)) > 0.0


def front_module(rec, face, u, length):
    bays = (TABLE.get(face["kit"]) or {}).get("front") if rec.get("front") else None
    return {"wall": WALL, "wall_detail": DETAIL}[bays[int(min(u, length - u) // SEGMENT) % len(bays)]] if bays else ""


def outer_choice(chosen, rec):
    for choice in chosen:
        face = rec["faces"].get(choice[1]) or {}
        if not face.get("inner") and wall_kits.inside_kit(str(face.get("kit", ""))):
            return choice
    return None


def owner_of(chosen, rec):
    """The face (a modules() choice (k, face, rng, module, file)) whose module stands in a slot: the outer face of a kit whose inside partner lines
    the room, a whole file's, else the face the way's piece is built for (chosen_face()), else the one there is."""
    outer = outer_choice(chosen, rec)
    if outer:
        return outer
    whole = [c for c in chosen if whole_file(c[4])]
    if whole:
        return whole[0]
    return next((c for c in chosen if c[1] == chosen_face(rec)), chosen[0])


def lined(chosen, own, faces):
    """The faces of `chosen` that take a lining on the slot `own` stands in: none beside a whole wall, unless the other face keeps its own inside."""
    return [] if whole_file(own[4]) and not one_wall.two_insides(faces.values()) else [c for c in chosen if c is not own]


def wall_span(rec, key):
    """{face: how far the wall beside the way through kit edge `rec` stands into that face's room from the side's line}, in the room's units: the owner
    face's module (a doorway's flanks are half walls, gapped_slots()) at the depth it is laid at, the other face's lining. The one span the
    doorway's piece, the leaf in it, an unfound secret's cover and the way's window stand in."""
    faces = rec["faces"]
    chosen = [(k, face, None, HALF, file_of(HALF, faces[face], key, face, 0)) for k, face in enumerate(("a", "b")) if not faces[face].get("rock_behind")]
    span = {"a": 0.0, "b": 0.0}
    if chosen:
        own = owner_of(chosen, rec)
        span.update({c[1]: LINING_DEPTH for c in lined(chosen, own, faces)})
        span[own[1]] = depth_of(own[4]) * module_depth(own[4])
    return span


def pack_height(family):
    return MODULES["%s/%s" % (wall_kits.packs()[family], WALL)][1]


def bankless(faces):
    """(fronted, housed) of faces {"a", "b"}, tiers()' two: whether the bank beside (a's, b's) room is no face to show the step."""
    fronted = [bool(faces.get(k, {}).get("under_rock") or faces.get(o, {}).get("outer")) for k, o in (("a", "b"), ("b", "a"))]
    housed = [bool(faces.get(o, {}).get("roofed") and not faces[o].get("under_rock") and not faces.get(k, {}).get("roofed"))
              for k, o in (("a", "b"), ("b", "a"))]
    return fronted, housed


def modules(P, g, rec, ground, gaps=(), split=frozenset(), ceded=()):
    """The modules of kit edge `rec` (lay()); `gaps` [(centre, half width)]: other rooms' ways the wall leaves clear (gapped_slots()); `split` the
    middles of the whole walls laid as two half walls instead (split_near()); `ceded` [(centre, half width)]: the spans of the side other keys own
    (side_stretches.plan()), the wall tiled up to them, split or not. A way's doorway with gaps beside it: its gap at the middle is one of them, the
    wall tiled round all (lay()). Every face is built in its own family: the standing module's, the lining's; a whole wall stands without a lining
    unless the other face keeps its own inside (one_wall.two_insides())."""
    faces, hewn = rec["faces"], bool(rec.get("hewn"))
    paired = wall_kits.paired_face(faces)
    if paired:
        for kit in {str(f.get("kit", "")) for f in faces.values() if f.get("kit")}:
            problem = wall_kits.pair_mismatch(kit)
            if problem:
                raise ValueError(problem)
    rock = {k: f.get("family") == "natural" for k, f in faces.items()}
    built = stands_on(g.key, faces)
    two_rooms = bool(g.key.split("|")[-1]) and not rec.get("doorway")
    fronted, housed = bankless(faces)
    looks = [look_of(faces[k]["look"]) for k in ("a", "b")]
    face_yaw = math.atan2(g.nx, -g.ny)
    ahead = along_of(g, face_yaw)
    runs = (ahead, -ahead)
    out, above, tiered, courses, closing, spans = [], [], False, [], [], []
    way = rec.get("doorway")
    low = float(rec.get("low") or 0.0)
    if low and not way:
        return parapet(P, g, faces, looks[0], face_yaw, low, ground, list(gaps) + list(ceded))
    blind = blind_of(rec, g, list(gaps) + list(ceded)) if not way and not low else {}
    slots = gapped_slots(g.L, ([(g.L / 2.0, WAY_GAP / 2.0)] if way or blind else []) + list(gaps) + list(ceded), stone_share(rec, g.key))
    if blind:
        slots = sorted(slots + [(g.L / 2.0, WALL, WAY_GAP)])
    if split and not way and not gaps:
        slots = [x for u, mod, w in slots for x in ([(u - w / 4.0, HALF, w / 2.0), (u + w / 4.0, HALF, w / 2.0)] if round(u, 3) in split else [(u, mod, w)])]
    through = closing_slot(rec, g, list(gaps) + list(ceded))
    glazed = any(f.get("glazed") for f in faces.values())
    pane = min((i for i, (_, slot, _) in enumerate(slots) if slot == WALL), key=lambda i: abs(slots[i][0] - g.L / 2.0), default=-1) if glazed else -1
    drawn = []
    for i, (u, slot, along) in enumerate(slots + through):
        across_way = i == len(slots)
        lows, climbs = with_crossing(rec, ground_sides(g, ground, u, SEGMENT / 2.0, faces))
        slab = on_slab(lows, faces) or climbs
        chosen, no_air = [], across_way or walled_up(rec, u, g.L) or None
        for k, face in enumerate(("a", "b")):
            if faces[face].get("rock_behind"):
                continue
            rng = random.Random(sc.seed_of(g.key, face, i))
            module = DETAIL if slot == WALL and not across_way and not (hewn and rock[face]) and rng.random() < DETAIL_SHARE and draws_details(faces[face]) else slot
            module = front_module(rec, faces[face], u, g.L) or module if slot == WALL and not across_way else module
            module = DETAIL if i == pane and faces[face].get("glazed") else module
            shown = dict(faces[face], glazed=i == pane) if faces[face].get("glazed") else faces[face]
            chosen.append((k, face, rng, module, file_of(module, shown, g.key, face, i, no_air)))
        if not chosen:
            continue
        own = owner_of(chosen, rec)
        if paired:
            closed = bool(no_air) or any(f.get("art") or (f.get("under_rock") and i != pane) for f in faces.values())
            own_at = next(j for j, item in enumerate(chosen) if item is own)
            owner_face = dict(faces[own[1]], glazed=i == pane)
            own_module_here = DETAIL if i == pane else own[3]
            chosen = [(k, f, rng, own_module_here, file_of(own_module_here, faces[f], g.key, own[1], i, closed, owner_face, of_a_pair(faces[f])))
                      for k, f, rng, module, file in chosen]
            own = chosen[own_at]
        k, face, rng, module, file = own
        natural, plain = rock[face] and not hewn, pack_height(faces[face]["family"])
        tiered = tiered or len(tiers(lows, plain, built, two_rooms, slab, fronted, housed)) != 1 or tiers(lows, 4.0, built, two_rooms, slab)[0][2]
        lining = lined(chosen, own, faces)
        height = bounds(file)[1]
        stretch = rng.uniform(1.03, 1.07) if natural else 1.02
        mirror = rng.random() < 0.5 and not whole_file(file)
        rise = rng.uniform(1.0, 1.08) if natural and module == WALL else 1.0
        lean = rng.uniform(-0.025, 0.025) if natural else 0.0
        shade = rng.randrange(SHADES) if natural else 1 + rng.randrange(3)
        drawn.append((i, u, along, across_way, lows, slab, own, lining, height * rise, plain * rise, stretch, mirror, lean, shade))
    sides_parts = side_tiers([(row[4], row[8], row[5]) for row in drawn], built, two_rooms, fronted, housed)
    for (i, u, along, across_way, _, slab, own, lining, _, least, stretch, mirror, lean, shade), (parts, set_in) in zip(drawn, sides_parts, strict=True):
        k, face, _, _, file = own
        slot_from = len(out)
        for foot, tall, lifted in parts:
            tall = max(tall, least + TIER_SINK) if lifted else tall
            footed = slab and lifted and len(parts) > 1
            v = set_in if lifted else 0.0
            laid_from = len(out)
            wide, shift = laid_width(file, along * stretch, mirror)
            out.append(piece(P, g, mesh_name(file, mirror), KIT, u + shift * runs[k], v, wide, tall, face_yaw + k * math.pi + lean, looks[k], shade,
                             foot, lifted, module_depth(file)))
            for lk, lface, lrng, _, lfile in lining:
                wide, shift = laid_width(lfile, along * stretch)
                out.append(piece(P, g, lining_name(lfile), LINING, u + shift * runs[lk], v, wide, tall, face_yaw + lk * math.pi + lean, looks[lk],
                                 lrng.randrange(SHADES) if rock[lface] and not hewn else 1 + lrng.randrange(3), foot, lifted, 1.0))
            for p in out[laid_from:]:
                p.held_up = footed
            if not lifted and foot > parts[0][0]:
                above += out[laid_from:]
        if across_way:
            closing = out[slot_from:]
            del out[slot_from:]
        else:
            courses.append(out[slot_from:])
            solid = file_of(WALL, faces[own[1]], g.key, own[1], i, True)
            spans.append((u - along / 2.0, u + along / 2.0, out[slot_from:], solid))
    if door_mesh(rec, g.key) and (WAY_ROLES[way["piece"]] != "kit_door" or fr.walled_both_sides(out, g.L / 2.0)):
        door = way_piece(P, g, rec, ground, looks, face_yaw, way, out)
        out.append(door)
        out += closed_round(g, door, out, closing, above)
    if blind and fr.walled_both_sides(out, g.L / 2.0):
        out.append(way_piece(P, g, rec, ground, looks, face_yaw, blind, out, True))
    out += returns(P, g, spans)
    step_apart(g, courses)
    for p in above:
        p.held_up, p.lift = STACKED, 0.01
    if not hewn and not tiered and not way and not blind and not gaps and not ceded:
        out += seams(P, g, ground, looks, face_yaw, {k: faces[k]["kit"] or faces[k].get("rock_kit", "") for k in ("a", "b") if rock[k] and not faces[k].get("rock_behind")})
    return out


def unmet(a, right, b, left):
    spans = [(max(a.z, b.z), min(a.z + a.h, b.z + b.h))]
    for p, others in ((a, right), (b, left)):
        for q in others:
            if q.role == KIT and abs(q.v - p.v) < abs(a.v - b.v) / 2.0:
                spans = beyond(spans, q)
    return spans


def beyond(spans, q):
    parts = [part for foot, top in spans for part in ((foot, min(top, q.z)), (max(foot, q.z + q.h), top))]
    return [(foot, top) for foot, top in parts if top > foot]


def fills_step(q, back, a, b):
    from bake.side_pieces import side_stretches as stretches
    cos, sin = math.cos(back.yaw), math.sin(back.yaw)
    if abs(math.sin(q.yaw - back.yaw)) > stretches.SLOT_PARALLEL or abs((q.y - back.y) * cos - (q.x - back.x) * sin) > stretches.SLOT_ACROSS:
        return False
    x, y, half = stone_of(q)
    middle = x * cos + y * sin
    ends = [p.x * cos + p.y * sin for p in (a, b)]
    return middle - half <= min(ends) + FACE_DEPTH / 2.0 and middle + half >= max(ends) - FACE_DEPTH / 2.0


def returns(P, g, spans):
    out = []
    for (_, end, left, near), (start, _, right, far) in itertools.pairwise(spans):
        if abs(end - start) > TILE_LEAST:
            continue
        for a, b in itertools.product([p for p in left if p.role == KIT], [p for p in right if p.role == KIT]):
            if abs(a.v - b.v) <= LIFT_IN / 2.0:
                continue
            fore = a if abs(a.v) > abs(b.v) else b
            aft = b if fore is a else a
            file = near if fore is a else far
            yaw = math.atan2(-g.dx, g.dy) if aft is b else math.atan2(g.dx, -g.dy)
            wide, shift = laid_width(file, abs(a.v - b.v) + FACE_DEPTH)
            v = (a.v + b.v) / 2.0 + shift * (math.cos(yaw) * g.nx + math.sin(yaw) * g.ny)
            foot = max(a.z, b.z)
            back = piece(P, g, mesh_name(file), KIT, end, v, wide, max(min(a.z + a.h, b.z + b.h) - foot, 0.0), yaw, fore.tint >> 8, fore.tint & 255,
                         foot, False, module_depth(file))
            back.joins = (a, left, b, right)
            out.append(back)
    return out


def closed_steps(ps, others=lambda p: ()):
    kept = {id(p) for p in ps}
    out = []
    for p in ps:
        joins = getattr(p, "joins", None)
        if joins is None:
            out.append(p)
            continue
        a, left, b, right = joins
        if id(a) not in kept or id(b) not in kept:
            continue
        spans = unmet(a, [q for q in right if id(q) in kept], b, [q for q in left if id(q) in kept])
        for q in others(p):
            if fills_step(q, p, a, b):
                spans = beyond(spans, q)
        for foot, top in spans:
            if top - foot <= TIER_SINK + 0.01:
                continue
            q = copy.copy(p)
            q.z, q.h, q.lift, q.joins = round(float(foot), 3), float(top - foot), max(a.lift, b.lift), None
            if not any((o.u, o.v, o.z, o.h) == (q.u, q.v, q.z, q.h) for o in out):
                out.append(q)
    return out


def railed(face):
    """Whether edge face `face` (`kit_a`, `kit_b`) carries a balustrade or an elven town's low wall (`crest`, set by kit_face.py and
    side_compose.low_town_walls(): one of RAILS): the closed side is that run (parapet()), so no town course
    (side_compose.town_courses()) and no low ring (city_ring.plan()) stands on it."""
    return (face or {}).get("crest") in RAILS


def parapet(P, g, faces, look, yaw, low, ground, gaps=()):
    """FIX.441: a wall top's parapet (`low` over the floor, KitFace.PARAPET_LOW): ONE plain course of the face's wall stone
    ("kit:<file>:box", role kit_plain, as side_frames.plank_pieces() lays), standing on the higher floor, never a room-high module; the spans
    other rooms' ways cross (`gaps` [(centre, half width)]) left clear. A battlement room's outer side (face a's `battlement` run, FEAT.322,
    bake/side_pieces/battlements.py) is its merlon run instead (no taller than bl.MOST; where the room's words give its
    spikes' height, the ring's palisade run, the taller stakes, `spike_height` over the floor), a face's `crest` (CRESTS: an earth wall top's
    turf, FIX.212, a balustrade, an elven town's low wall) its own: run()."""
    if faces["a"].get("battlement") == bl.RUN:
        file, high, _ = bl.piece_of(faces["a"].get("kit"), False)
        said, high = faces["a"].get("spike_height"), min(high, bl.MOST)
        if said:
            from bake.side_pieces import city_ring
            file, high = "../" + city_ring.stakes_file(), said + PARAPET_SINK
        return run(P, g, file, high, look, yaw, ground, gaps, "battlement", faces)
    crest = next((f["crest"] for f in faces.values() if f.get("crest")), "")
    if crest:
        file, high, _ = CRESTS[crest]
        return run(P, g, file, high, look, yaw, ground, list(gaps) + crest_gaps(g, faces), "crest", faces)
    from bake.side_pieces import side_frames as sf
    mesh = mesh_name(file_of(WALL, faces["a"], g.key, "a", 0)) + ":box"
    out = []
    for lo, hi in spans_of(g, gaps):
        lows = ground_sides(g, ground, (lo + hi) / 2.0, (hi - lo) / 2.0, faces)
        out.append(piece(P, g, mesh, PLAIN, (lo + hi) / 2.0, lifted_in(lows), hi - lo, low + PARAPET_SINK, yaw, look, 1, max(lows[:2]) - PARAPET_SINK, True, sf.PLANK_WALL[0]))
    return out


def crest_gaps(g, faces):
    origin, direction = (g.px, g.dx) if abs(g.dx) > abs(g.dy) else (g.py, g.dy)
    held = []
    for face in faces.values():
        for start, end in face.get("crest_gaps", ()):
            low, high = sorted(((start * sc.CELL - origin) / direction, (end * sc.CELL - origin) / direction))
            low, high = max(0.0, low), min(g.L, high)
            if high > low:
                held.append(((low + high) / 2.0, (high - low) / 2.0))
    return held


def spans_of(g, gaps):
    """The stretches [(lo, hi)] of side `g` the ways across it (`gaps` [(centre, half width)]) leave."""
    spans, at = [], 0.0
    for c, h in sorted(gaps):
        if c - h > at:
            spans.append((at, c - h))
        at = max(at, c + h)
    if at < g.L:
        spans.append((at, g.L))
    return spans


def rail_seats(g, faces, ground, u, half):
    """The faces (0 a, 1 b) of side `g` whose floor carries the rail module at `u` (`half` its width along): a slab's, or a room's own floor in a
    frame. An elven town's low wall also stands on open land and follows it down, so a room's floor carries it only where a room of a lower storey
    lies under that floor beside the module (piece_footing.over_lower(), MAPEDIT.1808)."""
    from bake.side_pieces import piece_footing
    floors = getattr(ground, "per_room", {})
    supported = set()
    for i, room in enumerate(side_key.rooms_of(g.key)):
        facts = faces.get("ab"[i], {})
        if not railed(facts):
            continue
        inside = [g.xy(u + t * 2.0 * half, (-FLOOR_IN, FLOOR_IN)[i]) for t in ALONG]
        if "slab" in facts or room in floors and (facts["crest"] != ELVEN_LOW or piece_footing.over_lower(inside, floors[room][1], ground)):
            supported.add(i)
    return supported


def run(P, g, file, high, look, yaw, ground, gaps, seed, faces=None):
    """FEAT.322: a battlement room's outer side, the merlon run of its look (bake/side_pieces/battlements.py piece_of()), or a face's crest (CRESTS: an
    earth wall top's turf, FIX.212, a balustrade, an elven town's low wall): an installed model, drawn in its own colours, `high` tall (PROPS), laid corner to corner in modules of about the
    model's length, each stretch the ways leave filled whole, standing on the walk's floor (the higher floor over a drop)."""
    file = wall_kits.kit_file(file)
    length = bounds(file)[0]
    out = []
    for lo, hi in spans_of(g, gaps):
        n = max(1, int(round((hi - lo) / length)))
        step = (hi - lo) / n
        for i in range(n):
            u = lo + step * (i + 0.5)
            lows = ground_sides(g, ground, u, step / 2.0, faces)
            mirror = random.Random(sc.seed_of(g.key, seed, i)).random() < 0.5
            floor = max(lows[:2])
            module = piece(P, g, mesh_name(file), KIT, u, 0.0, step, high, yaw + (math.pi if mirror else 0.0), look, 1,
                           floor - PARAPET_SINK, True, PROPS[file])
            module.held_up = seed == "crest" and any(lows[i] == floor for i in rail_seats(g, faces or {}, ground, u, step / 2.0))
            out.append(module)
    return out


def with_crossing(rec, lows):
    walk = rec.get("walk")
    if not walk or walk["joined"] or walk["height"] <= max(lows[0] + sstand.FLOOR_AGREE, lows[1] - sstand.FLOOR_AGREE):
        return lows, False
    return [walk["height"], *lows[1:]], True


def closing_slot(rec, g, gaps):
    lo, hi = g.L / 2.0 - WAY_GAP / 2.0, g.L / 2.0 + WAY_GAP / 2.0
    if not door_mesh(rec, g.key) or any(c - h < hi and c + h > lo for c, h in gaps):
        return []
    return [(g.L / 2.0, WALL, WAY_GAP)]


def flanks(g, ps):
    middle = g.L / 2.0
    course = [p for p in ps if p.role == KIT]
    nearest = (max((p.u for p in course if p.u <= middle), default=None), min((p.u for p in course if p.u >= middle), default=None))
    return [[p for p in course if p.u == u] for u in nearest if u is not None]


def closed_round(g, door, ps, closing, above=()):
    if not closing:
        return []
    top = max(p.z + p.h for p in closing)
    crown = min(max(p.z + p.h for p in flank) for flank in flanks(g, ps))
    out = []
    for p in closing:
        reach = crown if p.z + p.h > top - SEAM_STEP else p.z + p.h
        for lo, hi, over in ((p.z, min(reach, door.z), False), (max(p.z, door.z + door.h - TIER_SINK), reach, True)):
            if hi - lo <= (TIER_SINK if over else 0.0) + SEAM_STEP:
                continue
            part = copy.copy(p)
            part.role, part.z, part.h, part.v = door.role, round(lo, 3), hi - lo, p.v - SEAM_STEP
            part.x, part.y = g.xy(part.u, part.v)
            if over or any(p is q for q in above):
                part.lift, part.held_up = 0.01, True
            if not over:
                door.held_up = True
            out.append(part)
    return out


def course_at(g, ps, foot):
    stood = [(p.z, p.v) for flank in flanks(g, ps) for p in flank if p.z <= foot + sstand.FLOOR_AGREE]
    return max(stood)[1] if stood else 0.0


def course_beside(g, ps):
    middle = g.L / 2.0
    course = [p for p in ps if p.role == KIT]
    over = {p.u for p in course if getattr(p, "held_up", False)}
    course = [p for p in course if p.u not in over or p.held_up]
    nearest = (max((p.u for p in course if p.u <= middle), default=None), min((p.u for p in course if p.u >= middle), default=None))
    return min(((p.z + (TIER_SINK if p.lift > 0.0 else 0.0), p.z, p.v) for p in course if p.u in nearest), default=None)


def chosen_face(rec):
    return wall_kits.standing_face(rec.get("faces") or {})


def across_box(file):
    if file.startswith(LOOK):
        built = wall_kits.look_gates()
        model = built["models"].get(file.split("/")[1], "")
        if not model:
            half = float(built["depth"]) / 2.0
            return -half, half
        file = model
    lo, hi = box(file)
    return lo[2], hi[2]


def doorway_fit(file, near, far):
    """(scale, shift) across the side of doorway piece `file` in a wall that stands `near` into the room the piece is built for and `far` past the
    line (wall_span()): the piece's middle on the wall's middle, as deep as the wall where the model is deeper."""
    lo, hi = across_box(file)
    scale = min(1.0, (near + far) / max(hi - lo, 0.01))
    return round(scale, 4), round((far - near) / 2.0 - (lo + hi) / 2.0 * scale, 4) + 0.0


def fit_of(rec, key, file, blind=False):
    """doorway_fit() of doorway piece `file` in the wall of kit edge `rec`; a `blind` arch, an ornament on a whole wall, stands out of the far face as
    deep as the wall does on its own."""
    near = chosen_face(rec)
    span = wall_span(rec, key)
    return doorway_fit(file, span[near], span[near] if blind else span["b" if near == "a" else "a"])


def moved_in(ps):
    return next((p.moved for p in ps if p.role in ("kit_door", "kit_mouth")), 0.0)


def into_rooms(rec, key, lo, hi, moved):
    name = door_mesh(rec, key)
    if not name:
        return None
    scale, shift = fit_of(rec, key, name[4:])
    near = chosen_face(rec)
    shift += moved if near == "a" else -moved
    return {near: round(-(lo * scale + shift), 3), "b" if near == "a" else "a": round(hi * scale + shift, 3)}


def reach_of(rec, key, moved):
    name = door_mesh(rec, key)
    return {f: max(0.0, v) for f, v in into_rooms(rec, key, *across_box(name[4:]), moved).items()} if name else None


def jambs_of(rec, key, moved):
    half = float(((rec.get("doorway") or {}).get("opening") or {}).get("depth") or 0.0) / 2.0
    return into_rooms(rec, key, -half, half, moved) if half else None


def door_mesh(rec, key):
    """The mesh name of the piece in the way through kit edge `rec`, "" for a bare gap or a secret: the doorway's file (KitFace.doorway(), its file
    KitFace.way_piece()'s), a look's doorway too, whose face's look way_piece() chose (r8a: this chose the face again, cave and building first,
    where way_piece() took face a first). "" under a way-in model too (FIX.381:
    the model is the frame and holds its leaf; side_bodies.model_of(), a frame's own models on `rec`)."""
    return piece_mesh(rec.get("doorway") or {}, rec, key)


def piece_mesh(way, rec, key):
    from bake.side_pieces import side_bodies as sb
    if not way.get("file") or rec.get("model") or sb.model_of(key):
        return ""
    return mesh_name(way.get("drawn") or way["file"])


def blind_of(rec, g, gaps):
    blind = rec.get("blind") or {}
    lo, hi = g.L / 2.0 - WAY_GAP / 2.0, g.L / 2.0 + WAY_GAP / 2.0
    if not piece_mesh(blind, rec, g.key) or any(c - h < hi and c + h > lo for c, h in gaps):
        return {}
    return blind


def clear_of(rec):
    """[w, h] of the opening the doorway's piece in kit way `rec` cuts: the edge's `doorway.opening` as KitFace.doorway() wrote it
    (WayOpening, measured on the piece's model, FIX.922), read and never sized again; [] where it names none."""
    opening = (rec.get("doorway") or {}).get("opening") or {}
    return [opening["width"], opening["height"]] if opening.get("width") and opening.get("height") else []


def kit_look(e, rec, opening=None):
    """The look fields of the entrance of kit way `rec` (way_through(); FEAT.217, as side_frame.entrance_look() for the land): frame kit_doorway
    where a doorway's piece stands (door_mesh()), its leaf the edge bake's door's (DoorLook: kit, with the kit's own leaf, or a plank, a pair...),
    sized to the piece's clear opening (`opening`, the leaf fills it); frame none for a bare gap, under a way-in model (the model holds its leaf). A secret hangs its leaf in the doorway like any door (FIX.512, FIX.793 S3: no wall runs whole over a way; the game draws its cover),
    with its door's own found_leaf where it has one (none by default: the leaf is the door once found). `opening`: the kept one, else clear_of()."""
    door = e.get("door") or {}
    leaf, material = (str(door.get("leaf") or "none"), str(door.get("material") or "")) if door else ("none", "")
    if leaf == "none":
        material = ""
    found = {"found_leaf": door["found_leaf"], "found_material": door.get("found_material") or fr.FOUND_MATERIAL.get(door["found_leaf"], "")} \
        if rec.get("secret") and door.get("found_leaf") else {}
    if not door_mesh(rec, e["key"]):
        return dict({"frame": "none", "leaf": leaf, "material": material}, **found)
    opening = list(opening) if opening else clear_of(rec)
    return dict({"frame": "kit_doorway", "leaf": leaf, "material": material, **({"opening": opening} if opening else {})}, **found)


def way_piece(P, g, rec, ground, looks, face_yaw, way, laid, blind=False):
    name = piece_mesh(way, rec, g.key)
    width, height = bounds(name[4:])[:2]
    k = 0 if chosen_face(rec) == "a" else 1
    lows = ground_sides(g, ground, g.L / 2.0, width / 2.0, rec.get("faces"), walls=False)
    flight = bool(rec.get("flight")) and not blind
    raised = way["piece"] == "gate" and rec.get("door") and not flight and lows[k] > lows[2] + TIER_SINK
    deep, shift = fit_of(rec, g.key, name[4:], blind)
    foot = lows[k] - TIER_SINK if raised else model_floor.seated(name[4:], lows[2], lows[2])
    across, lifted, stands = 0.0, raised, False
    course, level = course_beside(g, laid), bool(g.key.split("|")[-1]) and abs(lows[0] - lows[1]) <= sstand.FLOOR_AGREE
    if course and not flight and (foot < course[0] - sstand.FLOOR_AGREE or (raised and course[0] > course[1])):
        across = 0.0 if level else course[2]
        foot, lifted, stands = model_floor.seated(name[4:], course[0], course[0]), True, True
    walk = None if blind else rec.get("walk")
    if walk and (walk["joined"] or walk["height"] > foot):
        across = 0.0 if level else course_at(g, laid, walk["height"])
        foot, lifted, stands = model_floor.seated(name[4:], walk["height"], walk["height"]), walk["height"] > lows[2], True
    door = piece(P, g, name, WAY_ROLES[way["piece"]], g.L / 2.0, (shift if k == 0 else -shift) + across, width, height, face_yaw + k * math.pi,
                 looks[k], 1, foot, lifted, deep)
    door.moved, door.held_up = across, stands
    return door


def seams(P, g, ground, looks, face_yaw, laid):
    """A natural wall's spurs: at each join but the middle one's neighbours' (MapRoomView.soften_seams(): 4 units either side of the middle), now
    and then, on each face, a unit in, small and turned any way, on the ground at its foot. A side too short to reach a join has none there."""
    out = []
    for k, (face, sign) in enumerate((("a", -1.0), ("b", 1.0))):
        if face not in laid:
            continue
        files = TABLE.get(laid[face], {}).get("files", {})
        stand_in = wall_kits.row(wall_kits.natural_face("", "cave"))["files"]["corner"]
        file = wall_kits.kit_file(files.get("spur") or files.get("corner") or stand_in)
        width, height = bounds(file)[:2]
        for u in (g.L / 2.0 - SEGMENT, g.L / 2.0 + SEGMENT):
            if u < 0.0 or u > g.L:
                continue
            rng = random.Random(sc.seed_of(g.key, face, "seam", round(u, 1)))
            if rng.random() > SEAM_SHARE:
                continue
            size, tall = rng.uniform(0.28, 0.42), rng.uniform(0.35, 0.8)
            v = sign * rng.uniform(0.9, 1.15)
            x, y = g.xy(u, v)
            lx, ly = g.xy(u, 0.0)
            foot = float(min(ground.at([x, lx], [y, ly]))) - SEAM_SINK
            out.append(piece(P, g, mesh_name(file), "kit_seam", u, v, width * size, height * tall,
                             rng.uniform(0.0, 2.0 * math.pi), looks[k], rng.randrange(SHADES), foot, False, size))
    return out


def meet_runs(sides, geos, pieces):
    """Close the corners of the crest runs (run(): each centred on its side's line, from corner to corner): where two sides' runs of one height end at one
    corner square to each other, the run along x goes on half the other's depth and fills the corner square, the run along y ends against it. A
    corner where more runs meet has one going straight through and is closed already. Returns how many corners it closed."""
    ends = {}
    for key, ps in pieces.items():
        crest = (sides.get(key) or {}).get("faces") and next((f["crest"] for f in sides[key]["faces"].values() if f.get("crest")), "")
        if not crest:
            continue
        g, mesh = geos[key], mesh_name(wall_kits.kit_file(CRESTS[crest][0]))
        for p in ps:
            for sign, u in ((-1.0, 0.0), (1.0, g.L)):
                if p.mesh == mesh and abs(p.u + sign * p.wr - u) < 0.02:
                    x, y = g.xy(u, 0.0)
                    ends.setdefault((round(x, 1), round(y, 1), round(p.z, 1)), []).append((g, p, sign))
    closed = 0
    for corner in sorted(ends):
        met = ends[corner]
        if len(met) != 2 or abs(met[0][0].dx * met[1][0].dx + met[0][0].dy * met[1][0].dy) > 0.1:
            continue
        deep = [abs(box(p.mesh[4:])[1][2] - box(p.mesh[4:])[0][2]) * p.deep for _, p, _ in met]
        for (g, p, sign), across in zip(met, reversed(deep), strict=True):
            more = across / 2.0 if abs(g.dx) > abs(g.dy) else -across / 2.0
            p.u += sign * more / 2.0
            p.wr, p.ar = p.wr + more / 2.0, p.ar + more / 2.0
            p.x, p.y = g.xy(p.u, p.v)
        closed += 1
    return closed


def corner_end(ends, sides):
    """The end (kit, side, u) whose post stands at a corner of the sides `ends`: the first, or, where that one is of hewn stone, the first of a side the cave's
    rock draws beside a built room's wall (rock_sides.py), whose wall alone is seen there."""
    first = min(ends)
    return min([end for end in ends if sides[end[1]].get("rock_side")] or [first]) if wall_kits.row(first[0]).get("stone") == "hewn" else first


def lay_posts(P, sides, geos, ground, index, pieces, by_kind, by_role, counts, scales=None, given=None):
    scales = scales or {}
    below = {}
    for w in ground.doorways:
        below.setdefault((math.floor(w["cx"] / P.CELL), math.floor(w["cy"] / P.CELL)), []).append(w)
    corners = {}
    for key, ps in pieces.items():
        rec = sides.get(key) or {}
        row = TABLE.get(rec.get("post") or "") or {}
        if rec.get("blocker") != KIT or rec.get("low") or rec.get("row") or not ps or "corner" not in (row.get("files") or {}) or row.get("base") not in (rec["family"], "natural"):
            continue
        from bake.side_pieces import city_ring, piece_footing
        if all(city_ring.is_ring_piece(p) for p in ps):
            continue
        g = geos[key]
        for u in (0.0, g.L):
            if any(a - 1e-6 <= u <= b + 1e-6 for a, b in (given or {}).get(key, ())):
                continue
            x, y = g.xy(u, 0.0)
            corners.setdefault((round(x * 2.0) / 2.0, round(y * 2.0) / 2.0, rec.get("storey", 0)), []).append((rec["post"], key, u))
    for corner in sorted(corners):
        kit, key, u = corner_end(corners[corner], sides)
        g, rec, row, stands = geos[key], sides[key], TABLE[kit], ground.of(key)
        varied = (row.get("variants") or {}).get("corner") or []
        file = wall_kits.kit_file(varied[sc.seed_of("corner", *corner) % len(varied)] if varied else row["files"]["corner"])
        s = min(min(float(scales.get(k, 1.0)) for _, k, _ in corners[corner]), 1.0)
        width, height, mx, mz = (s * v for v in bounds(file))
        x, y = corner[0] - mx, corner[1] + mz
        lows = ground_sides(g, stands, u, width / 2.0, rec["faces"])
        near = [(corner[0] + dx * width / 2.0, corner[1] + dy * width / 2.0) for dx in (-1, 0, 1) for dy in (-1, 0, 1)] + [(x, y)]
        lows[2] = min(lows[2], float(min(stands.at([p[0] for p in near], [p[1] for p in near]))))
        built = stands_on(key, rec["faces"])
        posts = []
        slab = on_slab(lows, rec["faces"])
        parts = tiers(lows, min(POST_TOP * s, height), built, False, slab)
        for foot, tall, lifted in parts:
            p = piece(P, g, mesh_name(file), "kit_post", u, 0.0, width, tall, 0.0, look_of(rec["faces"]["a"]["look"]), 2, foot, lifted, s)
            p.x, p.y, p.held_up = x, y, lifted and len(parts) > 1
            p.floor = round(float(piece_footing.own_floor(lows, built)), 3)
            if not lifted and foot > parts[0][0]:
                p.held_up, p.lift = STACKED, 0.01
            posts.append(p)
        if in_ways(P, g, posts, stands, index):
            counts["kit_posts_left_for_ways"] += 1
            continue
        if in_ways(P, g, posts, stands, below):
            counts["kit_posts_left_for_lower_doors"] += 1
            continue
        pieces[key] = pieces[key] + posts
        by_kind[KIT] += len(posts)
        by_role.update(p.role for p in posts)
        counts["kit_posts"] += len(posts)


def piece(P, g, mesh, role, u, v, along, tall, yaw, look, shade, foot, lifted, deep):
    """One module as a Piece: its footing radius nil (it stands on the lowest ground under it, not on its hull: T1 reads the middle), its half length
    along the side `along` / 2, its colour the look and shade (the file's rgb). `lifted`: on the higher floor of a drop, over the line's ground.
    `deep`: the model's scale across the side, the one the laid piece is drawn at (kit_batches.assemble()), shrunk with the piece (side_small.shrink())."""
    p = P.Piece(g, mesh, role, u, v, 0.01, along / 2.0, tall, yaw, (look << 8) | shade, 0.0, 1000.0, KIT, lift=0.01 if lifted else 0.0, wr=along / 2.0)
    p.z = round(foot, 3)
    p.deep = deep
    return p


def names(pieces):
    """The kit mesh names among `pieces`, sorted: appended to the file's meshes after side_pieces.MESHES."""
    return sorted({p.mesh for p in pieces if p.mesh.startswith("kit:")})


def own_of(file):
    """The tint a wall kit's file keeps its own colours in (TABLE `own`: the kits that share a file share it), or None: the room's palette."""
    for row in TABLE.values():
        files = list((row.get("files") or {}).values()) + [f for v in (row.get("variants") or {}).values() for f in v]
        if file in {wall_kits.kit_file(own) for own in files} and row.get("own"):
            return row["own"]
    return None


def table(kit_meshes):
    """The header's `kits`: per kit mesh name its file, the module's width and height (what w and h are measured against), the depth a wall of it
    stands at, whether it is the mirrored copy, a wall kit's own colours (`own`), a look's piece (`look`, `piece`: no file); and the looks."""
    meshes = {}
    for name in kit_meshes:
        file, _, mirror = name[4:].partition(":")
        if mirror == LINED:
            width, height = bounds(file)[:2]
            meshes[name] = {"path": "" if file.startswith(LOOK) else ROOT % file, "width": width, "height": height, "depth": 1.0, "mirror": False,
                            FLAT: round(LINING_DEPTH / depth_of(file), 4)}
            if file.startswith(LOOK):
                meshes[name]["look"], meshes[name]["piece"] = file.split("/")[1:3]
            if own_of(file):
                meshes[name]["own"] = own_of(file)
            continue
        if mirror == BOX:
            from bake.side_pieces import side_frames as sf
            meshes[name] = {"path": "" if file.startswith(LOOK) else ROOT % file, "width": 1.0, "height": 1.0, "depth": sf.PLANK_WALL[0], "mirror": False,
                            BOX: True}
            if file.startswith(LOOK):
                meshes[name]["look"], meshes[name]["piece"] = file[len(LOOK):].split("/", 1)
            continue
        cut = cut_of(mirror)
        if cut:
            lo, hi = cut_box(file, cut)
            meshes[name] = {"path": ROOT % file, "width": round(hi[0] - lo[0], 3), "height": round(hi[1] - lo[1], 3), "depth": PROPS[file],
                            "mirror": False, "own": [1.0, 1.0, 1.0], CUT: cut[1]}
            continue
        if file in PROPS:
            width, height = bounds(file)[:2]
            meshes[name] = {"path": ROOT % file, "width": width, "height": height, "depth": PROPS[file], "mirror": mirror == "m", "own": [1.0, 1.0, 1.0]}
            continue
        width, height = bounds(file)[:2]
        facts = {"path": "" if file.startswith(LOOK) else ROOT % file, "width": width, "height": height, "depth": module_depth(file), "mirror": mirror == "m"}
        if file.startswith(LOOK):
            facts["look"], facts["piece"] = file.split("/")[1:3]
        if own_of(file):
            facts["own"] = own_of(file)
        meshes[name] = facts
    return {"meshes": meshes, "looks": LOOKS}


def mesh_index(ps, fixed):
    """The file's mesh number of each piece: `fixed` (side_pieces.MESHES) first, then the kit meshes (names()), as the header lists them."""
    order = {name: i for i, name in enumerate(list(fixed) + names(ps))}
    if len(order) > 65536:
        raise SystemExit("side pieces: %d mesh names, the file's mesh is two bytes" % len(order))
    return np.array([order[p.mesh] for p in ps], np.uint16)
