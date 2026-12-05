"""Kit modules on the sides of the world's land (FEAT.67 P2.2 S3.3: B1 the cave kit's rock, B2 buildings and dressed stone).

A closed side whose faces the room's own builders wall with a kit (src/shared/rooms/kit_face.gd, written by the edge bake as `kit_a` and `kit_b` on
data/world/edges.json.gz, the wall kits' files as its `kit_table`) gets the kit's modules from the bake, laid as MapRoomView.build_cave_boundary()
lays them and RoomMaterials.dress_walls() dresses them: four wall segments a side, back to back on the side's line (one carved towards each room),
now and then the broken wall in place of one, mirrored end to end half the time, a spur of rock against a natural wall's joins (soften_seams()),
each in one of the shades; each face built of the wall kit of the room it looks into, or of its walls' own look (timber, rough stone, earth, cloth:
WallPieces), in that room's palette and tint; and one post at each corner of a side whose kit has one (build_end_posts()). SideDraw draws them
(src/runtime/world/side_draw.gd and side_kit_draw.gd) and the room's builders stand down there (SidePieces.kit_drawn()): one drawer a side.

  which edges   decide(): every face of the edge stands on the world's land and has kit facts, and one of them is a cave's or a building's
                (`lay`); a stone side between rooms of the open land is the bake's low field wall, never the room-high kit wall (the user,
                2026-11-08, Q2: `field`, side_compose lays a drystone wall), also where a room MMapper calls INDOORS is under the open sky (a
                deathtrap's fall: KitFace's `built` honours outdoors(), S4 B5) unless it stands over another room (a tower's top: grounded()); a face with none while the other has some (a small room, a room up
                a tree) leaves the edge to the room's builders (`client`: no piece, no record, `kit_client`). On the world's land and its storeys
                (`open_world`) only a building model's inside keeps its kit walls (model_inside(), FEAT.271 step 5): every other side is the land's
  heights       each segment stands on the lowest ground under it on either side of the line (RoomGroundFrame.lowest_ground()'s rule); over a
                drop it is stretched from the lower floor to the module's height over the higher one, as RoomSides.build_side() stretches a
                wall standing in a face, at most STRETCH_MOST; past that it stands at its own height on the floor of each built room
                (MapPresentation.built_room(): a cave is one), the lower drawn down to the drop, on the higher floor where neither is built
                (RoomSides.stand_in_tiers(), FIX.103); the room's face between the floors stays the room's (RoomFaces)
  the file      a module is a side_pieces.bin record: mesh "kit:<file>" (":m" its mirrored copy; <file> under assets/, "cavekit/template-wall",
                "wallkits/dwarven/wall", or "look/<look>/<piece>" for a wall look WallPieces builds), role kit_wall, kit_seam or kit_post, w
                the footprint along the side (the module's width times its stretch), h its height in units, rgb the look (r << 8 | g, an index
                into the header's kits `looks`: [palette, saturation, wall look, tint [r, g, b]] of the room the face looks into) and b the
                shade (0..4, MapRoomView.SHADES). The header's `kits` table: {"meshes": {name: {path, width, height, depth, mirror, own?, look?,
                piece?}}, "looks"}. `depth` is the module's scale across the side (CaveKit.FACE_DEPTH), 0 for "as along" (a spur, a post);
                `own` the tint a kit's piece keeps its own colours in (WallKitRule.own_colour(), tint_of()); a look's piece has no path, its
                `look` and `piece` name it (WallPieces.mesh()).

  ways through  (sub-step C) an opening, an open way or a drawn way through a kit wall (KitFace.annotate()'s `doorway` on the edge) is the
                kit's too: a wall at each end, a half wall either side of the middle and between them the doorway's piece (KitFace.doorway(): a
                door's arch, the rock's mouth, an open archway: role kit_door or kit_mouth, single, straddling, full depth) or a bare gap, as
                CaveKit.segments() lays them; the entrance stands at the side's middle and its row in the header's `entrances` carries the
                piece's mesh (door_mesh()): the room hangs the leaf in it (RoomSides.build_side(), DoorArch). A secret's wall runs whole and
                is not framed (the user, 2026-11-08, D4). A tunnel's way into a cavern narrows to the mouth on the cavern's side (R4b): its
                walls meet the opening as any doorway's. Way-in models (FIX.381) are their own frame: no kit piece under one.
"""
from __future__ import annotations

import json
import math
import os
import random
import re
import struct

import numpy as np

from bake import battlements as bl
from bake import coarse_bodies as cb
from bake import desolation as dz
from bake import side_compose as sc
from bake import side_frame as fr
from bake import side_stand as sstand

KIT = "kit_wall"
WAY_KINDS = ("opening", "drawn", "open")      # a way through a kit wall (side_frames.KIT_WAY_KINDS): its doorway, gap or mouth
PLAIN = "kit_plain"             # a plain box of a kit's stone ("kit:<file>:box", BOX): a plank door's wall (side_frames.plank_pieces(), FIX.133); no kit module
ROLES = ("kit_wall", "kit_seam", "kit_post", "kit_door", "kit_mouth", PLAIN)
BOX = "box"                     # the mesh name's suffix of a kit file drawn as a plain box in its stone (SideKitDraw: a unit box, foot at 0)
WAY_ROLES = {"gate": "kit_door", "gate_open": "kit_door", "gate_rock": "kit_mouth"}       # the piece in a way through (KitFace.doorway())
PACKS = {"natural": "cavekit", "worked": "dungeonkit"}       # CaveRule.FAMILIES: the packs' module sizes; no face's file by default (own_module())
CAVE_PACK, DUNGEON_PACK = PACKS["natural"], PACKS["worked"]
ROOT = "res://assets/%s.glb"                                 # a module's file under assets/ (CaveRule.ROOT, WallKitRule.ROOT)
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# The modules a cave wall is laid of, by file: (width along the side, height), in the module's own units. tests/side_draw_smoke.gd holds these to
# the meshes' bounds, so a module changed in the pack and not here goes red. A wall kit's file is measured from its model (bounds()).
MODULES = {
    "cavekit/template-wall": (4.0, 4.05), "cavekit/template-wall-detail-a": (4.0, 4.4), "cavekit/template-detail": (2.64, 4.35),
    "dungeonkit/template-wall": (4.0, 4.15), "dungeonkit/template-wall-detail-a": (4.0, 4.23), "dungeonkit/template-detail": (1.79, 4.23),
}
WALL, DETAIL, SPUR, HALF = "template-wall", "template-wall-detail-a", "template-detail", "template-wall-half"
WAY_GAP = 4.0                   # the gap the half walls leave about the middle: the way's entrance (its doorway's piece fills it)
GAP_STEP = 2.0                  # a half wall's width: a gap left for another room's way is centred and widened by it (lay(), S4 B5)
TILE_LEAST = 0.05               # a stretch of a side shorter than this between gaps or a gap and a corner gets no module (gapped_slots())
GAP_TRIES = 4                   # how often lay() widens the gaps before it leaves the wall to the room
WAY_ACROSS = 0.9                # a way whose axis is this near the side's normal runs across the side (side_small.crosses())
GAP_MOST = 0.5                  # the most of a side the gaps may take: past it the way runs along the side and the wall is the room's
WALLKITS = "wallkits/"          # WallKitRule.ROOT: a wall kit's files
LOOK = "look/"                  # a wall look's piece, built by WallPieces (no file of the bake's)
LOOK_SIZE = (4.0, 4.15)         # WallPieces: HALF * 2 wide, HEIGHT high (its timber models are fitted to the same module)
LOOK_GATE = {"": (4.4, 4.15), "timber": (4.4, 4.4)}      # WallPieces: its doorway, GATE_HALF * 2 wide, its walls' HEIGHT high (build_gate()); the timber model's
SEGMENT = 4.0                   # CaveKit.SEGMENT: four a side
FACE_DEPTH = 0.5                # CaveKit.FACE_DEPTH: each face takes half the module's depth, the two meet back to back on the line
DETAIL_SHARE = 0.35             # MapRoomView.vary_wall(): a share of the walls is the broken one (WallKitRule.VARIED_SHARE)
SHADES = 5                      # MapRoomView.SHADES
STRETCH_MOST = 1.5              # RoomSides.FACE_STRETCH_MOST
PARAPET_SINK = 0.05             # FIX.441: the parapet's foot this far under the higher floor (its h stays under the rule's top)
TIER_SINK = 0.35                # RoomSides.TIER_SINK: a wall on the higher floor has its foot this far under it
SEAM_SINK = 0.1                 # how far a spur's foot goes under the ground at it
SEAM_SHARE = 0.55               # soften_seams(): a spur at a join of a natural wall now and then, each face
POST_TOP = 4.4                  # MapRoomView.END_POST_TOP: a post never taller than the arch over a doorway
ACROSS = (0.0, 0.5, 1.0)        # where the ground under a segment is read across the line, each way (units): its foot is the lowest
FLOOR_IN = 3.0                  # and how far in each room's floor beside it is read (the land's points are 2 units apart: a cliff on the line slopes)
LIFT_IN = 1.0                   # a wall lifted onto the higher floor of a drop stands this far inside that room's side of the line, its foot on that
                                # floor: on the line it hung over the land falling away (FIX.792: the support there is the lower ground)
ALONG = (-0.45, -0.2, 0.0, 0.2, 0.45)     # and along it, of the segment's width

LOOKS: list = []                # [palette, saturation, look, tint] as laid, in order: the header's kits `looks` (one bake a process)
TABLE: dict = {}                # the edge file's `kit_table` (use()): kit -> {base, files, variants, share, own}
_BOUNDS: dict = {}
_BOXES: dict = {}
PROPS: dict = {}                # model file -> its depth across as a share of its own (city_ring.plan_ring()): drawn in its own colours (WallKitRule.OWN_COLOUR)
PROPS.update({WALLKITS + file: depth for file, _, depth in bl.PIECES.values()})     # FEAT.322's merlon runs (run()): set at import, so a pool worker's storey and the encoder agree


def use(doc):
    """The edges of edge file `doc`, its wall kits' table kept for laying (TABLE)."""
    TABLE.clear()
    TABLE.update(doc.get("kit_table") or {})
    return doc["edges"]


def bounds(file):
    """(width, height, middle x, middle z) of module `file` (under assets/, no extension): MODULES, a look's built piece, else its model's first mesh
    (as CaveKit.loaded() takes it), read from the .glb."""
    if file in _BOUNDS:
        return _BOUNDS[file]
    if file in MODULES:
        out = MODULES[file] + (0.0, 0.0)
    elif file.startswith(LOOK):
        gate = LOOK_GATE.get(file.split("/")[1], LOOK_GATE[""])
        out = {"wall_half": (LOOK_SIZE[0] / 2.0, LOOK_SIZE[1]), "gate": gate}.get(file.rsplit("/", 1)[1], LOOK_SIZE) + (0.0, 0.0)
    else:
        lo, hi = box(file)
        out = (round(hi[0] - lo[0], 3), round(hi[1] - lo[1], 3), round((hi[0] + lo[0]) / 2.0, 3), round((hi[2] + lo[2]) / 2.0, 3))
    _BOUNDS[file] = out
    return out


def box(file):
    """(lo, hi) corners [x, y, z] of model `file`'s first mesh (as CaveKit.loaded() takes it), read from the .glb under assets/."""
    if file in _BOXES:
        return _BOXES[file]
    with open(os.path.join(HERE, "assets", file + ".glb"), "rb") as handle:
        data = handle.read()
    doc = json.loads(data[20:20 + struct.unpack("<I", data[12:16])[0]])
    nodes, order = doc["nodes"], []
    stack = list(reversed(doc["scenes"][doc.get("scene", 0)]["nodes"]))
    while stack:
        i = stack.pop()
        order.append(i)
        stack.extend(reversed(nodes[i].get("children", [])))
    mesh = doc["meshes"][next(nodes[i]["mesh"] for i in order if "mesh" in nodes[i])]
    lo, hi = [1e9] * 3, [-1e9] * 3
    for prim in mesh["primitives"]:
        acc = doc["accessors"][prim["attributes"]["POSITION"]]
        lo, hi = [min(a, b) for a, b in zip(lo, acc["min"])], [max(a, b) for a, b in zip(hi, acc["max"])]
    _BOXES[file] = (lo, hi)
    return lo, hi


def mesh_name(file, mirror=False):
    return "kit:%s%s" % (file, ":m" if mirror else "")


def look_of(row):
    """The index of look row [palette, saturation, wall look, tint] in LOOKS."""
    row = [str(row[0] or ""), round(float(row[1]), 3), str(row[2] if len(row) > 2 else ""), list(row[3]) if len(row) > 3 else [1.0, 1.0, 1.0]]
    if row not in LOOKS:
        LOOKS.append(row)
    return LOOKS.index(row)


def family_of(faces):
    """The family the side is built in: a cave face's (its rock is the whole side's: MapPresentation.cave_masonry()), else a building's (the window
    shows the building's copy), else the first face's."""
    for cause in ("cave", "building"):
        for f in faces:
            if f.get("cause", "cave") == cause:
                return f["family"]
    return faces[0]["family"]


def decide(world, e):
    """Who lays edge `e`'s kit facts: 'lay' where the bake lays kit modules on it, 'field' where the side is a stone side between rooms of the open
    land (a low field wall: the land's course, Q2), 'client' where a face's kit wall is another pass's (its room in another storey, frame or the
    plates) or one face's alone (lone_face()), None where nobody lays a kit there: no face of the edge has kit facts, the open world outside a
    model's inside, or a way with a leaf (side_pieces.leaf_way()) between rooms of this world whose kit no pass has modules for (a face with no
    facts, a family with no pack): the seat's side always closes (FIX.907), so it is the room's way through its course, composed as any way
    (FIX.793 r8b: the answer the passes lay by, never undone after by stripping its facts). A battlement room's face is read through
    bake/battlements.py (with_facts(): its `low` run or kerb, FEAT.322)."""
    e = bl.with_facts(world, e)
    rooms = world["rooms"]
    faces = [e.get("kit_a")] + ([e.get("kit_b")] if e.get("b") else [])
    if not any(faces):
        return None
    on_land = e.get("a") in rooms and (not e.get("b") or e["b"] in rooms)
    if not any(f.get("low") for f in faces if f) and all(f.get("cause", "cave") == "stone" for f in faces + [across_of(world, e)] if f) and grounded(world, e) and not (on_land and way_in(world, e)):
        return "field" if on_land and all(faces) else None
    if world.get("open_world") and not model_inside(world, e):
        return None
    if not on_land:
        return "client"
    if not all(faces) or family_of(faces) not in PACKS:
        from bake import side_pieces as sp
        return None if e.get("kind") in WAY_KINDS and sp.leaf_way(world, e) and not lone_face(world, e, way=True) else "client"
    return "lay"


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
    from bake import side_bodies as sb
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
    from bake import side_bodies as sb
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
    its faces first, bake/side_portals.py, S4c C1)."""
    crossing_way = way and e.get("kind") in WAY_KINDS and e.get("doorway") and (e.get("doorway") or {}).get("piece") != "client"
    if e.get("kind") not in ("closed", "void") and not crossing_way or not e.get("b") or e.get("through") and not crossing_way or e.get("dir_a") not in sc.SIDES:
        return None
    rooms = world["rooms"]
    full = {k: e[k] in rooms for k in ("a", "b")}
    faced = [k for k in ("a", "b") if full[k] and e.get("kit_" + k)]
    if len(faced) != 1:
        return None
    k = faced[0]
    o = "b" if k == "a" else "a"
    f = e["kit_" + k]
    if f.get("cause", "cave") == "stone" and grounded(world, e) or family_of([f]) not in PACKS or full[o] and e.get("kit_" + o):
        return None
    if crossing_way and (not full[o] or not shared(rooms[e["a"]], e["dir_a"], rooms[e["b"]], e.get("dir_b") or sc.opposite(e["dir_a"]))):
        return None         # a way to a room of another storey or frame, or one whose side is not on this one's line (a long way): the rooms'
    here = e[k]
    side = e["dir_a"] if k == "a" else (e.get("dir_b") or sc.opposite(e["dir_a"]))
    key = e["key"] if full[o] else "%s:%s|" % (here, side)
    one = {n: v for n, v in e.items() if n not in ("b", "dir_b", "kit_b", "closure_b") + (() if crossing_way else ("doorway", "door"))}
    one.update(key=key, a=here, dir_a=side, kit_a=f, closure_a=e.get("closure_" + k), edge=e["key"])
    st = cb.stretch_of(rooms, e)
    if st is not None:
        one["stretch"] = [list(st[0]), list(st[1])]        # the stretch the pair shares (FIX.417), not the faced room's whole side
    return one


def shared(room, side, other, other_side):
    """Whether `room`'s side `side` and `other`'s side `other_side` lie on one line and overlap along it (coarse_bodies.corners_of())."""
    (p, q), (r, t) = cb.corners_of(room, side), cb.corners_of(other, other_side)
    axis = 1 if side in ("north", "south") else 0
    if max(p[axis], q[axis], r[axis], t[axis]) - min(p[axis], q[axis], r[axis], t[axis]) > 0.05:
        return False
    lo, hi = sorted((p[1 - axis], q[1 - axis])), sorted((r[1 - axis], t[1 - axis]))
    return min(lo[1], hi[1]) - max(lo[0], hi[0]) > 0


# The kit a ruined or razed room (the desolation record, FEAT.318 step 2) wears instead of the whole one: the installed ruined variants, one rule with
# WallKitRule.STATE_KITS (which says it for a room the readings' own `materials.state` calls ruined). Variant choice, no mesh cutting.
RUINED_KITS = {"dwarven": "dwarven_ruined", "elven": "elven_ruined", "elven_house": "elven_house_ruined", "numenorean": "numenorean_ruined",
               "mannish": "mannish_ruined"}


def ruined_of(world, room, kit):
    """`kit`'s ruined variant where room `room` is ruined or razed in the record and the edge file's kit table has the variant, else `kit`."""
    ruined = RUINED_KITS.get(kit)
    return ruined if ruined and ruined in TABLE and dz.ruined(world.get("desolation"), room) else kit


def record(world, e):
    """The plan's record of a kit edge (side_compose.compose()): the family, whether its rock is hewn, each face's look, kit and whether its room is
    built, the kit of its corner posts and the storey (a corner's post is laid once a storey). A battlement face (bake/battlements.py) keeps its
    `battlement` (run or kerb) and its `low`: parapet() lays it, never a room-high wall (FEAT.322)."""
    e = bl.with_facts(world, e)
    given = {"a": e["kit_a"]}
    if e.get("b"):
        given["b"] = e["kit_b"]
    family = family_of(list(given.values()))
    faces = {}
    for k, f in given.items():
        kit = ruined_of(world, e.get(k), str(f.get("face_kit", f.get("kit", "")) or ""))
        faces[k] = {"look": [str(f.get("palette") or ""), f.get("saturation", -1.0), str(f.get("look") or ""), list(f.get("tint") or [1.0, 1.0, 1.0])],
                    "built": bool(f.get("built")), "kit": kit, "bare": False, "cause": str(f.get("cause", "cave")),
                    "under_rock": e.get(k) in (world.get("underground") or ()), "walls": str(f.get("walls") or ""),
                    "family": str(f.get("family") or "")}
        if f.get("battlement"):
            faces[k]["battlement"] = f["battlement"]
    lows = [float(f["low"]) for f in given.values() if f.get("low")]
    if "b" not in faces:        # the outer face of a wall with nobody across: the kit its outside wears, plain (RoomMaterials.dress_walls())
        a = faces["a"]
        # Its outside as the edge bake states it (KitFace.annotate(): WallKitRule.outside_kit()), else the room's own kit: a way laid by one face
        # alone (side_portals.one_face(): a way across a frame's line) states none (MAPEDIT.774/779's shots: dark slabs beside Rivendell's elven
        # arches, 2026-11-16). FIX.793 S2b: no `across` special case, no fallback kit.
        outside = e.get("outside_kit") if "outside_kit" in e else a["kit"]
        # FIX.793 S2b: a wall with no kit outside is its room's look outside too (a timber wall is timber from the land), never the dungeon kit.
        faces["b"] = {"look": [a["look"][0], a["look"][1], "" if outside else a["look"][2], [1.0, 1.0, 1.0]], "built": False, "kit": str(outside or ""),
                      "bare": bool(e.get("outside_bare")), "outer": True, "under_rock": a["under_rock"], "walls": a["walls"],
                      "family": a["family"],
                      # FIX.816 (the user, 2026-12-03, of 35 In a Mine Shaft: "hewn-35 seems to have double walls"): under the rock nothing
                      # looks at the outer face, only rock does; it lays no module, and the room's own wall is the side's one block.
                      "rock_behind": bool(a["under_rock"])}
    deep = round(FACE_DEPTH * 2.2, 2)
    room = world["rooms"].get(e["a"], {})
    return {"blocker": KIT, "family": family, "by": "kit", "closing": True, "land": False, "plate": False, "fallback": False, "low": min(lows) if lows else 0.0,
            "hewn": any(f.get("hewn") for f in given.values()), "faces": faces, "post": str(e.get("side_kit") or ""), "storey": room.get("z", 0),
            "run": None, "i": 0, "at": [0.0, sc.CELL], "forward": True, "secondary": [],
            "depth": {"total": deep, "a": deep / 2.0, "b": deep / 2.0, "beyond": 0.0}, "seed": sc.seed_of(e["key"], KIT)}


# B5 (decided by Fable, 2026-11-28): the kit facts a building's room states when the edge bake gave its side none: the room's own kind, a
# building's timber wall (a tree's inside is wood: the same timber look; no bark look exists). The edge's own facts always come first.
DERIVED_FACTS = {"built": True, "cause": "building", "face_kit": "", "family": "worked", "hewn": False, "kit": "", "look": "timber", "palette": "",
                 "plain": False, "roofed": True, "saturation": -1.0, "tint": [1.0, 1.0, 1.0]}


def inside_record(world, e):
    """The kit wall record of side `e` seen from inside a building model whose model the client takes off with the body inside (B5,
    side_pieces.run(): a "model" hold no body in the room sees): record() of the edge's own kit facts, else of DERIVED_FACTS for each face
    whose room is under a model (side_small.model_rooms(): `over`), the face across (a yard, a street) plain and unbuilt."""
    over = world.get("over") or {}
    given = dict(e)
    for k in ("a", "b"):
        room = e.get(k)
        if room and not e.get("kit_" + k):
            given["kit_" + k] = dict(DERIVED_FACTS, derived=True) if room in over else dict(DERIVED_FACTS, built=False, cause="stone")
    return dict(record(world, given), by="kit", derived=not (e.get("kit_a") and (e.get("kit_b") or not e.get("b"))))


def way_through(world, e, opening):
    """The kit's record of a way through kit edge `e` (KitFace.doorway() on the edge: decide() 'lay'), side_compose's plan of the opening `opening`
    kept for its entrance (at the side's middle: the doorway's place), whether it is a secret, and the frame; None where the room keeps it (the
    doorway swaps its own meshes: 'client')."""
    if (e.get("doorway") or {}).get("piece") == "client":
        return None
    rec = record(world, e)
    from bake import side_bodies as sb
    rec.update({"doorway": doorless(e), "door": bool(e.get("door")), "entrance": dict(opening["entrance"], width=WAY_GAP), "secret": bool(opening.get("secret")),
                "model": sb.model_of(e["key"], world.get("models") or frozenset()),
                "frame": opening.get("frame", "land"), "kind": e["kind"]})
    return rec


def doorless(e):
    """The doorway of a way through kit edge `e` as the edge bake gave it (KitFace.doorway()), but an open way with no door whose closure is "stone"
    (MapPresentation.boundary(): a wall with the way as its opening, between two built rooms, or a tunnel's way into a built one: FEAT.144 T11/T12)
    is a doorway with no leaf in it, the side's arch, not a bare gap; read from the edge's own closures and kind. A doorless way whose words stand a
    doorway prop in it (`doorway_prop`, an archway: FEAT.144's) is a bare gap round that prop. FIX.793 T2: a reader of KitFace.way_piece(): the
    arch's file is the doorway's `arch` (the side's own kit's; a pack's only where a face's answer is one), never a file of the bake's choosing
    (it read its kit table, empty when the plan is composed, and fell back to the dungeon kit's gate). The edge bake decides these arches
    itself now (KitFace.doorway()); this stands for an edge file baked before it."""
    way = dict(e["doorway"])
    prop = e.get("doorway_prop") or {}
    arch = way.get("arch") or ""
    own = arch if arch.startswith(WALLKITS) else ""
    if not e.get("door") and not way.get("piece") and e.get("kind") in WAY_KINDS and own:
        way.update(piece="gate", file=own)       # S4b B11b: a way through the kit's wall, a road, water or plain, with no leaf: the KIT's doorway (its arch), never a bare gap
        return way
    if not e.get("door") and prop and not prop.get("dropped"):
        way.update(piece="", file="")       # an archway the way's words stand in the gap (its prop, FEAT.144): it is the doorway, no second arch round it (a kit with no doorway of its own)
        return way
    if e.get("kind") == "open" and not e.get("door") and not way.get("piece") and arch \
            and any((e.get(c) or {}).get("kind") == "stone" for c in ("closure_a", "closure_b")):
        way.update(piece="gate", file=arch)      # the side's arch (KitFace.way_piece()); none given: the gap stays
    return way


def ground_sides(g, ground, u, half):
    """[a's floor, b's floor, the lowest ground under it] of a segment at u (half its width along): each room's floor FLOOR_IN beside the line
    (face a's room at v < 0), the lowest ground within ACROSS of the line either side."""
    us = [u + t * 2.0 * half for t in ALONG]
    out = []
    groups = ([-FLOOR_IN], [FLOOR_IN], [s * v for v in ACROSS for s in (-1.0, 1.0)])
    pts = [g.xy(x, v) for across in groups for x in us for v in across]
    every = ground.at([p[0] for p in pts], [p[1] for p in pts])         # (one read for the three: at() is per point; bake-speed 4c)
    k = 0
    for across in groups:
        heights = every[k:k + len(us) * len(across)]
        k += len(us) * len(across)
        out.append(float(np.median(heights)) if len(across) == 1 else float(min(heights)))
    return [out[0], out[1], min(out)]


def seat(pieces, ground):
    """FIX.792, the one seat of every kit piece (a wall's module, a post, a doorway, a parapet, a seam; a full room's side or a small room's, shrunk
    into the world): its base never over the support (bake/support.py) under its own length, read along its yaw at the footing ring's points as
    the hanging rule reads it; a piece over it is drawn down to it and as much taller (a built floor's land wanders in from its rect, a step
    slopes under a lifted wall). `pieces` {key: [Piece]}, after every side is laid (side_pieces.run())."""
    from bake import side_checks as chk
    ps = [p for key in sorted(pieces) for p in pieces[key] if p.role.startswith("kit_")]
    if not ps:
        return 0
    x, y, yaw = np.array([p.x for p in ps]), np.array([p.y for p in ps]), np.array([p.yaw for p in ps])
    t = np.array([max(p.wr, p.r) for p in ps])[:, None] * chk.RING_X[None, :]
    under = np.asarray(ground.at(x[:, None] + t * np.cos(yaw)[:, None], y[:, None] + t * np.sin(yaw)[:, None]), float).min(axis=1)
    drawn = 0
    for p, low in zip(ps, under):
        if p.z > low:
            p.h, p.z = p.h + p.z - float(low), round(float(low), 3)
            drawn += 1
    return drawn


def lifted_in(lows):
    """Where across the line a wall lifted onto the higher floor stands (`lows` as ground_sides(): a's floor, b's, the line's): LIFT_IN inside
    the higher room's side (face a's room at v < 0), on its floor, not over the line's lower ground (FIX.792)."""
    return -LIFT_IN if lows[0] >= lows[1] else LIFT_IN


def tiers(lows, height, built, shared=True):
    """[(foot, height, lifted)] of a segment whose ground is `lows` (a's side, b's, the line's), by B5's one rule (bake/side_stand.py): a drop of
    FACE_STEP or more between the floors is the higher room's wall on its floor (the lower room's side is the face between); a smaller step is one
    wall stretched from the lowest ground, at most STRETCH_MOST (it reaches both floors), else a course of each room's own on its floor. Floors that
    agree (FLOOR_AGREE): one wall stretched over the drop from the lowest ground, or past STRETCH_MOST one on each built floor (the lower drawn down
    to the drop where both stand), on the higher floor where neither is built. `shared`: a wall of two rooms across the line (not a way's, nor a
    room's alone beside land), where that rule reads both floors."""
    lo, hi, low = lows[2], max(lows[:2]), min(lows[:2])
    rise = hi - lo
    if shared and hi - low >= sstand.FACE_STEP:
        return [(hi - TIER_SINK, height + TIER_SINK, True)]
    if (rise + height) / height <= STRETCH_MOST:
        return [(lo, height + rise, False)]
    if shared and hi - low > sstand.FLOOR_AGREE:
        # the lower room's wall from the line's lowest ground (never over it: FIX.792, 98712|98745 0.1 over), its top where it was
        return [(lo, height + low - lo, False), (hi - TIER_SINK, height + TIER_SINK, True)]
    high = 0 if lows[0] >= lows[1] else 1
    out = []
    if built[1 - high]:
        out.append((lo, min(height, hi - lo) if built[high] else height, False))
    if built[high] or not any(built):
        out.append((hi - TIER_SINK, height + TIER_SINK, True))
    return out


def lay(P, g, rec, ground, index=None, left=None, over=None, shared=None, apart=None):
    """The pieces of kit edge `rec` on side frame `g` (P: bake/side_pieces.py, for its Piece): Piece objects with z set. Where the whole wall would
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
    (side_small.storey_apart(): their height ranges do not meet) is no way across the side at all: no gap, no `over` listing."""
    if rec.get("row"):          # a settlement's own side on the land: its row of houses or the town wall's modules, never kit modules (FEAT.271 1b)
        from bake import side_houses
        return side_houses.lay(P, g, rec, ground, index)
    plan = layout(P, g, rec, ground, index, shared, apart)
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


def layout(P, g, rec, ground, index=None, shared=None, apart=None):
    """(modules, gaps {way key: (at, half)}, ignored way keys) of kit edge `rec` on side frame `g` (lay()'s rule, below), or None where the wall
    cannot stand clear of the ways (lay() []). Pure: no list or dict of the caller is written."""
    ignored = set()

    def hits_of(ps):
        return [w for w in ways_hit(P, g, ps, ground, index, apart) if w["key"] not in ignored]

    out = modules(P, g, rec, ground)
    hit = ways_hit(P, g, out, ground, index, apart) if index is not None and out else []
    if hit and not rec.get("doorway"):
        ignored = {w["key"] for w in hit if not w.get("bridge") and crossing(g, w) is not None and abs(w["ax"] * g.nx + w["ay"] * g.ny) >= WAY_ACROSS
                   and not (shared is not None and shared(w))}
        hit = [w for w in hit if w["key"] not in ignored]
    if hit and not rec.get("doorway") and all(not w.get("bridge") and crossing(g, w) is None for w in hit):
        split = split_near(g, hit)
        halved = modules(P, g, rec, ground, split=split) if split else []
        if halved and not hits_of(halved):
            return halved, {}, ignored
    gaps: dict = {}
    for _ in range(GAP_TRIES):
        if not hit:
            break
        if any(w.get("bridge") or crossing(g, w) is None for w in hit):
            if rec.get("low") and out and not any(w.get("bridge") for w in hit) and all(crossing(g, w) is None for w in hit):
                return out, {}, ignored        # FIX.441: a waist-high parapet stands beside a way that runs along it (3779's arches): no wall in its way
            return None
        for w in hit:
            gaps[w["key"]] = (crossing(g, w), gaps.get(w["key"], (0.0, WAY_GAP / 2.0 - GAP_STEP))[1] + GAP_STEP)
        if sum(min(g.L, c + h) - max(0.0, c - h) for c, h in gaps.values()) > g.L * GAP_MOST:
            return None           # the way runs along the side: more gap than wall
        out = modules(P, g, rec, ground, list(gaps.values()))
        hit = hits_of(out)
    if hit:
        return None
    return out, gaps, ignored


def split_near(g, ways):
    """The wall slots (their middles along side `g`, modules()' whole walls) within reach of ways `ways` that run beside the side without crossing
    it (lay()): each corridor's middle projected on the side, its half length and half a wall's length either way."""
    x1, y1 = g.xy(g.L, 0.0)
    tx, ty = (x1 - g.px) / g.L, (y1 - g.py) / g.L
    reach = [((w["cx"] - g.px) * tx + (w["cy"] - g.py) * ty, abs(w["ax"] * tx + w["ay"] * ty) * w["hl"] + abs(w["ax"] * g.nx + w["ay"] * g.ny) * w["hw"])
             for w in ways]
    return frozenset(round(m, 3) for m, mod, w in gapped_slots(g.L) if mod == WALL and any(abs(m - u) <= r + w / 2.0 for u, r in reach))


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


def gapped_slots(length, gaps=()):
    """[(u, module, along)] of a side `length` long with the ways `gaps` [(centre, half width)] left clear: each stretch between them whole walls, and
    a half wall against a gap where the stretch is not a whole number of walls (as CaveKit.segments() lays a doorway's). The slots tile every stretch
    end to end: each module's `along` is its width stretched or squeezed by the stretch's length over the whole modules it holds, so a wall runs
    from corner to corner whatever the side's length (a room bigger than its cell, a room drawn smaller than its cell laid on its room-unit side,
    side_small.virtual(): the user's 1638 bakery, whose doorway's walls stopped 2.3 short of each corner, 2026-11-12)."""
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
        n = max(1, int(math.floor((e - s) / GAP_STEP + 0.5)))       # whole half walls in the stretch, at least one
        k = (e - s) / (n * GAP_STEP)                                 # each stretched or squeezed by this to fill it end to end
        walls, half = divmod(n, 2)
        start = s + GAP_STEP * k if half and s > 0.0 else s         # the half wall against the gap: at the stretch's start where a gap ends there
        if half:
            out.append(((s if s > 0.0 else e - GAP_STEP * k) + GAP_STEP * k / 2.0, HALF, GAP_STEP * k))
        out += [(start + (i + 0.5) * SEGMENT * k, WALL, SEGMENT * k) for i in range(walls)]
    return sorted(out)


def in_ways(P, g, ps, ground, index):
    """Whether any of `ps` stands in the way of an exit near side `g` (side_checks.corridor_hits(), verify()'s T3)."""
    return bool(ways_hit(P, g, ps, ground, index))


def ways_hit(P, g, ps, ground, index, apart=None):
    """The ways of exits near side `g` (side_pieces' corridors) that any of `ps` stands in (side_checks.corridor_hits(), verify()'s T3), none on
    another storey (`apart`: side_small.storey_apart())."""
    from bake import side_checks as chk
    if not ps:
        return []
    x1, y1 = g.xy(g.L, 0.0)
    xs, ys = [p.x for p in ps] + [g.px, x1], [p.y for p in ps] + [g.py, y1]
    cols = [np.array([getattr(p, f) for p in ps]) for f in ("x", "y", "wr", "h", "z")]
    out = []
    for w in P.corridors_near(index, min(xs), min(ys), max(xs), max(ys)):
        if w["key"] == g.key or (apart is not None and apart(w)):
            continue        # the side's own way: its gap and its doorway are laid round it; a way a storey apart crosses nothing here
        if len(chk.corridor_hits(*cols, ground.at, w["cx"], w["cy"], w["ax"], w["ay"], w["hw"], w["hl"])):
            out.append(w)
    return out


# The kits' wall panels with a window (src/shared/map/wall_kit_rule.gd: the house wall's window variant, the ruined house's empty window). A face
# looking into a room under the rock never takes one (block B2 rule c, decided by Fable 2026-11-28; MAPEDIT.1289, 13399 Hall of Celebration): it
# takes its kit's solid wall panel instead (solid_under_rock()), the kit and the room's owner unchanged.
WINDOW_PANELS = frozenset(("elven_house/wall", "elven_house_ruined/wall-window-empty"))


def solid_under_rock(row, file, under_rock):
    """`file` (a kit's file under wallkits/, without the folder), or the solid wall panel of kit `row` (its `wall`) in place of a panel with a
    window (WINDOW_PANELS) where the face looks into a room under the rock. A kit whose own wall has a window keeps it (none does)."""
    solid = (row.get("files") or {}).get("wall", "")
    if under_rock and file in WINDOW_PANELS and solid and solid not in WINDOW_PANELS:
        return solid
    return file


def whole_file(file):
    """FIX.793 S1: whether `file` (under assets/, no extension) is a wall kit's WHOLE wall (the kit table's `whole` pieces, KitFace.table() from
    WallKitRule.whole_file(): a model carved all round, the desolation models' ruined runs), laid once a slot at its full depth, never a face's
    panel laid back to back with the other face's (An Old Barn 15929 west stood two ruin runs at each slot, each mirrored at random)."""
    if not file.startswith(WALLKITS):
        return False
    own = file[len(WALLKITS):]
    return any(own == (row.get("files") or {}).get(piece) for row in TABLE.values() for piece in row.get("whole") or ())


def file_of(family, module, face, key, side, i):
    """The file a face's module is built of (RoomMaterials.dress_walls()): its walls' look's piece where it has one (dress_piece(): WallPieces), else
    its wall kit's piece where the kit stands in for `family` (dress_in_kit(): a broken wall one of the kit's variants by the kit's share, else its
    plain wall; a bare outer face the plain wall; under the rock never a window, solid_under_rock()), else the family's own module."""
    piece = {DETAIL: "wall_detail", HALF: "wall_half"}.get(module, "wall")
    if face["look"][2]:
        return LOOK + face["look"][2] + "/" + piece
    row = TABLE.get(face["kit"]) or {}
    if row.get("base") == family:
        files, variants = row.get("files") or {}, (row.get("variants") or {}).get("wall_detail") or []
        if face.get("bare") and "wall" in files:
            return WALLKITS + files["wall"]
        under = bool(face.get("under_rock"))
        if piece == "wall_detail" and variants:
            keep = random.Random(sc.seed_of(key, side, "variant", i)).random() < float(row.get("share", 1.0))
            return WALLKITS + solid_under_rock(row, variants[(sc.seed_of(key, side, "variants") + i) % len(variants)] if keep else files.get("wall", variants[0]), under)
        if piece in files:
            return WALLKITS + solid_under_rock(row, files[piece], under)
    return own_module(family, module, face, key, side)


class NoKit(ValueError):
    """A worked face the edge bake gave neither a kit nor a look (FIX.793 T2): KitFace.room_kit() answers every worked face, so this is a bug
    there or in the edge's facts, and the bake stops with the edge named rather than draw the dungeon kit's slabs."""


def own_module(family, module, face, key, side):
    """FIX.793 S2b: the family's own module, only where it is the face's answer: natural rock's (the cave kit, the face's own family too where the
    side is laid worked); a kit's slot it has no piece of
    (the kit's own stand-in: WallKitRule.KITS, "every other slot falls back to the base piece": the KIT's base, a rock kit's the cave kit's); or the dungeon kit where the face's place states
    `walls` "dungeon" (OverlaySchema.SPACE_WALLS). A worked face with no kit, no look and no stated dungeon stops the bake: the old `PACKS[family]`
    default for it is gone."""
    if family == "natural" or face.get("family") == "natural" or (TABLE.get(face.get("kit") or "") or {}).get("base") == "natural":      # a rock face of a side the edge lays worked (a house cut into a cave: 15000|15001); a face whose kit is cut in the rock (cut_rock, dwarven_cut, orcish: base natural) on a side laid worked: its kit's base piece, the cave kit's, never the dungeon kit (T2: Moria's 38085|42185)
        return "%s/%s" % (CAVE_PACK, module)
    if face.get("kit") or face.get("walls") == "dungeon":
        return "%s/%s" % (DUNGEON_PACK, module)
    raise NoKit("FIX.793 T2: the %s face of edge %s is worked with no kit, no look and no stated dungeon (KitFace.room_kit())" % (side, key))


def modules(P, g, rec, ground, gaps=(), split=frozenset()):
    """The modules of kit edge `rec` (lay()); `gaps` [(centre, half width)]: other rooms' ways the wall leaves clear (gapped_slots()); `split` the
    middles of the whole walls laid as two half walls instead (split_near()). A way's doorway with gaps beside it: its gap at the middle is one of
    them, the wall tiled round all (lay())."""
    fam, hewn = rec["family"], bool(rec.get("hewn"))
    natural = fam == "natural" and not hewn
    faces = rec["faces"]
    built = [faces["a"]["built"], faces.get("b", {}).get("built", False)]
    two_rooms = bool(g.key.split("|")[-1]) and not rec.get("doorway")        # B5: two rooms' wall (side_stand.py): not a room's alone (its key has one face) beside land, nor a way's
    looks = [look_of(faces[k]["look"]) for k in ("a", "b")]
    face_yaw = math.atan2(g.nx, -g.ny)       # a face's back (the module's +z) points out of the room it looks into: face a's along n
    out, tiered = [], False
    way = rec.get("doorway")       # a secret's doorway stands like any (FIX.793 S3: the game draws its cover)
    low = float(rec.get("low") or 0.0)
    if low and not way:
        return parapet(P, g, fam, faces, looks[0], face_yaw, low, ground, gaps)
    slots = gapped_slots(g.L, ([(g.L / 2.0, WAY_GAP / 2.0)] if way else []) + list(gaps))     # corner to corner, the doorway's gap at the middle
    if split and not way and not gaps:
        slots = [x for u, mod, w in slots for x in ([(u - w / 4.0, HALF, w / 2.0), (u + w / 4.0, HALF, w / 2.0)] if round(u, 3) in split else [(u, mod, w)])]
    for i, (u, slot, along) in enumerate(slots):
        lows = ground_sides(g, ground, u, SEGMENT / 2.0)
        tiered = tiered or len(tiers(lows, MODULES["%s/%s" % (PACKS[fam], WALL)][1], built, two_rooms)) != 1 or tiers(lows, 4.0, built, two_rooms)[0][2]
        chosen = []
        for k, face in enumerate(("a", "b")):
            if faces[face].get("rock_behind"):
                continue
            rng = random.Random(sc.seed_of(g.key, face, i))
            module = DETAIL if slot == WALL and not (hewn and fam == "natural") and rng.random() < DETAIL_SHARE else slot
            chosen.append((k, face, rng, module, file_of(fam, module, faces[face], g.key, face, i)))
        whole = [c for c in chosen if whole_file(c[4])]
        # FIX.793 S1: a whole wall (whole_file(): a model carved all round, as deep as the wall) is the wall of both faces: it stands alone,
        # once a slot, and the other face lays no panel inside it (An Old Barn 15929 west stood two ruin runs at each slot)
        for k, face, rng, module, file in (whole[:1] or chosen):
            width, height = bounds(file)[:2]
            fit = along / (SEGMENT if slot == WALL else GAP_STEP)       # the slot's length over the module's own (gapped_slots())
            stretch = rng.uniform(1.03, 1.07) if natural else 1.02
            mirror = rng.random() < 0.5 and not whole_file(file)       # (a whole wall is one model: never a mirrored copy)
            rise = rng.uniform(1.0, 1.08) if natural and module == WALL else 1.0
            lean = rng.uniform(-0.025, 0.025) if natural else 0.0
            shade = rng.randrange(SHADES) if natural else 1 + rng.randrange(3)
            for foot, tall, lifted in tiers(lows, height * rise, built, two_rooms):
                tall = max(tall, MODULES["%s/%s" % (PACKS[fam], WALL)][1] * rise + TIER_SINK) if lifted else tall     # MAPEDIT.985: the upper floor's wall full height, a half module's too
                out.append(piece(P, g, mesh_name(file, mirror), "kit_wall", u, lifted_in(lows) if lifted else 0.0, width * stretch * fit, tall,
                                 face_yaw + k * math.pi + lean, looks[k], shade, foot, lifted))
    if door_mesh(rec, g.key):
        out.append(way_piece(P, g, rec, ground, looks, face_yaw))
    if natural and not tiered and not way and not gaps:       # no spur against a wall standing on a floor over a drop, nor at a way's gap (build_cave_boundary())
        out += seams(P, g, ground, looks, face_yaw, [k for k in ("a", "b") if not faces[k].get("rock_behind")])
    return out


def parapet(P, g, fam, faces, look, yaw, low, ground, gaps=()):
    """FIX.441: a wall top's parapet / an earth crest (`low` over the floor, KitFace.PARAPET_LOW / CREST_LOW): ONE plain course of the family's wall stone
    ("kit:<file>:box", role kit_plain, as side_frames.plank_pieces() lays), standing on the higher floor, never a room-high module; the spans
    other rooms' ways cross (`gaps` [(centre, half width)]) left clear. A battlement room's outer side (face a's `battlement` run, FEAT.322,
    bake/battlements.py) is its merlon run instead: run()."""
    if faces["a"].get("battlement") == bl.RUN:
        return run(P, g, faces["a"], look, yaw, ground, gaps)
    mesh = mesh_name(file_of(fam, WALL, faces["a"], g.key, "a", 0)) + ":box"
    out = []
    for lo, hi in spans_of(g, gaps):
        lows = ground_sides(g, ground, (lo + hi) / 2.0, (hi - lo) / 2.0)
        out.append(piece(P, g, mesh, PLAIN, (lo + hi) / 2.0, lifted_in(lows), hi - lo, low + PARAPET_SINK, yaw, look, 1, max(lows[:2]) - PARAPET_SINK, True))      # lifted: on the higher floor over a drop, not on the lowest ground
    return out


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


def run(P, g, face, look, yaw, ground, gaps=()):
    """FEAT.322: a battlement room's outer side, the merlon run of its look (bake/battlements.py piece_of(): an installed model, drawn in its own
    colours at its own size, PROPS) laid corner to corner in modules of about the model's length, each stretch the ways leave filled whole,
    standing on the walk's floor (the higher floor over a drop), never over battlements.MOST."""
    file, high, _ = bl.piece_of(face.get("kit"), False)
    file = WALLKITS + file
    length = bounds(file)[0]
    out = []
    for lo, hi in spans_of(g, gaps):
        n = max(1, int(round((hi - lo) / length)))
        step = (hi - lo) / n
        for i in range(n):
            u = lo + step * (i + 0.5)
            lows = ground_sides(g, ground, u, step / 2.0)
            mirror = random.Random(sc.seed_of(g.key, "battlement", i)).random() < 0.5
            out.append(piece(P, g, mesh_name(file), KIT, u, 0.0, step, min(high, bl.MOST), yaw + (math.pi if mirror else 0.0), look, 1,
                             max(lows[:2]) - PARAPET_SINK, True))
    return out


def chosen_face(rec):
    """The face whose room the way's piece is built for: a cave's (its rock is the side's), else a building's, else a: "a" or "b"."""
    for cause in ("cave", "building"):
        for k in ("a", "b"):
            if rec["faces"].get(k, {}).get("cause") == cause:
                return k
    return "a"


def door_mesh(rec, key):
    """The mesh name of the piece in the way through kit edge `rec`, "" for a bare gap or a secret: the doorway's file (KitFace.doorway(), its file
    KitFace.way_piece()'s), and where that is a look's doorway, which face's look it is (RoomMaterials.dress_walls(): this room's look, else the
    other's; w7a: the look itself is way_piece()'s answer, never this reader's choice over a pack's file). "" under a way-in model too (FIX.381:
    the model is the frame and holds its leaf; side_bodies.model_of(), a frame's own models on `rec`)."""
    from bake import side_bodies as sb
    way = rec.get("doorway") or {}
    if not way.get("file") or rec.get("model") or sb.model_of(key):
        return ""
    if way["file"].startswith(LOOK) and way.get("piece") == "gate":
        k = chosen_face(rec)
        for face in (k, "b" if k == "a" else "a"):
            look = rec["faces"].get(face, {}).get("look", ["", 0, ""])[2]
            if look:
                return mesh_name(LOOK + look + "/gate")
    varied = ((TABLE.get(way.get("kit") or "") or {}).get("variants") or {}).get(way["piece"]) or []
    if way["file"].startswith(WALLKITS) and varied:           # a ruin's doorway is now and then its cracked one (WallKitRule.variant(), by the edge)
        return mesh_name(WALLKITS + varied[sc.seed_of(key, "doorway") % len(varied)])
    return mesh_name(way["file"])


GATE_CLEAR = (1.35, 3.41)       # CaveKit.GATE_CLEAR_HALF, GATE_CLEAR_TOP: the kit arch's clear opening (half its width, a leaf's top), a look's doorway's too
ROCK_CLEAR = (0.975, 3.35)      # CaveKit.ROCK_GATE_CLEAR_HALF, ROCK_GATE_LEAF_TOP: the natural kit's rock with a hole in it


def clear_of(rec):
    """[w, h] of the clear opening the doorway's piece in kit way `rec` leaves a leaf (CaveKit.clear_of()): the rock's hole, a wall kit's own
    doorway's (`gate_clear` of the edge file's kit table, WallKitRule.gate_clear()), else the kit arch's."""
    way = rec.get("doorway") or {}
    own = (TABLE.get(way.get("kit") or "") or {}).get("gate_clear")
    half, top = ROCK_CLEAR if way.get("piece") == "gate_rock" else own if own else GATE_CLEAR
    return [round(2.0 * half, 3), round(top, 3)]


def kit_look(e, rec, opening=None):
    """The look fields of the entrance of kit way `rec` (way_through(); FEAT.217, as side_frame.entrance_look() for the land): frame kit_doorway
    where a doorway's piece stands (door_mesh()), its leaf the edge bake's door's (DoorLook: kit, with the kit's own leaf, or a plank, a pair...),
    sized to the piece's clear opening (`opening`, the leaf fills it); frame none for a bare gap, under a way-in model (the model holds its leaf). A secret hangs its leaf in the doorway like any door (FIX.512, FIX.793 S3: no wall runs whole over a way; the game draws its cover),
    with its door's own found_leaf where it has one (none by default: the leaf is the door once found). `opening`: the kept one (a refit, side_refit.py), else clear_of()."""
    door = e.get("door") or {}
    leaf, material = (str(door.get("leaf") or "none"), str(door.get("material") or "")) if door else ("none", "")
    if leaf == "none":
        material = ""
    found = {"found_leaf": door["found_leaf"], "found_material": door.get("found_material") or fr.FOUND_MATERIAL.get(door["found_leaf"], "")} \
        if rec.get("secret") and door.get("found_leaf") else {}
    if not door_mesh(rec, e["key"]):
        return dict({"frame": "none", "leaf": leaf, "material": material, "leaf_size": []}, **found)
    opening = list(opening) if opening else clear_of(rec)
    return dict({"frame": "kit_doorway", "leaf": leaf, "material": material, "opening": opening,
                 "leaf_size": fr.fitted(opening, exact=True) if leaf != "none" else []}, **found)


def way_piece(P, g, rec, ground, looks, face_yaw):
    """The doorway's piece at the side's middle (CaveKit.segments(): single, straddling, at its own size): a door's arch on the floor of the room it is
    built for where it stands over the line's ground (the leaf hangs there: build_cave_boundary() lowers no door's arch), else as a mouth or an open
    archway does, on the lowest ground under it."""
    name, way = door_mesh(rec, g.key), rec["doorway"]
    width, height = bounds(name[4:])[:2]
    k = 0 if chosen_face(rec) == "a" else 1
    lows = ground_sides(g, ground, g.L / 2.0, width / 2.0)
    raised = way["piece"] == "gate" and rec.get("door") and lows[k] > lows[2] + TIER_SINK      # its room's floor over the line's ground (tiers())
    return piece(P, g, name, WAY_ROLES[way["piece"]], g.L / 2.0, 0.0, width, height, face_yaw + k * math.pi, looks[k], 1,
                 lows[k] - TIER_SINK if raised else lows[2], raised)


def seams(P, g, ground, looks, face_yaw, laid=("a", "b")):
    """A natural wall's spurs: at each join but the middle one's neighbours' (MapRoomView.soften_seams(): 4 units either side of the middle), now
    and then, on each face, a unit in, small and turned any way, on the ground at its foot."""
    width, height = MODULES[PACKS["natural"] + "/" + SPUR]
    out = []
    for k, (face, sign) in enumerate((("a", -1.0), ("b", 1.0))):
        if face not in laid:        # FIX.816: no spur on a face that lays no wall (rock_behind)
            continue
        for u in (g.L / 2.0 - SEGMENT, g.L / 2.0 + SEGMENT):
            rng = random.Random(sc.seed_of(g.key, face, "seam", round(u, 1)))
            if rng.random() > SEAM_SHARE:
                continue
            size, tall = rng.uniform(0.28, 0.42), rng.uniform(0.35, 0.8)
            v = sign * rng.uniform(0.9, 1.15)
            x, y = g.xy(u, v)
            lx, ly = g.xy(u, 0.0)
            foot = float(min(ground.at([x, lx], [y, ly]))) - SEAM_SINK      # its foot a little under the ground, as Placement.settle() sinks it
            out.append(piece(P, g, mesh_name(PACKS["natural"] + "/" + SPUR), "kit_seam", u, v, width * size, height * tall,
                             rng.uniform(0.0, 2.0 * math.pi), looks[k], rng.randrange(SHADES), foot, False))
    return out


def lay_posts(P, sides, geos, ground, index, pieces, by_kind, by_role, counts, scales=None, given=None):
    """One post at each corner of the laid kit sides whose side kit has one (MapRoomView.build_end_posts(): the elven pillar, the dwarven pier, the
    mannish one), once a corner and storey however many sides meet there: the first kit by name of those sides, on the first of them by key.
    Stood by the post's middle on the lowest ground round the corner, squat to POST_TOP, over a drop on each floor as the walls (tiers()); the
    kit's variant of it (a ruin's broken pier) by the corner. Appended to that side's pieces; none where it would stand in an exit's way.
    `scales` {key: scale} (side_small.scale_of()): a corner of a room drawn smaller than its cell has its post at the smallest scale of the sides
    meeting there, as their walls (FEAT.210). On the support surface as every piece (bake/support.py, FIX.792). A low side (a wall top's parapet, FIX.441) has none: a room-high post would stand over it."""
    scales = scales or {}
    corners = {}
    for key, ps in pieces.items():
        rec = sides.get(key) or {}
        row = TABLE.get(rec.get("post") or "") or {}
        if rec.get("blocker") != KIT or rec.get("low") or rec.get("row") or not ps or "corner" not in (row.get("files") or {}) or row.get("base") != rec["family"]:
            continue
        from bake import city_ring
        if all(city_ring.is_ring_piece(p) for p in ps):
            continue        # a street's side the town's ring took (city_ring: the ring in place of its wall): no post of the room's kit stands alone at its corners (MAPEDIT.602)
        g = geos[key]
        for u in (0.0, g.L):
            if any(a - 1e-6 <= u <= b + 1e-6 for a, b in (given or {}).get(key, ())):
                continue        # FIX.793 S4b: a corner on a stretch another key owns is that key's (side_pieces.off_centres(): a module by its centre)
            x, y = g.xy(u, 0.0)
            corners.setdefault((round(x * 2.0) / 2.0, round(y * 2.0) / 2.0, rec.get("storey", 0)), []).append((rec["post"], key, u))
    for corner in sorted(corners):
        kit, key, u = min(corners[corner])
        g, rec, row = geos[key], sides[key], TABLE[kit]
        varied = (row.get("variants") or {}).get("corner") or []
        file = WALLKITS + (varied[sc.seed_of("corner", *corner) % len(varied)] if varied else row["files"]["corner"])
        s = min(min(float(scales.get(k, 1.0)) for _, k, _ in corners[corner]), 1.0)
        width, height, mx, mz = (s * v for v in bounds(file))
        x, y = corner[0] - mx, corner[1] + mz          # its origin, so that its middle stands on the corner (the model's z is the world's -y)
        lows = ground_sides(g, ground, u, width / 2.0)
        near = [(corner[0] + dx * width / 2.0, corner[1] + dy * width / 2.0) for dx in (-1, 0, 1) for dy in (-1, 0, 1)] + [(x, y)]
        lows[2] = min(lows[2], float(min(ground.at([p[0] for p in near], [p[1] for p in near]))))
        built = [rec["faces"]["a"]["built"], rec["faces"]["b"]["built"]]
        posts = []
        for foot, tall, lifted in tiers(lows, min(POST_TOP * s, height), built, False):
            p = piece(P, g, mesh_name(file), "kit_post", u, 0.0, width, tall, 0.0, look_of(rec["faces"]["a"]["look"]), 2, foot, lifted)
            p.x, p.y = x, y
            posts.append(p)
        if in_ways(P, g, posts, ground, index):
            counts["kit_posts_left_for_ways"] += 1
            continue
        pieces[key] = pieces[key] + posts
        by_kind[KIT] += len(posts)
        by_role.update(p.role for p in posts)
        counts["kit_posts"] += len(posts)


def piece(P, g, mesh, role, u, v, along, tall, yaw, look, shade, foot, lifted):
    """One module as a Piece: its footing radius nil (it stands on the lowest ground under it, not on its hull: T1 reads the middle), its half length
    along the side `along` / 2, its colour the look and shade (the file's rgb). `lifted`: on the higher floor of a drop, over the line's ground."""
    p = P.Piece(g, mesh, role, u, v, 0.01, along / 2.0, tall, yaw, (look << 8) | shade, 0.0, 1000.0, KIT, lift=0.01 if lifted else 0.0, wr=along / 2.0)
    p.z = round(foot, 3)
    return p


def names(pieces):
    """The kit mesh names among `pieces`, sorted: appended to the file's meshes after side_pieces.MESHES."""
    return sorted({p.mesh for p in pieces if p.mesh.startswith("kit:")})


def own_of(file):
    """The tint a wall kit's file keeps its own colours in (TABLE `own`: the kits that share a file share it), or None: the room's palette."""
    if not file.startswith(WALLKITS):
        return None
    for row in TABLE.values():
        files = list((row.get("files") or {}).values()) + [f for v in (row.get("variants") or {}).values() for f in v]
        if file[len(WALLKITS):] in files and row.get("own"):
            return row["own"]
    return None


def table(kit_meshes):
    """The header's `kits`: per kit mesh name its file, the module's width and height (what w and h are measured against), its depth across the
    side, whether it is the mirrored copy, a wall kit's own colours (`own`), a look's piece (`look`, `piece`: no file); and the looks."""
    meshes = {}
    for name in kit_meshes:
        file, _, mirror = name[4:].partition(":")
        if mirror == BOX:       # a unit box in the file's stone: w and h are the box's own length and height, its depth the plank wall's
            from bake import side_frames as sf
            meshes[name] = {"path": "" if file.startswith(LOOK) else ROOT % file, "width": 1.0, "height": 1.0, "depth": sf.PLANK_WALL[0], "mirror": False,
                            BOX: True}
            if file.startswith(LOOK):       # a wall look's parapet (parapet()): its piece's stone, no file (FIX.554: look/timber/wall.glb is none)
                meshes[name]["look"], meshes[name]["piece"] = file[len(LOOK):].split("/", 1)
            continue
        if file in PROPS:      # a model drawn at a size of its own (a palisade ring's run, corner and gate: city_ring.plan_ring())
            width, height = bounds(file)[:2]
            meshes[name] = {"path": ROOT % file, "width": width, "height": height, "depth": PROPS[file], "mirror": False, "own": [1.0, 1.0, 1.0]}
            continue
        width, height = bounds(file)[:2]
        across = 0.0 if file.endswith("/" + SPUR) or file.endswith("/corner") or "/corner-" in file else FACE_DEPTH
        across = 1.0 if file.rsplit("/", 1)[1].startswith("gate") else across        # a way's piece: single, carved on both faces, its full depth
        across = 1.0 if whole_file(file) else across                                   # FIX.793 S1: a whole wall, once a slot, its full depth
        facts = {"path": "" if file.startswith(LOOK) else ROOT % file, "width": width, "height": height, "depth": across, "mirror": mirror == "m"}
        if file.startswith(LOOK):
            facts["look"], facts["piece"] = file.split("/")[1:3]
        if own_of(file):
            facts["own"] = own_of(file)
        meshes[name] = facts
    return {"meshes": meshes, "looks": LOOKS}


def mesh_index(ps, fixed):
    """The file's mesh number of each piece: `fixed` (side_pieces.MESHES) first, then the kit meshes (names()), as the header lists them."""
    order = {name: i for i, name in enumerate(list(fixed) + names(ps))}
    if len(order) > 256:
        raise SystemExit("side pieces: %d mesh names, the file's mesh is a byte" % len(order))
    return np.array([order[p.mesh] for p in ps], np.uint8)
