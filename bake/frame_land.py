"""A local frame's own land and water (FEAT.231 step B): every frame with two or more storeys stands on land of its own, so no storey of an
instance floats (the user, 2026-11-11, Ost-in-Edhil: "the 3+ levels float in the air"; "add the river waters down below at the piers").

The rule, one grid a frame (the edge bake's rows, data/world/edges.json.gz `frames`, bake/edges/frame_geometry.gd: rectangle, storey,
floor, sky, terrain, water kind by the words and the world's water the room opens on):
  footing        under a room the land is the floor of the LOWEST room standing there (storey * LEVEL_HEIGHT + floor): every room stands on
                 the land or on a room of a lower storey in its column, and the land never rises over a lower room's floor (nothing covered);
                 a room of water's floor is its body's level, the land under it its bed (BED under the level)
  vessels       a ship's frame (the edge table's `vessel`, SeaLevel.is_ship()) gets no land: its storeys stand on its hull and its sea is
                 its mooring's (SeaLevel.sea_level(), ship_children()), which the frame's own rooms cannot know (FIX.596; decided by Fable,
                 2026-11-21: FIX.69/FIX.77 win for vessels, every other frame keeps this module's rule)
  rock           an underground room (sky "underground") is no footing: it stands in the surround's rock as before, and a column held by
                 nothing but underground rooms is ROCK (the client leaves it to the surround). A frame of underground rooms only (Moria's
                 halls) has no land. A room of water a body runs through is footing whatever its sky (water_members(), R1: the sky is the
                 lid over the water, a water gate's arch, never whether it runs), and a room under a body's water (UNDERWATER) is its bed,
                 never footing (under_water(), R2: the surface owns the column)
  shell          in a frame the cave shell draws, a point nearer a room of the shell than any other room (over every storey) is the shell's
                 rock (shell_rock()), so the surround draws none there (FIX.652, option C: the bake decides once per point who owns the
                 rock): every frame of the shell's waves, land or none, gets that plane, a bit a point, in the header's `shells` (shell_plane():
                 the rooms' window, SHELL_REACH cells past it where kept rooms share the frame), the runtime surround's one answer
                 (FrameLandFile.shell_plane()). In a land the same points, less a room's own and the strip past a mouth (the land's, FIX.640),
                 are the kind SHELL: no land there either.
  ways out       a frame's ways out (frame_ways_out(), the fact frame.way_out): the outside cell past each level way into a room the frame
                 does not hold is open ground, never the shell's rock, written for every frame in the header's `ways_out`: the game's
                 surround lays the way's ground there (FrameLandFile.ways_out(), InstanceSurround.way_tiles()) and the cave shell opens
                 its mouth onto it (MAPEDIT.1417: A Damp Cave 986's way out ended in a flat rock face)
  past the rooms each room's floor spreads SPREAD points past its rectangle (the lower of two wins, as side_frames.flat_ground(); a roofed
                 room's floor sunk under its storey spreads at the storey's level, spread_of()), then the
                 land falls in terraces, one storey every TERRACE points, down to the frame's base: the lowest spread, or the highest bank
                 of a body that opens on the world's water where that is higher (the river's plain: the land beside it is never under it).
                 A river's or a lake's rooms spread their bank, BANK_RISE over the level, not the level (R4); bank() lays its shore
  water          a body is the frame's rooms of water (water_members(): open, or underground where the water runs through) at one level
                 whose rectangles touch (a lone pool its own floor draws, the row's water POOL, is no body: is_water()); its kind is the world
                 water's it opens on (the rows' `opens`: water.json's reach kind, the sea where the sea mask holds the world room), a river
                 where the world's water enters at two members (R3), the words' only where none opens (the rows' `water`). A body that opens
                 on the world runs on as a course the room's width from that side to the land's edge, its banks wandering (course(), R5).
                 water_faults() is the rules' one check (the instance study's 2c, 2026-12-03; the fact `frame.water_body`).
  sea fronts     a room's side the edge table closes as the sea's (closure `sea`: a waterfront's water side, a side read as a sea edge), or
                 one a hand states (HAND_FRONTS, kept whatever the mask holds: FIX.596), that faces out of the frame, where the world's sea mask holds the world beyond it (sea_fronts(); the words' alone where there is
                 no mask): the frame has a sea, at the level of the frame's own rooms of the sea where it has some (one body), else
                 SEA_DROP under the fronts' median floor (SeaLevel.sea_level()). Where the frame lies on its map cells (FRAME_ON_MAP) the sea
                 is the world's sea mask: every open point the mask holds (read at the mask's own texels, half a cell) and joined to the
                 open sea (the land's edge or a front's side), however near a room, is the sea (the Grey Havens: 232 of the mask's 393 cells in the frame were dry land when the sea grew only out of
                 the fronts past the rooms' spread); with no mask it lies right at a front's side across the room's width and on past the
                 rooms' spread out to the land's edge, wherever the nearest room is a front facing it. A hand's land (HAND_LAND) holds
                 no sea, whatever the mask or a hand's sea says (the mask's coast on a town's own land: Harlond, the coast study's C2).
  decks          a room the client draws as a deck (water_verdict.is_deck_room(): water.json `deck_fronts`, FIX.807) stands on
                 piles over the sea: where the sea mask holds its points (a front's, with no mask) the sea and its bed lie under its deck.
  bank           every body's shore is a bank, not a step (the sea's from lay_sea(), a river's or a lake's from make(), R4): the bed rises from BED under the level BANK points out to just under it at the shore,
                 and the open land past the shore falls to the level over BANK points (bank()), all under one sea sheet.
  faces          a drop of FACE_DROP or more from a point to its neighbour gives the higher point the face's family (bake/face_kinds.py
                 edge_kind() of the two rooms the points hold or took their height from, with the water beside it)

frame_land.bin (the bake's world pack; the client's src/runtime/world/frame_land.gd reads it, step C):
  b"Z" + zstd(raw) (b"D" + zlib(raw) where zstd is missing); raw = b"FLND" + u32 header length + the header (json, utf-8) + the points
  header {"schema", "what", "per", "level_height", "face_drop", "bed", "kinds", "families", "record", "shell_reach",
          "frames": {frame id: {"west", "north", "wide", "deep", "offset", "count", "base", "storeys": [lowest, highest], "shell" (true in a
                                frame the cave shell draws), "bodies": [{"id", "level", "storey", "kind", "kind_by", "rooms", "opens"}]}},
          "shells": {frame id: {"west", "north", "wide", "deep", "offset", "count"}}}: every shell frame, the shell's rock (shell_rock()) as
          bits (numpy packbits, the first point the high bit) from `offset`, `count` points
  a frame's points: wide * PER columns by deep * PER rows, row 0 the north (the same points as side_pieces.Ground and side_frames.flat_ground():
  point (j, i) at the lattice's x = west + (i + 0.5) / PER, y = north + 1 - (j + 0.5) / PER, a cell c spanning [c, c + 1)), planes one after
  another from `offset` (bytes into the points): height i16 (hundredths of a unit, the frame's own units: storey * LEVEL_HEIGHT + floor), kind
  u8 (KINDS), face u8 (0 none, else 1 + face_kinds family: ROCK 1, CLAY 2, SANDSTONE 3, ICE 4, BANK 5, CHALK 6), water u8 (0 dry, else a
  body's id), storey i8 (storey_plane(): the storey of the room the point took its height from; the client cuts the land at the storey
  shown).

    python3 -m bake.frame_land --map MAP [--world DIR] [--edges FILE] [--out FILE]    a census of the frames' land (and with --out, the file)
"""
from __future__ import annotations

import json
import math
import os
import re
import struct
import sys
from collections import Counter, defaultdict

import numpy as np

from bake import common
from bake import face_kinds as fk
from bake import grid
from bake.water_verdict import is_deck_room
from bake.water_bake import SHAPE_OVER

WATER_RULES = 1               # the bodies' rules the file was made by (1: the instance study's R1-R5, water_members(); tests/test_frame_water_baked.py)
SCHEMA = 3                   # 2: the storey plane (FEAT.231, the land cut at the storey shown); 3: the kind SHELL and the shells (FIX.652)
from bake.grid import LEVEL_HEIGHT  # noqa: E402  (FIX.800: the one home; Grid.LEVEL_HEIGHT: a storey's step)
PER = grid.FINE              # points a cell, as side_frames.flat_ground() and height_fine
SPREAD = 2 * PER             # points a room's floor reaches past its rectangle (side_frames.SPREAD)
TERRACE = PER // 2           # points of land a storey's drop takes past the spread
FACE_DROP = grid.STEP_MAX    # a drop between neighbouring points this high or higher has a face (a step no one climbs)
UNDER_ROOM = 0.03            # src/runtime/world/frame_land.gd: the client draws a room's own points this far under its floor; the open spread past a room sinks the same
BED = 1.5                    # the bed under a body's level (SeaLevel.SEA_FLOOR)
SEA_DROP = 1.2               # the sea under its fronts' floor (SeaLevel.SEA_DROP)
SEA_LOOK = 3                 # cells past a sea front the world's sea mask is looked at (the front's own cell first)
BANK = PER                   # points the sea's bank takes from its bed up to the shore, and the land past the shore down to the level (a cell)
FRAME_ON_MAP = 0.5           # the share of a frame's rooms on their map cells (one shift) for the world's sea mask to shape its sea
MARGIN_MOST = 16             # cells of land past the rooms at most
OPEN, ROOM, ROCK, WATER, SHELL = range(5)
KINDS = ("open", "room", "rock", "water", "shell")
# Cells past a mixed shell frame's rooms its shell plane reaches (shell_plane()): at least the runtime surround's body, its MARGIN (64
# units, 16 cells) and a TILE (16 units) of rounding; past the plane a shell frame's surround is open. rules_build_smoke holds the header's.
SHELL_REACH = 20
OUT_SIDES = ("north", "east", "south", "west")
TAKEN = 0.05
UNDERGROUND = "underground"   # RoomSky.UNDERGROUND
ROOFED = "roofed"           # RoomSky.ROOFED: a room under its own roof
POOL = "pool"                 # a row's water for a lone pool its floor draws (WaterRooms.POOL, WaterRooms.mark_pools()): no body
REACH_KIND = {"lake": "lake", "shallow_lake": "lake", "river": "river", "shallow": "river", "course": "river"}
FLOW = {"river": fk.RUNNING, "lake": fk.STILL, "sea": fk.SEA}
CHANNEL_WAYS = ("north", "east", "south", "west")    # the ways a body runs on to the land's edge by (not up or down)
BANK_RISE = SHAPE_OVER       # R4: a river's or a lake's bank past its rooms stands this far over its level (the world's: land this far over
                             # the water's level is dry, bake/water_bake.py SHAPE_OVER)
COURSE_TAPER = 1.0           # R5: cells past its room a course's banks take to wander their whole (bake/face_line.py WANDER)
ROW = ("west", "south", "width", "height", "storey", "floor", "scale", "walls", "sky", "terrain", "water", "opens")


class Land:
    """One frame's land: `height` (deep * PER, wide * PER) float32 in the frame's units, `kind`, `face`, `water` uint8 on the same points,
    `storey` int8 on them (storey_plane()), the cells `west`, `north`, `wide`, `deep`, its `base` and `bodies` (frame_land.bin's frame entry)."""

    def __init__(self, west, north, wide, deep, height, kind, face, water, base, bodies, storeys, storey, shell=False):
        self.west, self.north, self.wide, self.deep = west, north, wide, deep
        self.height, self.kind, self.face, self.water, self.storey = height, kind, face, water, storey
        self.base, self.bodies, self.storeys, self.shell = base, bodies, storeys, shell

    def at_points(self, west, north, shape):
        """The land's heights on another grid of the same lattice (side_frames.flat_ground()'s: its first cell `west`, `north`, `shape` points),
        the nearest edge point outside this land's."""
        rows = np.clip(np.arange(shape[0]) + (self.north - north) * PER, 0, self.height.shape[0] - 1)
        cols = np.clip(np.arange(shape[1]) + (west - self.west) * PER, 0, self.height.shape[1] - 1)
        return self.height[np.ix_(rows, cols)]

    def water_points(self, west, north, shape):
        """Whether the land is water (a body's, the sea's) on another grid of the same lattice, as at_points()."""
        rows = np.clip(np.arange(shape[0]) + (self.north - north) * PER, 0, self.water.shape[0] - 1)
        cols = np.clip(np.arange(shape[1]) + (west - self.west) * PER, 0, self.water.shape[1] - 1)
        return self.water[np.ix_(rows, cols)] > 0


class ShellPlane:
    """A shell frame's shell rock (shell_plane()): `plane` bool (deep * PER, wide * PER), row 0 the north, on the
    land's lattice (point_axes())."""

    def __init__(self, west, north, wide, deep, plane):
        self.west, self.north, self.wide, self.deep, self.plane = west, north, wide, deep, plane


def row_field(row, name, default=""):
    i = ROW.index(name)
    return row[i] if len(row) > i else default


def window_of(rects, margin):
    """(west, north, wide, deep) of the cells a frame's land covers: its lattice rectangles plus `margin` cells all round. `north` is the top
    CELL (a cell c spans [c, c + 1) on the lattice, so the grid's top edge is north + 1: the game's window_z(), side_frames.flat_ground())."""
    rects = list(rects)
    west, east = int(math.floor(min(r[0] for r in rects))) - margin, int(math.ceil(max(r[2] for r in rects))) + margin
    south, top = int(math.floor(min(r[1] for r in rects))) - margin, int(math.ceil(max(r[3] for r in rects))) + margin
    return west, top - 1, east - west, top - south


def point_axes(west, north, wide, deep):
    """The lattice x of a frame's point columns and y of its point rows (row 0 the north): x = west + (i + 0.5) / PER,
    y = north + 1 - (j + 0.5) / PER. The one place the row offset is made."""
    return west + (np.arange(wide * PER) + 0.5) / PER, north + 1 - (np.arange(deep * PER) + 0.5) / PER


def lattice_rect(row):
    """A row's rectangle on the lattice [west, south, east, north] (side_frames.rect_of())."""
    w, s = float(row[0]) + 0.5, float(row[1]) + 0.5
    return (w, s, w + float(row[2]), s + float(row[3]))


def needs_land(rows, faces=None):
    """Whether a frame's rows get a land: a room that is not underground, and two storeys or more or a hand face line on one of its rooms
    (`faces`, faces_of_frame(): FIX.798 call C, the land owes the line its step: the Stoor gorge 5441-5445, one storey)."""
    if not any(row_field(r, "sky") != UNDERGROUND for r in rows.values()):
        return False
    return len({int(r[4]) for r in rows.values()}) >= 2 or any(rid in rows for rid in faces or ())


FACE_HOLD = 16.0             # units past a face line's lip the land holds the line's step (a cell), then ...
FACE_BACK = 0.75             # ... eases back toward the land at this a unit (tools/word_cliffs.py BACK: no wall with a straight back)


def faces_of_frame(lines, rows):
    """{room: [(side, way, height)]} of the hand face lines `lines` (bake/side_hand.py face_lines()) on a frame's `rows`."""
    out = {}
    for rid, side, way, by, _name in lines or ():
        if rid in rows:
            out.setdefault(rid, []).append((side, way, by))
    return out


def lay_faces(faces, rows, rects, tops, kind, height, px, py):
    """FIX.798 call C: past each hand face line's side of a frame room (`faces`, faces_of_frame()) the open land stands the line's height over
    the room's floor (`up`) or under it (`down`), from the natural face line (bake/face_line.py toward(): the lip wanders, never on the cell
    line) out FACE_HOLD units, then eases back at FACE_BACK; a room's own points and water are never moved, and the land is only raised
    (up) or only let down (down). In place."""
    from bake import face_line, vocab
    letter_of = vocab.letters(4)
    gx, gy = np.meshgrid(px, py)
    for rid, lines in sorted(faces.items()):
        if rid not in rects:
            continue
        x0, y0, x1, y1 = rects[rid]
        faced = {side for side, _way, _by in lines}
        cell = grid.FINE * grid.UNIT                           # units a cell (the frame's points are in cells)
        for side, way, by in lines:
            letter = letter_of[side]
            run = (FACE_HOLD + by / FACE_BACK) / cell          # cells the step reaches out: a face runs on that far past a corner whose
            if side in ("north", "south"):                     # other side is a face too (no notch in the rim where two walls meet)
                along = (gx >= x0 - (run if "west" in faced else 0.0)) & (gx <= x1 + (run if "east" in faced else 0.0))
                out = (gy - y1) if side == "north" else (y0 - gy)
            else:
                along = (gy >= y0 - (run if "south" in faced else 0.0)) & (gy <= y1 + (run if "north" in faced else 0.0))
                out = (gx - x1) if side == "east" else (x0 - gx)
            lip = face_line.bounded(face_line.toward(gx * cell, gy * cell, letter), 0.0, face_line.WANDER)
            past = out * cell - lip                            # units past the wandering lip
            strip = along & (past > 0.0) & (kind == OPEN)
            if not strip.any():
                continue
            step = np.maximum(by - np.maximum(past - FACE_HOLD, 0.0) * FACE_BACK, 0.0)
            if way == "up":
                height[strip] = np.maximum(height[strip], tops[rid] + step[strip])
            else:
                height[strip] = np.minimum(height[strip], tops[rid] - step[strip])


def is_water(row, fact=None):
    """Whether a row is a room of water of the frame's land (a body's member). A room its own floor draws as a lone pool or a creek's run
    (the row's water POOL: WaterRooms.mark_pools(), WaterRooms.floor_pool()) is not: the land lays it as its floor, and the floor's shader
    draws the pool round inside it. Laid as a body it was a square sheet over the whole room, hiding that floor, on a bed BED down with
    straight sides (MAPEDIT.799, the user at A Big Pond 84: "the pond is not a pond here, terrain broken, floor broken")."""
    terrain = row_field(row, "terrain") or (fact or {}).get("terrain", "")
    return terrain in common.WATER_TERRAINS and row_field(row, "water") != POOL    # Vocab "water": a room of water with a surface


def _touching_groups(rids, rows):
    """[[rooms]] of `rids` joined where their rectangles touch at one level (storey * LEVEL_HEIGHT + floor)."""
    rids = sorted(rids, key=str)
    level = {rid: int(rows[rid][4]) * LEVEL_HEIGHT + float(rows[rid][5]) for rid in rids}
    parent = {rid: rid for rid in rids}

    def find(r):
        while parent[r] != r:
            parent[r] = parent[parent[r]]
            r = parent[r]
        return r

    for i, a in enumerate(rids):
        ra = lattice_rect(rows[a])
        for b in rids[i + 1:]:
            if abs(level[a] - level[b]) < 1e-3 and touches(ra, lattice_rect(rows[b])):
                parent[find(a)] = find(b)
    groups = defaultdict(list)
    for rid in rids:
        groups[find(rid)].append(rid)
    return [sorted(m, key=str) for m in groups.values()]


def water_members(rows):
    """The rooms of a frame's water bodies (the fact `frame.water_body`'s one owner, with bodies_of()): every room of water (is_water()) that
    is not underground, and the underground rooms of water a body runs through (R1 of the instance study, 2026-12-03): a run of them at one
    level (rectangles touching) that joins two or more open rooms of water at its level, or one and the world's water (a row's `opens`).
    The sky decides the LID over the water (a water gate's arch, a culvert, a cave roof), never whether the water runs: Tharbad's two water
    gates (11598, 11590: "under the city's wide stone wall ... narrow waterway", sky underground) were no footing, so the street room over each
    owned its column and the Greyflood was three bodies with a 4.6-high block of land across it at both gates. An underground pool that joins
    no open water (a cave's lake) stays in the rock."""
    wet = [rid for rid, r in rows.items() if is_water(r)]
    open_wet = {rid for rid in wet if row_field(rows[rid], "sky") != UNDERGROUND}
    lidded = [rid for rid in wet if rid not in open_wet]
    out = set(open_wet)
    for run in _touching_groups(lidded, rows):
        level = int(rows[run[0]][4]) * LEVEL_HEIGHT + float(rows[run[0]][5])
        joins = {o for o in open_wet if abs(int(rows[o][4]) * LEVEL_HEIGHT + float(rows[o][5]) - level) < 1e-3
                 and any(touches(lattice_rect(rows[o]), lattice_rect(rows[rid])) for rid in run)}
        world = any(row_field(rows[rid], "opens") for rid in run)
        if len(joins) + (1 if world else 0) >= 2:
            out.update(run)
    return out


def under_water(rows, members):
    """The rooms UNDER a body's water (R2 of the instance study): a room of the terrain UNDERWATER whose rectangle overlaps a body member's
    (`members`, water_members()) standing higher. The surface owns the column: such a room is the body's bed, never footing. Tharbad's
    Below the Water Surface 11600 under Under the Bridge 11595 owned the river's column as the lowest room ("the lowest room wins"), so the
    river had a dry hole 9.2 down under the bridge (Ost-in-Edhil's 13376 under the rapids 13375 likewise)."""
    def overlaps(a, b):
        return a[0] < b[2] - 1e-6 and b[0] < a[2] - 1e-6 and a[1] < b[3] - 1e-6 and b[1] < a[3] - 1e-6
    top = lambda rid: int(rows[rid][4]) * LEVEL_HEIGHT + float(rows[rid][5])  # noqa: E731
    return {rid for rid, r in rows.items() if row_field(r, "terrain") == UNDERWATER_TERRAIN and rid not in members
            and any(top(m) > top(rid) + 1e-3 and overlaps(lattice_rect(rows[m]), lattice_rect(r)) for m in members)}


UNDERWATER_TERRAIN = "UNDERWATER"     # the client's terrain of a room under the water (terrain_kinds.json; no surface of its own)


def bodies_of(rows):
    """[(sorted rooms, level, storey)] of a frame's water bodies: the rooms of water_members() at one level whose rectangles touch."""
    out = [(m, int(rows[m[0]][4]) * LEVEL_HEIGHT + float(rows[m[0]][5]), int(rows[m[0]][4])) for m in _touching_groups(water_members(rows), rows)]
    out.sort(key=lambda b: (b[1], b[0]))
    return out


def body_kind(rows, members, world_kinds):
    """(kind, kind_by, opens) of a body: the world water's kind where a member opens on a world room that has one (world_kinds), else the most
    common of its members' word kinds (ties by member order); opens "<way>:<room>" of the first member that opens on the world, "" none.
    One river, one kind (R3 of the instance study): a body the world's water enters and leaves (two or more members open on it) runs: it is
    the river, whatever pool one end opens on (Tharbad's Greyflood, its west end by the pool 11262, was a "lake"), save where one end is the
    sea (the sea's own rule, lay_sea())."""
    opened = [str(row_field(rows[rid], "opens") or "") for rid in members if row_field(rows[rid], "opens")]
    if len(opened) >= 2:
        known = [world_kinds.get(o.split(":", 1)[-1]) for o in opened]
        if "sea" not in known:
            return "river", "world", next((o for o, k in zip(opened, known) if k == "river"), opened[0])
    opens = ""
    for rid in members:
        o = str(row_field(rows[rid], "opens") or "")
        if not o:
            continue
        opens = opens or o
        kind = world_kinds.get(o.split(":", 1)[-1])
        if kind:
            return kind, "world", o
    said = [str(row_field(rows[rid], "water") or "") for rid in members]
    said = [k for k in said if k] or ["lake"]
    best = Counter(said).most_common()
    top = [k for k, n in best if n == best[0][1]]
    return next(k for k in said if k in top), "words", opens


def make(rows, facts=None, world_kinds=None, fronts=None, shelled=None, mouths=(), faces=None):
    """The Land of one frame's rows (FrameGeometry.of()'s `rooms`), None where it gets none (needs_land()). `facts` {room: the map's facts}
    (terrain, name, text, region, deathtrap: coarse_bodies.load_world()) for the faces' families; `world_kinds` {world room: river, lake or
    sea} (world_kinds()); `fronts` the sea fronts (sea_fronts()); `shelled` the rooms the cave shell draws (shelled()); `mouths` the
    frame's ways out (frame_ways_out()); `faces` the hand face lines on its rooms (faces_of_frame(), lay_faces())."""
    if not needs_land(rows, faces):
        return None
    facts, world_kinds = facts or {}, world_kinds or {}
    front_sides = (fronts or {}).get("sides") or {}
    order = sorted(rows, key=str)
    bodies = bodies_of(rows)
    body_of = {rid: n + 1 for n, (m, _, _) in enumerate(bodies) for rid in m}
    beds = under_water(rows, set(body_of))
    footing = [rid for rid in order if (row_field(rows[rid], "sky") != UNDERGROUND or rid in body_of) and rid not in beds]
    under = [rid for rid in order if row_field(rows[rid], "sky") == UNDERGROUND and rid not in body_of and rid not in beds]
    tops = {rid: int(rows[rid][4]) * LEVEL_HEIGHT + float(rows[rid][5]) for rid in order}
    spreads = {rid: spread_of(rows[rid]) for rid in order}
    rects = {rid: lattice_rect(rows[rid]) for rid in order}
    described = []
    channel_levels = []
    for n, (members, level, storey) in enumerate(bodies):
        kind, by, opens = body_kind(rows, members, world_kinds)
        described.append({"id": n + 1, "level": round(level, 3), "storey": storey, "kind": kind, "kind_by": by, "rooms": members, "opens": opens})
        if kind != "sea":
            # R4 (banks for every body): the land past a river's or a lake's rooms is its bank, BANK_RISE over the water, not the water's
            # level spread as a plain (bank() lays the shore down to the level); the sea's shore is lay_sea()'s
            for rid in members:
                spreads[rid] = level + BANK_RISE
        if opens:
            channel_levels.append(level + (BANK_RISE if kind != "sea" else 0.0))
    front_rooms = sorted((rid for rid in front_sides if rid in rows and row_field(rows[rid], "sky") != UNDERGROUND and rid not in body_of), key=str)
    sea_level, sea_body = None, None
    if front_rooms:
        seas = [b for b in described if b["kind"] == "sea"]
        if seas:                                      # the frame's own rooms of the sea set its level: one sea, its rooms' floor
            sea_body = min(seas, key=lambda b: (b["level"], b["id"]))
            sea_level = sea_body["level"]
            if all(is_deck_room(facts.get(rid)) for b in seas for rid in b["rooms"]):
                # ... but where every room of the sea is a deck (a jetty, a pier: 1732 Forlond's jetty, the Grey Havens' one sea room at
                # 0.0, flush with the quays and the decks over it), the sea stands SEA_DROP under the fronts as with no room of the sea,
                # as SeaLevel.sea_level() has it (the lower of the water's level and the fronts' median floor less SEA_DROP)
                floors = sorted(tops[rid] for rid in front_rooms)
                sea_level = min(sea_level, round(floors[len(floors) // 2] - SEA_DROP, 3))
                for b in seas:
                    b["level"] = sea_level
        else:
            floors = sorted(tops[rid] for rid in front_rooms)
            sea_level = round(floors[len(floors) // 2] - SEA_DROP, 3)
    low = min(spreads[r] for r in footing)
    high = max(tops[r] for r in footing)
    base = max([low] + channel_levels)
    steps = int(math.ceil(max(0.0, high - base) / LEVEL_HEIGHT))
    margin = min(MARGIN_MOST, SPREAD // PER + int(math.ceil(steps * TERRACE / PER)) + 1)
    west, north, wide, deep = window_of(rects.values(), margin)
    shape = (deep * PER, wide * PER)
    px, py = point_axes(west, north, wide, deep)

    def mask(rid):
        x0, y0, x1, y1 = rects[rid]
        return np.ix_((py >= y0) & (py <= y1), (px >= x0) & (px <= x1))

    owner = np.full(shape, -1, np.int32)              # index into `order` of the lowest footing room over a point
    for rid in sorted(footing, key=lambda r: (-tops[r], str(r))):        # the lowest last: it wins
        owner[mask(rid)] = order.index(rid)
    kind = np.full(shape, OPEN, np.uint8)
    water = np.zeros(shape, np.uint8)
    seed = np.full(shape, np.nan)                      # the level a point spreads (a room's floor, a body's level)
    height = np.full(shape, np.nan)
    held = owner >= 0
    for k, rid in enumerate(order):
        here = owner == k
        if not here.any():
            continue
        seed[here] = spreads[rid]
    dikes = decks_over_dikes(footing, body_of, rects, facts, tops)
    for rid in dikes:
        # (a deck's footprint spreads the deck's level, whoever owns it: the land past a drawbridge is its walked ends, not the dike under it.
        # A room right under the deck (FIX.477, 3988 under 3986) owns the deck's points as the lowest room, and its floor spread two cells
        # west of Fornost's drawbridge down into the dike where the land the deck lands on stood at its floor)
        seed[mask(rid)] = spreads[rid]
    for k, rid in enumerate(order):
        here = owner == k
        if not here.any():
            continue
        if rid in body_of:
            water[here], kind[here], height[here] = body_of[rid], WATER, min(tops[rid], described[body_of[rid] - 1]["level"]) - BED
        else:
            kind[here], height[here] = ROOM, tops[rid]
    for rid in under:
        m = np.zeros(shape, bool)
        m[mask(rid)] = True
        kind[m & ~held] = ROCK
    shell = [rid for rid in order if rid in (shelled or ())]
    kind[shell_rock(rects, shell, order, px, py) & ~held & ~outside(rects, mouths, px, py)] = SHELL
    source = owner.copy()                            # the room a point took its height from (faces)
    for body in described:                            # a body that opens on the world runs to the land's edge from that side
        if not body["opens"]:
            continue
        way = body["opens"].split(":", 1)[0]
        if way not in CHANNEL_WAYS:
            continue
        for rid in body["rooms"]:
            if str(row_field(rows[rid], "opens") or "").split(":", 1)[0] != way:
                continue
            run = course(rects[rid], way, px, py)
            free = run & ~held & (water == 0)
            water[free], kind[free], seed[free] = body["id"], WATER, body["level"] + (BANK_RISE if body["kind"] != "sea" else 0.0)
            height[free], source[free] = body["level"] - BED, order.index(rid)
    footprint = np.zeros(shape, bool)
    for rid in dikes:                                 # (... and the land it spreads stands for the deck's storey: the source of the spread)
        footprint[mask(rid)] = True
        source[mask(rid)] = order.index(rid)
    ring = np.where(np.isnan(seed), -1, 0)
    k = 0
    while np.isnan(seed).any() and k < sum(shape):
        k += 1
        pad = np.pad(seed, 1, constant_values=np.nan)
        spad = np.pad(source, 1, constant_values=-1)
        near = [pad[:-2, 1:-1], pad[2:, 1:-1], pad[1:-1, :-2], pad[1:-1, 2:]]
        srcs = [spad[:-2, 1:-1], spad[2:, 1:-1], spad[1:-1, :-2], spad[1:-1, 2:]]
        best = np.fmin.reduce(near)
        new = np.isnan(seed) & ~np.isnan(best)
        if not new.any():
            break
        pick = np.full(shape, -1, np.int32)
        for v, s in zip(reversed(near), reversed(srcs)):
            pick = np.where(new & (v == best), s, pick)
        seed = np.where(new, best, seed)
        source = np.where(new, pick, source)
        ring = np.where(new, k, ring)
    source = np.where(footprint, owner, source)       # (the footprint's own points stand for the room that owns them)
    seed = np.where(np.isnan(seed), base, seed)
    # (how far each point's room spreads its floor: SPREAD, none for a wall top, wall_top())
    spreads_of = np.array([0 if wall_top(rid, rows, facts, low) else SPREAD for rid in order] or [SPREAD], np.int32)
    reach = np.where(source >= 0, spreads_of[np.clip(source, 0, None)], SPREAD)
    fall = np.ceil(np.maximum(ring - reach, 0) / TERRACE) * LEVEL_HEIGHT
    past = np.maximum(base, seed - fall)
    if shell:
        # In a frame the cave shell draws, the land is only the ground round its rooms under the open sky, as far as they spread (and the
        # strip past a mouth): the rest is inside the rock. One field under the sky (Goblin-town's 9340) spread its land over 280 rooms of
        # caves, and a cave's roofed tombs and laboratories (weathertop-2 by 5114) stood on pale terraces (FIX.640/641).
        sky_open = np.array([row_field(rows[rid], "sky") not in (UNDERGROUND, ROOFED) for rid in order] or [False], bool)
        under_sky = (source >= 0) & sky_open[np.clip(source, 0, None)] & (ring <= reach)
        kind[~held & (kind == OPEN) & ~under_sky & ~outside(rects, mouths, px, py)] = ROCK
    open_ = np.isnan(height)
    height = np.where(open_, np.where(ring <= reach, seed, past) - UNDER_ROOM, height)   # open land sinks as a room's own points do: coplanar with no floor
    for body in described:                            # R4: every river and lake has its bank (the sea's: lay_sea())
        if body["kind"] != "sea":
            laid = (water == body["id"]) & (kind == WATER) & (owner < 0)
            bank(height, kind, water, body["id"], body["level"], laid)
    if sea_level is not None:
        decks = [order.index(rid) for rid in footing if rid not in body_of and is_deck_room(facts.get(rid))]
        lay_sea(described, front_rooms, fronts, sea_level, rows, rects, order, source, ring, px, py, kind, water, height, sea_body, decks)
    lay_decks(described, footing, body_of, rows, rects, facts, owner, order, water, height)
    lay_bridge_dikes(footing, body_of, rows, rects, facts, owner, order, water, height, tops)
    lay_faces(faces or {}, rows, rects, tops, kind, height, px, py)
    fam = faces_of(height, water, source, order, facts, rows, described)
    storeys = [min(int(r[4]) for r in rows.values()), max(int(r[4]) for r in rows.values())]
    land = Land(west, north, wide, deep, height.astype(np.float32), kind, fam, water, round(base, 3), described, storeys,
                storey_plane(source, order, rows, storeys[0]), bool(shell))
    return land


def course(rect, way, px, py):
    """R5 of the instance study: the points of the course a body runs on by from its room's side `way` (CHANNEL_WAYS) to the land's edge,
    bool (py.size, px.size). The room's width, its two banks the natural face line laid from the room's two sides along the way
    (bake/face_line.py toward(): it wanders, never on the cell line; the user's rule, "no straight lines in nature"), taking their whole
    wander over COURSE_TAPER cells past the room so the course leaves the room's side where it lies. Before it ran a box the room's width,
    ruler-straight to the edge (Tharbad's Greyflood a 16-unit canal west and east)."""
    from bake import face_line
    x0, y0, x1, y1 = rect
    gx, gy = np.meshgrid(px, py)
    cell = grid.FINE * grid.UNIT
    xs, zs = gx * cell, gy * cell
    if way in ("east", "west"):
        past = (gx - x1) if way == "east" else (x0 - gx)
        taper = np.clip(past / COURSE_TAPER, 0.0, 1.0)
        hi = y1 + face_line.toward(xs, zs, "n") / cell * taper
        lo = y0 - face_line.toward(xs, zs, "s") / cell * taper
        return (past > 0.0) & (gy >= lo) & (gy <= hi)
    past = (gy - y1) if way == "north" else (y0 - gy)
    taper = np.clip(past / COURSE_TAPER, 0.0, 1.0)
    hi = x1 + face_line.toward(xs, zs, "e") / cell * taper
    lo = x0 - face_line.toward(xs, zs, "w") / cell * taper
    return (past > 0.0) & (gx >= lo) & (gx <= hi)


def water_faults(land, rows):
    """The five rule checks of the instance study's 2c on a frame's Land and rows: {check: [faults]}, every list empty on a correct land.
      joined   no two bodies joined through rooms of water (rectangles touching at one level, any sky): R1
      dry      every room of water under the open sky carries its body's id on all its own points (R2), save one under ANOTHER open room of
               water of a different level in its column (two waters stacked in one cell: a layout's collision, the room draws its own
               water, FrameLandFile.sheet_room(), FIX.519)
      still    no body the world's water enters at two members or more is still (R3)
      flush    no river or lake that opens on the world lies flush with the frame's base: the plain past it is its bank (R4)
      straight no edge of a river's or a lake's water past the rooms runs on a cell line for more than two cells (R5; the sea's fronts are
               lay_sea()'s, not looked at)
    The flows (R3's second half) are not a fact of the bodies yet: no check."""
    out = {"joined": [], "dry": [], "still": [], "flush": [], "straight": []}
    level = lambda rid: int(rows[rid][4]) * LEVEL_HEIGHT + float(rows[rid][5])  # noqa: E731
    body_of = {rid: b["id"] for b in land.bodies for rid in b["rooms"]}
    kind_of = {b["id"]: b["kind"] for b in land.bodies}
    wet = [rid for rid, r in rows.items() if is_water(r)]
    for group in _touching_groups(wet, rows):
        ids = sorted({body_of[r] for r in group if r in body_of})
        if len(ids) > 1:
            out["joined"].append(ids)
    px, py = point_axes(land.west, land.north, land.wide, land.deep)

    def points(rid):
        x0, y0, x1, y1 = lattice_rect(rows[rid])
        m = np.zeros(land.height.shape, bool)
        m[np.ix_((py >= y0) & (py <= y1), (px >= x0) & (px <= x1))] = True
        return m

    def overlaps(a, b):
        return a[0] < b[2] - 1e-6 and b[0] < a[2] - 1e-6 and a[1] < b[3] - 1e-6 and b[1] < a[3] - 1e-6
    for rid in wet:
        if row_field(rows[rid], "sky") != "open":
            continue
        b = body_of.get(rid)
        if b is not None and np.all(land.water[points(rid)] == b):
            continue
        stacked = any(o != rid and o in wet and row_field(rows[o], "sky") == "open" and abs(level(o) - level(rid)) > 1e-3
                      and overlaps(lattice_rect(rows[o]), lattice_rect(rows[rid])) for o in rows)
        if not stacked:
            out["dry"].append(rid)
    for b in land.bodies:
        opens = [rid for rid in b["rooms"] if row_field(rows[rid], "opens")]
        if len(opens) >= 2 and FLOW.get(b["kind"]) == fk.STILL:
            out["still"].append(b["id"])
        if opens and b["kind"] != "sea" and abs(land.base - b["level"]) < 1e-3:
            out["flush"].append(b["id"])
    inside = np.zeros(land.height.shape, bool)
    for rid in rows:
        inside |= points(rid)
    sea = np.isin(land.water, [i for i, k in kind_of.items() if k == "sea"])
    course = (land.water > 0) & ~sea & ~inside
    wet_points = land.water > 0
    for a, c in ((wet_points, course), (wet_points.T, course.T)):
        for k in range(PER, a.shape[0], PER):
            edge = (a[k - 1] != a[k]) & (c[k - 1] | c[k])
            run = best = 0
            for v in edge.tolist():
                run = run + 1 if v else 0
                best = max(best, run)
            if best > 2 * PER:
                out["straight"].append(round(best / PER, 2))
    return out


def shell_rock(rects, shell, order, px, py):
    """The points of a frame the cave shell's rock owns: nearer a room of `shell` than any other of `order` (nearer()), over every storey.
    The one rule for the surround's plane (shell_plane()) and the land's kind SHELL (make(), which leaves a room's own points and the strip
    past a way out to the land, as shell_plane() leaves it to the surround's way out)."""
    return nearer(rects, shell, [rid for rid in order if rid not in shell], px, py)


def shell_plane(rows, shelled, ways=()):
    """The ShellPlane of a frame the cave shell draws, None where no room of it is the shell's. Every room the shell's: the rooms' window and
    nothing past it (past the plane all is open in a shell frame), a cell more where it has a way out; kept rooms beside: SHELL_REACH cells
    past them, so the plane holds the whole surround. The outside cell of each of its ways out (`ways`, frame_ways_out()) is never the
    shell's: the surround lays the way's ground there (InstanceSurround.way_tiles()), the shell's mouth opens onto it."""
    order = sorted(rows, key=str)
    shell = [rid for rid in order if rid in (shelled or ())]
    if not shell:
        return None
    rects = {rid: lattice_rect(rows[rid]) for rid in order}
    margin = SHELL_REACH if len(shell) < len(order) else (1 if ways else 0)
    west, north, wide, deep = window_of(rects.values(), margin)
    px, py = point_axes(west, north, wide, deep)
    return ShellPlane(west, north, wide, deep, shell_rock(rects, shell, order, px, py) & ~outside(rects, ways, px, py))


def nearer(rects, shell, others, px, py):
    """The points nearer a room the cave shell draws (`shell`) than any other room's rectangle: the shell's rock, not the land
    (FIX.640/641). The land of a frame's open rooms spread over the whole frame, its caves too; the surround's rock stood over it there,
    but where the shell is the rock (FEAT.212) the surround gives way round its rooms (the shell's rock, shell_rock(): FIX.652) and
    the land lay bare: a flat sheet with the rooms cut out, 8438 at Goblin-town's mouth floating on it. Rectangle by rectangle."""
    if not shell:
        return np.zeros((py.size, px.size), bool)
    if not others:
        return np.ones((py.size, px.size), bool)

    def nearest(rids):
        best = np.full((py.size, px.size), np.inf)
        for rid in rids:
            x0, y0, x1, y1 = rects[rid]
            dx = np.maximum(np.maximum(x0 - px, px - x1), 0.0)[None, :]
            dy = np.maximum(np.maximum(y0 - py, py - y1), 0.0)[:, None]
            np.minimum(best, np.hypot(dx, dy), out=best)
        return best
    return nearest(shell) < nearest(others)


def outside_box(rect, side):
    """The outside cell past side `side` of lattice rectangle `rect` (x0, y0, x1, y1): a cell deep, the side wide."""
    x0, y0, x1, y1 = rect
    return {"north": (x0, y1, x1, y1 + 1), "south": (x0, y0 - 1, x1, y0), "east": (x1, y0, x1 + 1, y1), "west": (x0 - 1, y0, x0, y1)}[side]


def outside(rects, ways, px, py):
    """The points of each way out's outside cell (outside_box(), frame_ways_out()): land, never the shell's rock. Goblin-town's Dark Dry
    Cave 8438 opens south on the mountainside; the land round it went to rock, and the cave stood in an empty void (FIX.640)."""
    out = np.zeros((py.size, px.size), bool)
    for rid, side in ways:
        if rid not in rects or side not in OUT_SIDES:
            continue
        box = outside_box(rects[rid], side)
        out |= ((py >= box[1]) & (py <= box[3]))[:, None] & ((px >= box[0]) & (px <= box[2]))[None, :]
    return out


def frame_ways_out(rows, edges):
    """[(room, side)] of a frame's ways out (the fact frame.way_out): every level way in sight (an exit, not closed, not up or down, not
    hidden: a hidden way stays the rock it hides in) of a room of `rows` across its side into a room the frame does not hold (another
    frame's, the world's), whose outside cell (outside(): a cell
    deep past the side, the side wide) no room of the frame holds on its storey. The cave shell opens a mouth onto that cell
    (cave_shell/rooms.py end_of()), the shell's plane gives it up (shell_plane()), the land keeps it (make()) and the game's surround
    lays its ground there (the header's `ways_out`, InstanceSurround.way_tiles()). `edges`: the edges touching the frame's rooms."""
    found = set()
    for e in edges:
        seen = e.get("discovery") or {}
        if e.get("passage") == "vertical" or e.get("kind") == "closed" or not (e.get("exit_a") or e.get("exit_b")) \
                or seen.get("secret") or seen.get("hidden"):
            continue
        for s, o in (("a", "b"), ("b", "a")):
            rid, side, far = e.get(s), str(e.get("dir_" + s) or ""), e.get(o)
            if rid in rows and far and far not in rows and side in OUT_SIDES:
                found.add((rid, side))
    rects = {rid: lattice_rect(r) for rid, r in rows.items()}
    out = []
    for rid, side in sorted(found):
        box = outside_box(rects[rid], side)
        storey = int(rows[rid][4])
        if not any(int(r[4]) == storey and min(box[2], rects[k][2]) - max(box[0], rects[k][0]) > TAKEN
                   and min(box[3], rects[k][3]) - max(box[1], rects[k][1]) > TAKEN for k, r in rows.items() if k != rid):
            out.append((rid, side))
    return out


def ways_out(table):
    """{frame: [(room, side)]} of every frame of the edge table with a way out (frame_ways_out())."""
    from bake.cave_shell import rooms as shell_rooms
    if not table.get("edges"):
        return {}
    index = shell_rooms.edges_by_room(table)
    out = {}
    for fid, f in sorted((table.get("frames") or {}).items()):
        found = frame_ways_out(f["rooms"], shell_rooms.edges_of_rows(table, index, f["rooms"]))
        if found:
            out[fid] = found
    return out


def storey_plane(source, order, rows, lowest):
    """The storey each point's land stands for: the storey of the room it took its height from (`source`: the lowest room over it, the room
    whose floor it spreads or terraces down from, the body's room its channel or sea runs from), the frame's lowest where none. The client
    cuts the land at the storey shown with it (FrameLand.make(), as MapWindow draws no room of a storey over the body's): a point of a higher
    storey stands no higher than the shown storey's cut."""
    of = np.array([int(rows[rid][4]) for rid in order] or [lowest], np.int8)
    return np.where(source >= 0, of[np.clip(source, 0, None)], lowest).astype(np.int8)


## A wall top's words (wall_top()): a rampart, a battlement, a parapet, a wall walk, the top of a wall, in the room's name.
WALL_TOP_WORDS = re.compile(r"\b(?:ramparts?|battlements?|parapets?|wall[- ]?walks?|walls?)\b", re.I)
## ... unless the name puts the room beside, under or in the wall, not on it ("Below the Rampart", "Inside the City Wall", "Opening in the Wall"),
## or names a street after it ("Wall Street").
WALL_BESIDE_WORDS = re.compile(r"\b(?:below|beneath|under|beside|by|near|inside|outside|behind|before|along|against|through|past|in|"
                               r"foot|gate|gates|breach|opening)\b[^,]*\b(?:ramparts?|battlements?|parapets?|walls?)\b"
                               r"|\bwalls?\s+(?:street|road|lane|way)\b", re.I)
## A hand's word per room where the name misleads (room id -> True: a wall top, False: not one).
WALL_TOP_HAND = {
    "109493": False,    # Narrow Walls (the Troll Warrens): a passage between walls of rock, not on a wall
    "109506": False,    # Marble Wall (the Troll Warrens): a hall's marble wall, not on a wall
}


def wall_top(rid, rows, facts, low):
    """Whether room `rid` is a wall top that spreads no floor past its rectangle (MAPEDIT.766; decided by Fable, 2026-11-22): a rampart or a wall
    walk is a built thing standing on the ground, not raised land, so the land past it falls in terraces from its own sides. A room whose name
    says so (WALL_TOP_WORDS, not WALL_BESIDE_WORDS) and whose floor spreads over the frame's lowest spread `low`; WALL_TOP_HAND first.
    Before, Ost-in-Edhil's north-east rampart (13238, 13239: storey 1) spread its wall-top floor two cells out of the town, a plateau ending in a
    9.2-high earth face north of 13240 ("a tall brown slab rising at the north-east corner")."""
    if str(rid) in WALL_TOP_HAND:
        return bool(WALL_TOP_HAND[str(rid)])
    name = str(((facts or {}).get(rid) or {}).get("name") or "")
    if not WALL_TOP_WORDS.search(name) or WALL_BESIDE_WORDS.search(name):
        return False
    return spread_of(rows[rid]) > low + 0.5


def spread_of(row):
    """The level a room's floor spreads past its rectangle at: its floor, but a roofed room's floor sunk under its storey (a cellar, a
    sunken hall) stays inside its walls and spreads at its storey's level, so the land round a building is not dug down to it."""
    storey, floor = int(row[4]) * LEVEL_HEIGHT, float(row[5])
    return storey if row_field(row, "sky") == "roofed" and floor < 0.0 else storey + floor


## The sea a hand lays in a frame over the world's sea mask (FEAT.258 step 2, the hand body; the mask alone is the world's map, not the frame's
## own words or place): {frame: [(x0, y0, x1, y1) frame cells, x east, y north]}. Its points are the sea's where they are open land or a
## deck and joined to the open sea, as the mask's are (lay_sea()).
HAND_SEA = {
    # Harlond (the user, 2026-11-12, on the Grand Quay 1651's wide view: "The piers to the north are not in the water. The Harlond city is
    # covered with the water from W and N at least"; on the Fishing Pier 1618: "There the sea is much more one to the west and north"):
    # the gulf north of Harlond, between it and Forlond, and west of it
    "space:the-grey-havens": [(32.0, -82.0, 49.0, -76.0), (30.0, -89.0, 38.0, -82.0)],
}


## The sea fronts a hand states in a frame the world's sea mask cannot hold (FIX.596): {frame: {room: [sides]}}, kept whatever the mask says
## (sea_fronts()): the sea lies from those sides as by the words, at SEA_DROP under the fronts' floor.
HAND_FRONTS = {
    # Avallone's Lamplit Quays (1802): "the stone harbour with its attendant ships ... lighting the crests of waves upon the sea"; the White Ship
    # (1814) is moored at its south side (the frame's model 1802:south). Valinor lies off the world's sea mask and the way to the ship is an
    # exit, not a sea closure, so the frame had no sea and the hull stood on nan land (ship_moorings_smoke; decided by Fable, 2026-11-22).
    "space:the-coastal-path": {"1802": ["south"]},
}


## The land a hand keeps in a frame where the world's sea mask holds the sea (FEAT.257's "land is the default"; the coast study's C2: the mask
## puts the coast on a town's own land): {frame: [(x0, y0, x1, y1) frame cells, x east, y north]}. No sea lies on its points, the mask's or a
## hand sea's (it wins over HAND_SEA where both name a point); the land there is the frame's open land.
HAND_LAND = {
    # Harlond (the user, 2026-11-22: "Harlond standing outside, in the water", "Harlond's walls all over beaches"): the mask made the town an
    # island, the sea right under its east and south walls. The words put land there: Rampart Road follows "the city wall that separates The
    # Grey Havens from the wilderness" (1610); the south wall's Watchtower (1703) has "a commanding view of the mountains of Ered Luin to the
    # south ... an approaching army from the south"; Harlond East Gate (1122) is entered from the land. The gulf stays north and west: the
    # land east of Rampart Road ends at the north edge of its corner room (1611, 47,-82), where the wall meets the shore (1612: the path
    # "follows the city wall and continues towards the shore"); the land south of the town starts east of the quays (Light Court 1645 and
    # A Large Foyer 1649, x 37, keep their sea to the west and south).
    "space:the-grey-havens": [(48.0, -100.0, 60.0, -81.0), (38.0, -100.0, 60.0, -89.0)],
}


def hand_box(table, fid, gx, gy):
    """Bool: the points (gx, gy frame lattice) the rectangles of `table` (HAND_SEA, HAND_LAND) hold in frame `fid`."""
    out = np.zeros(np.shape(gx), bool)
    for x0, y0, x1, y1 in table.get(fid, ()):
        out |= (gx >= x0) & (gx <= x1) & (gy >= y0) & (gy <= y1)
    return out


def hand_sea(fid, gx, gy):
    """Bool: the points (gx, gy frame lattice) a hand's sea (HAND_SEA) holds in frame `fid`."""
    return hand_box(HAND_SEA, fid, gx, gy)


def hand_land(fid, gx, gy):
    """Bool: the points (gx, gy frame lattice) a hand's land (HAND_LAND) keeps dry in frame `fid`."""
    return hand_box(HAND_LAND, fid, gx, gy)


def lay_sea(described, front_rooms, fronts, level, rows, rects, order, source, ring, px, py, kind, water, height, joins=None, decks=()):
    """The frame's sea (module text): where the world's sea mask holds the frame's points (`fronts` "sea_at", the frame on its map cells), every
    open point and every deck's (`decks`, indexes into `order`) the mask holds that is joined to the open sea (the land's edge, a front's
    side; a yard the rooms close round stays land) is the sea's; with no mask, from each front right at its sea side
    across the room's width through the rooms' spread, and on over the open points past the spread where the nearest room (`source`) is a
    front lying beyond one of its sea sides, and under a front's deck. A body of the sea's kind at `level`, appended to `described`; where the
    frame has rooms of the sea (`joins`, their body) the sea is that body. Its shore is a bank (bank())."""
    gx, gy = np.meshgrid(px, py)
    open_ = kind == OPEN
    deck = (kind == ROOM) & np.isin(source, list(decks))
    seed = np.zeros(kind.shape, bool)
    wedge = np.zeros(kind.shape, bool)
    for rid in front_rooms:
        near = (source == order.index(rid)) & open_
        x0, y0, x1, y1 = rects[rid]
        across_x, across_y = (gx >= x0) & (gx <= x1), (gy >= y0) & (gy <= y1)
        for side in fronts["sides"][rid]:
            out, span = {"north": (gy > y1, across_x), "south": (gy < y0, across_x), "east": (gx > x1, across_y), "west": (gx < x0, across_y)}[side]
            seed |= near & out & span & (ring <= SPREAD + 1)
            wedge |= near & out
    sea_at = fronts.get("sea_at")
    hand = hand_sea(fronts.get("frame", ""), gx, gy)
    dry = hand_land(fronts.get("frame", ""), gx, gy)      # a hand's land: no sea there, the mask's or a hand sea's
    if sea_at is not None:
        # the mask's points joined to the open sea (the land's edge or a front's side): a yard the rooms close round stays land
        reach = (open_ | deck) & (sea_at(gx, gy) | hand) & ~dry
        edge = np.zeros(kind.shape, bool)
        edge[[0, -1], :] = edge[:, [0, -1]] = True
        beyond = reach & (edge | seed)
    else:
        reach = open_ & (ring > SPREAD) & wedge & ~dry
        beyond = seed & ~dry
    while True:                        # the reach's points joined to the sea's (4 neighbours)
        pad = np.pad(beyond, 1)
        grown = beyond | (reach & (pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]))
        if np.array_equal(grown, beyond):
            break
        beyond = grown
    if sea_at is None and beyond.any():
        beyond |= deck & np.isin(source, [order.index(rid) for rid in front_rooms])
    if not beyond.any():
        return
    if joins is not None:
        n = joins["id"]
        joins["fronts"] = list(front_rooms)
    else:
        n = len(described) + 1
        described.append({"id": n, "level": level, "storey": int(rows[front_rooms[0]][4]), "kind": "sea", "kind_by": fronts["by"], "rooms": [],
                          "opens": "", "fronts": list(front_rooms)})
    open_sea = beyond & open_
    water[beyond], height[beyond] = n, level - BED
    kind[open_sea] = WATER
    bank(height, kind, water, n, level, beyond)


def lay_decks(described, footing, body_of, rows, rects, facts, owner, order, water, height):
    """A deck over a river or a lake (the decks rule for every body, not the sea's alone: Tharbad's A Landing 11576 and On the Docks
    119659 stood on dry land beside the Greyflood): a room the client draws as a deck (water_verdict.is_deck_room()), not itself a
    room of water, whose rectangle touches a room of a river's or a lake's body has that body's water and bed under its deck (its points
    keep the room's kind: the deck is the room's floor), the body a storey under it or on its own. Where the sea already lies under it
    (lay_sea()), the sea stays."""
    for rid in footing:
        if rid in body_of or not is_deck_room(facts.get(rid)):
            continue
        a = rects[rid]
        touching = [body_of[w] for w in sorted(body_of, key=str) if described[body_of[w] - 1]["kind"] != "sea" and touches(a, rects[w])]
        if not touching:
            continue
        body = described[touching[0] - 1]
        here = (owner == order.index(rid)) & (water == 0)
        # (a deck at its water's own level, 11576 at the Greyflood's -4.6, is a quay at the waterline: water under it would lie in its plane)
        if body["level"] > int(rows[rid][4]) * LEVEL_HEIGHT + float(rows[rid][5]) - DECK_OVER_LEAST or not here.any():
            continue
        water[here], height[here] = body["id"], body["level"] - BED


## A room whose words put it below or under a bridge (Below the Drawbridge, Under the Bridge) and a room of the bridge itself.
UNDER_BRIDGE = re.compile(r"\b(below|under|beneath)\b.*bridge\b", re.I)
BRIDGE_DECK = re.compile(r"bridge\b", re.I)


def lay_bridge_dikes(footing, body_of, rows, rects, facts, owner, order, water, height, tops):
    """A bridge deck spans what lies under it (the user, 2026-11-13, at the Old Castle's drawbridge 3986: "Just actually draw 3988 below the
    bridge"): a room named for a bridge whose rectangle touches a room named below or under a bridge, on a storey under it, has the dry land
    under its deck sunk to that room's floor, so the cut the under-room lies in runs under the deck and the deck stands over it by the storeys
    between (the points keep the deck's kind: the deck is the room's floor; the faces at the drop are the dike's steep walls). Water under the
    deck (lay_decks()) is kept. The under-room may lie right under the deck (the same cell, FIX.475): it then owns those points (the lowest
    room wins) and its floor is their ground already; the deck's points it does not cover sink to its floor as when it touches. Returns the decks done."""
    done = []
    for rid, below in decks_over_dikes(footing, body_of, rects, facts, tops).items():
        here = (owner == order.index(rid)) & (water == 0)
        height[here] = min(tops[u] for u in below) - UNDER_ROOM
        done.append(rid)
    return done


def decks_over_dikes(footing, body_of, rects, facts, tops):
    """{deck room: [the rooms under it]} of lay_bridge_dikes(): a room named for a bridge whose rectangle touches a room named below or under
    a bridge on a storey under it (DECK_OVER_LEAST), in `footing`'s order."""
    name = lambda rid: str((facts.get(rid) or {}).get("name") or "")
    out = {}
    for rid in footing:
        if rid in body_of or UNDER_BRIDGE.search(name(rid)) or not BRIDGE_DECK.search(name(rid)):
            continue
        below = [u for u in footing if u not in body_of and UNDER_BRIDGE.search(name(u)) and touches(rects[rid], rects[u])
                 and tops[u] <= tops[rid] - DECK_OVER_LEAST]
        if below:
            out[rid] = below
    return out


## How far a deck stands over its water at the least to have the water under it (lay_decks()).
DECK_OVER_LEAST = 0.3


def touches(a, b):
    """Whether two rectangles (x0, y0, x1, y1) meet or overlap."""
    return a[0] <= b[2] + 1e-6 and b[0] <= a[2] + 1e-6 and a[1] <= b[3] + 1e-6 and b[1] <= a[3] + 1e-6


def distance_to(where, most):
    """Each point's distance in points (Euclidean, over the offsets within `most`) to the nearest point of `where`, inf past `most`."""
    out = np.where(where, 0.0, np.inf)
    for dy in range(-most, most + 1):
        for dx in range(-most, most + 1):
            r = math.hypot(dx, dy)
            if 0 < r <= most:
                out = np.where(grid.shift(where, dy, dx), np.minimum(out, r), out)
    return out


def bank(height, kind, water, n, level, laid):
    """The shore of body `n` at `level` as a bank, in place: the bed under the water it `laid` (not its own rooms of water, whose bed is BED
    under their floor) rises from BED under the level BANK points out from the shore to just under it there, and the open land past the shore
    (none of a room's points) falls to the level over BANK points where it stands higher. The shore lies between the last point of water and
    the first of land, so both sides take half a point off their distance."""
    sea = water == n
    dry = ~sea & (kind != ROCK) & (kind != SHELL)
    if not dry.any():
        return
    if laid.any():
        out = distance_to(dry, BANK)
        height[laid] = (level - BED * np.minimum(1.0, (out[laid] - 0.5) / BANK)).astype(height.dtype)
    land = dry & (kind == OPEN) & (height > level)
    inland = distance_to(sea, BANK)
    fall = land & np.isfinite(inland)
    height[fall] = (level + (height[fall] - level) * np.minimum(1.0, (inland[fall] - 0.5) / BANK)).astype(height.dtype)


def sea_ends(table):
    """[(room, side, the room across)] in the edge table's order: each end of an edge whose closure there is the sea's on a CHANNEL_WAYS side
    (what sea_fronts() looks at; make_all() lists them once for all the frames, bake-speed 4c)."""
    out = []
    for e in table.get("edges") or ():
        for own, other in (("a", "b"), ("b", "a")):
            side = e.get("dir_" + own)
            if side in CHANNEL_WAYS and (e.get("closure_" + own) or {}).get("sea"):
                out.append((e.get(own), side, e.get(other)))
    return out


def sea_fronts(table, fid, facts=None, folder=None, ends=None):
    """A frame's sea fronts (module text), or None: {"sides": {room: [sides]}, "by", "sea_at"}. The sides the edge table closes as the sea's
    that face out of the frame (no room across, or one of another frame); with the world's sea mask (sea_mask.bin in `folder`) only those
    whose front's cell or one of SEA_LOOK cells beyond it on the map (`facts` x, y) is the sea's ("world"), and where most of the frame's rooms
    keep their map cells' places (FRAME_ON_MAP) `sea_at`(x, y) the mask at a frame point; every such side by the words where there is none."""
    rooms = table["frames"][fid]["rooms"]
    found = defaultdict(list)
    for rid, side, across in (sea_ends(table) if ends is None else ends):
        if rid in rooms and across not in rooms and side not in found[rid]:
            found[rid].append(side)
    stated = {rid: list(sides) for rid, sides in HAND_FRONTS.get(fid, {}).items() if rid in rooms}
    for rid, sides in stated.items():
        found[rid].extend(side for side in sides if side not in found[rid])
    found = {rid: sides for rid, sides in found.items() if sides}
    if not found:
        return None
    sea = sea_mask(folder) if folder else None
    if sea is None:
        return {"sides": found, "by": "words", "sea_at": None, "frame": fid}
    mask, box, per = sea
    facts = facts or {}

    def on_map(x, y):
        j, i = (int(box["north"]) - np.asarray(y)) * per + per // 2, (np.asarray(x) - int(box["west"])) * per + per // 2
        inside = (j >= 0) & (j < mask.shape[0]) & (i >= 0) & (i < mask.shape[1])
        return inside & mask[np.clip(j, 0, mask.shape[0] - 1), np.clip(i, 0, mask.shape[1] - 1)]

    step = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
    kept = {}
    for rid, sides in found.items():
        fact = facts.get(rid)
        if fact is None:
            continue
        for side in sides:
            ks = np.arange(SEA_LOOK + 1)
            if on_map(int(fact["x"]) + step[side][0] * ks, int(fact["y"]) + step[side][1] * ks).any():
                kept.setdefault(rid, []).append(side)
    if not kept:
        return {"sides": stated, "by": "hand", "sea_at": None, "frame": fid} if stated else None
    for rid, sides in stated.items():
        kept.setdefault(rid, [])
        kept[rid].extend(side for side in sides if side not in kept[rid])
    shifts = Counter((int(facts[rid]["x"]) - int(round(r[0] + 0.5)), int(facts[rid]["y"]) - int(round(r[1] + 0.5)))
                     for rid, r in rooms.items() if rid in facts)
    def at_texel(x, y):
        """The mask at a lattice point of the map (a cell c spans [c, c + 1), its north row of texels first): the mask's own texels."""
        j = np.floor((int(box["north"]) + 1 - np.asarray(y)) * per).astype(np.int64)
        i = np.floor((np.asarray(x) - int(box["west"])) * per).astype(np.int64)
        inside = (j >= 0) & (j < mask.shape[0]) & (i >= 0) & (i < mask.shape[1])
        return inside & mask[np.clip(j, 0, mask.shape[0] - 1), np.clip(i, 0, mask.shape[1] - 1)]

    sea_at = None
    if shifts:
        (dx, dy), n = shifts.most_common(1)[0]
        if n >= FRAME_ON_MAP * len(rooms):
            sea_at = lambda x, y: at_texel(np.asarray(x) + dx, np.asarray(y) + dy)  # noqa: E731
    return {"sides": kept, "by": "world", "sea_at": sea_at, "frame": fid}


def sea_mask(folder):
    """(sea mask bool array, world.json box, texels a room) of the bake's world in `folder`, None where it has none."""
    from bake.world_io import read_raster
    meta_path = os.path.join(folder, "world.json")
    if not (os.path.exists(os.path.join(folder, "sea_mask.bin")) and os.path.exists(meta_path)):
        return None
    with open(meta_path, encoding="utf-8") as handle:
        meta = json.load(handle)
    spec = meta.get("classes") or {}
    box = meta.get("box") or {}
    if not spec or not box:
        return None
    sea = read_raster(folder, {"file": "sea_mask.bin", "width": spec["width"], "height": spec["height"]}) > 0
    return sea, box, int(spec.get("texels_per_room", 2))


def faces_of(height, water, source, order, facts, rows, bodies):
    """face u8 of each point: 1 + face_kinds family of the largest drop of FACE_DROP or more to a neighbour, 0 none."""
    shape = height.shape
    out = np.zeros(shape, np.uint8)
    most = np.zeros(shape)
    kind_of = {b["id"]: b["kind"] for b in bodies}
    cache = {}
    rooms = {}

    def room(k):
        if k < 0:
            return None
        if k not in rooms:
            rid = order[k]
            f = facts.get(rid) or {}
            rooms[k] = fk.Room(rid, f.get("terrain") or row_field(rows[rid], "terrain"), f.get("text") or "", bool(f.get("deathtrap")), False, {},
                               f.get("region") or "", f.get("name") or "")
        return rooms[k]

    for dj, di in ((0, 1), (1, 0), (0, -1), (-1, 0)):
        other = np.full(shape, np.nan)
        osrc = np.full(shape, -1, np.int32)
        owet = np.zeros(shape, np.uint8)
        rs = slice(max(dj, 0), shape[0] + min(dj, 0))
        cs = slice(max(di, 0), shape[1] + min(di, 0))
        rd = slice(max(-dj, 0), shape[0] + min(-dj, 0))
        cd = slice(max(-di, 0), shape[1] + min(-di, 0))
        other[rd, cd], osrc[rd, cd], owet[rd, cd] = height[rs, cs], source[rs, cs], water[rs, cs]
        drop = height - other
        hit = (drop >= FACE_DROP) & (drop > most)
        if not hit.any():
            continue
        js, is_ = np.nonzero(hit)
        wet = np.where(owet[js, is_] > 0, owet[js, is_], water[js, is_])
        flow = np.array([FLOW.get(kind_of.get(int(w)), fk.NO_WATER) if w else fk.NO_WATER for w in wet.tolist()], np.int64)
        d = drop[js, is_]
        keys = np.stack([source[js, is_], osrc[js, is_], flow, d > fk.BANK_DROP, d >= fk.CHALK_DROP], axis=1).astype(np.int64)
        uniq, back = np.unique(keys, axis=0, return_inverse=True)
        fams = []
        for n, key in enumerate(uniq.tolist()):
            key = tuple(key)
            if key not in cache:
                cache[key] = fk.edge_kind(room(key[0]), room(key[1]), None, float(d[np.argmax(back.reshape(-1) == n)]), key[2])[0]
            fams.append(cache[key])
        out[js, is_] = 1 + np.asarray(fams, np.uint8)[back.reshape(-1)]
        most[js, is_] = d
    return out


def with_decks(facts, folder):
    """`facts` with each room the client draws as a deck over water marked `deck_front` (water.json `deck_fronts` in `folder`: bake_facts.gd's,
    MapPresentation.deck_over_water(), room.deck's one owner, FIX.807), a copy; `facts` as they are without the file. A water.json made
    before the key stops the bake (ValueError): every frame's deck would vanish silently."""
    path = os.path.join(folder, "water.json") if folder else None
    if not path or not os.path.exists(path):
        return facts
    with open(path, encoding="utf-8") as handle:
        doc = json.load(handle)
    if "deck_fronts" not in doc:
        raise ValueError("%s has no `deck_fronts` (made before FIX.807): bake the world's water again" % path)
    fronts = doc["deck_fronts"] or {}
    return {rid: (dict(f or {}, deck_front=fronts[str(rid)]) if str(rid) in fronts else f) for rid, f in (facts or {}).items()}


def world_kinds(folder, world_rooms, wanted):
    """{world room: river, lake or sea} of the rooms `wanted` (the rows' `opens`) by the bake's world water in `folder`: the reach of water.json
    that holds the room (REACH_KIND), the sea where the sea mask (sea_mask.bin, texels of world.json `classes`) holds the room's cell.
    `world_rooms` the land pass's rooms (x, y their cell on the map). A missing file decides nothing."""
    out = {}
    wanted = {str(r) for r in wanted}
    path = os.path.join(folder, "water.json")
    if os.path.exists(path):
        with open(path, encoding="utf-8") as handle:
            for reach in json.load(handle).get("reaches") or ():
                kind = REACH_KIND.get(reach.get("kind"))
                for rid in reach.get("rooms") or ():
                    if str(rid) in wanted and kind:
                        out.setdefault(str(rid), kind)
    mask = sea_mask(folder)
    if mask is not None:
        sea, box, per = mask
        for rid in wanted:
            room = world_rooms.get(rid)
            if room is None:
                continue
            j, i = (int(box["north"]) - int(room["y"])) * per + per // 2, (int(room["x"]) - int(box["west"])) * per + per // 2
            if 0 <= j < sea.shape[0] and 0 <= i < sea.shape[1] and sea[j, i]:
                out[rid] = "sea"
    return out


def wanted_rooms(table):
    """The world rooms the frames' rooms of water open on (the rows' `opens`)."""
    return {str(row_field(r, "opens")).split(":", 1)[-1] for f in (table.get("frames") or {}).values() for r in f["rooms"].values()
            if row_field(r, "opens")}


def shelled(fid, rows, table, facts=None, waves=(), pilot_path="data/cave_shell_pilot.json", pilot=None, index=None, forms=None, chambers=None):
    """The rooms of frame `fid` the cave shell draws: a frame of its waves (bake/cave_shell/step.py wave_frames()), each room as the shell owns
    it (rooms.frame_rooms(): the owner's record, MasonryRule's, FIX.816, and the shell's geometry), so the land and the shell agree.
    `pilot`, `index` (rooms.edges_by_room()), `forms`, `chambers`: read once by a caller asking for many frames (make_all())."""
    from bake.cave_shell import rooms as shell_rooms
    if fid not in waves:
        return set()
    if pilot is None:
        with open(pilot_path) as handle:
            pilot = json.load(handle)
    names = {rid: said_of(f) for rid, f in (facts or {}).items() if rid in rows}
    mine = shell_rooms.edges_of_rows(table, index, rows) if index is not None else None
    return {rid for rid, room in shell_rooms.frame_rooms(table, rows, names, pilot, forms, chambers, mine).items() if room.shell}


def said_of(fact):
    """What the shell reads of a room (rooms.frame_rooms()'s `names`: name, words, load flags) from the map's facts (coarse_bodies.load_world():
    `text` its words, `deathtrap`): the undrawn falls, so that the land and the shell own a room alike."""
    fact = fact or {}
    return {"name": str(fact.get("name") or ""), "desc": str(fact.get("text") or ""), "loadflags": "DEATHTRAP" if fact.get("deathtrap") else ""}


def make_all(table, facts=None, world_kind=None, folder=None, shells=None, lines=None, memo=None, ways=None):
    """{frame id: Land} of every frame of the edge table that gets a land; `folder` the bake's world whose sea mask keeps a sea front (sea_fronts()).
    With `shells` (a dict), fills it with {frame id: ShellPlane} of the cave shell's frames (shell_plane()). `lines`: the hand face lines
    (bake/side_hand.py face_lines()). `memo`: a bake.side_keys.Memo: each frame's make() from the piece store where its arguments (its rows,
    its rooms' facts, the world kinds its rows open on, its sea fronts, shell, mouths and faces) are the same. `ways`: ways_out(table), made
    here when None."""
    from bake import masonry
    from bake.cave_shell import rooms as shell_rooms, step as shell_step
    out = {}
    ends = sea_ends(table)
    waves = set(shell_step.wave_frames(table=table))
    ways = ways_out(table) if ways is None else ways
    facts, world_kind = facts or {}, world_kind or {}
    once = {}
    if waves:       # what every shelled() reads, read once (602 frames scanned the whole table each: 25 s)
        with open("data/cave_shell_pilot.json") as handle:
            once = {"pilot": json.load(handle), "index": shell_rooms.edges_by_room(table), "forms": masonry.forms(), "chambers": masonry.chambers()}
    args = {}
    for fid in sorted(table.get("frames") or {}):
        if table["frames"][fid].get("vessel"):
            continue        # a ship's storeys stand on its hull, its sea is its mooring's (FIX.69/FIX.77; decided by Fable, 2026-11-21)
        rows = table["frames"][fid]["rooms"]
        shell = shelled(fid, rows, table, facts, waves, **once)
        mouths_here = ways.get(fid, ()) if fid in waves else ()
        faces = faces_of_frame(lines, rows)
        args[fid] = (rows, facts, world_kind, sea_fronts(table, fid, facts, folder, ends) if needs_land(rows, faces) else None, shell, mouths_here, faces)

    def one(fid):       # a frame's land and its shell's plane (shell_plane())
        rows, shell = args[fid][0], args[fid][4]
        return make(*args[fid]), (shell_plane(rows, shell, ways.get(fid, ())) if shells is not None and shell else None)
    if memo is not None:
        from bake import side_keys

        def view(fid):
            rows, _, _, fronts, shell, mouths_here, faces = args[fid]
            opens = {str(row_field(r, "opens")).split(":", 1)[-1] for r in rows.values() if row_field(r, "opens")}
            return side_keys.canon({"rows": rows, "facts": {rid: facts.get(rid) for rid in sorted(rows)}, "kinds": {r: world_kind.get(r) for r in sorted(opens)},
                                    "fronts": fronts, "shell": shell, "mouths": mouths_here, "faces": faces, "plane": shells is not None,
                                    "ways": ways.get(fid, ())})
        made = memo.by_view("frame_land", {fid: view(fid) for fid in args}, one)
    else:
        made = {fid: one(fid) for fid in args}
    for fid in sorted(args):
        land, plane = made[fid]
        if land is not None:
            out[fid] = land
        if plane is not None:
            shells[fid] = plane
    return out


def encode(lands, shells=None, ways=None):
    """frame_land.bin's bytes (the module's text): the lands, the shell planes of `shells` ({frame id: ShellPlane}) and the frames' ways
    out `ways` (ways_out())."""
    frames, blobs, at = {}, [], 0
    for fid in sorted(lands):
        land = lands[fid]
        h = np.clip(np.round(land.height * 100), -32768, 32767).astype("<i2")
        blob = h.tobytes() + land.kind.astype(np.uint8).tobytes() + land.face.astype(np.uint8).tobytes() + land.water.astype(np.uint8).tobytes() \
            + land.storey.astype(np.int8).tobytes()
        frames[fid] = {"west": land.west, "north": land.north, "wide": land.wide, "deep": land.deep, "offset": at, "count": int(land.height.size),
                       "base": land.base, "storeys": land.storeys, "bodies": land.bodies}
        if land.shell:
            frames[fid]["shell"] = True
        blobs.append(blob)
        at += len(blob)
    planes = {}
    for fid in sorted(shells or {}):
        plane = shells[fid]
        bits = np.packbits(plane.plane.astype(bool).ravel()).tobytes()
        planes[fid] = {"west": plane.west, "north": plane.north, "wide": plane.wide, "deep": plane.deep, "offset": at, "count": int(plane.plane.size)}
        blobs.append(bits)
        at += len(bits)
    head = json.dumps({"schema": SCHEMA, "what": "each local frame's own land and water (bake/frame_land.py, FEAT.231)", "per": PER,
                       "ways_out": {fid: [list(w) for w in found] for fid, found in sorted((ways or {}).items())},
                       "level_height": LEVEL_HEIGHT, "face_drop": FACE_DROP, "bed": BED, "kinds": list(KINDS), "families": list(fk.KINDS),
                       "record": "a frame's points (wide*per columns, deep*per rows, row 0 the north) from offset, planes: height i16 (/100, the frame's "
                                 "units: storey*level_height + floor), kind u8 (kinds), face u8 (0 none, else 1 + families index), water u8 (0 dry, "
                                 "else a body's id), storey i8 (the storey of the room the point took its height from, the lowest where none); "
                                 "little endian", "frames": frames, "shell_reach": SHELL_REACH, "shells": planes,
                       "water_rules": WATER_RULES}, separators=(",", ":")).encode("utf-8")
    raw = b"FLND" + struct.pack("<I", len(head)) + head + b"".join(blobs)
    try:
        from compression import zstd
        return b"Z" + zstd.compress(raw, 12)
    except ImportError:
        import zlib
        return b"D" + zlib.compress(raw, 9)


def decode(data, shells=None):
    """(header, {frame id: Land}) of frame_land.bin's bytes; with `shells` (a dict), fills it with the header's shell planes {frame id: ShellPlane}."""
    if data[:1] == b"Z":
        from compression import zstd
        raw = zstd.decompress(data[1:])
    else:
        import zlib
        raw = zlib.decompress(data[1:])
    assert raw[:4] == b"FLND"
    n = struct.unpack("<I", raw[4:8])[0]
    head = json.loads(raw[8:8 + n].decode("utf-8"))
    body = raw[8 + n:]
    lands = {}
    for fid, f in head["frames"].items():
        count, at = int(f["count"]), int(f["offset"])
        shape = (int(f["deep"]) * PER, int(f["wide"]) * PER)
        h = np.frombuffer(body, "<i2", count, at).reshape(shape).astype(np.float32) / 100.0
        at += 2 * count
        planes = [np.frombuffer(body, np.uint8, count, at + k * count).reshape(shape) for k in range(3)]
        storey = np.frombuffer(body, np.int8, count, at + 3 * count).reshape(shape)
        lands[fid] = Land(f["west"], f["north"], f["wide"], f["deep"], h, planes[0], planes[1], planes[2], f["base"], f["bodies"], f["storeys"],
                          storey, bool(f.get("shell", False)))
    if shells is not None:
        for fid, f in (head.get("shells") or {}).items():
            count, at = int(f["count"]), int(f["offset"])
            bits = np.unpackbits(np.frombuffer(body, np.uint8, (count + 7) // 8, at))[:count]
            shells[fid] = ShellPlane(f["west"], f["north"], f["wide"], f["deep"], bits.reshape((int(f["deep"]) * PER, int(f["wide"]) * PER)).astype(bool))
    return head, lands


def run(table, facts, folder=None, world_rooms=None, out=None, overlays_dir=None, memo=None):
    """The side pass's call (side_frames.lay(), before the frames' sides): every frame's Land on the map's `facts`, the world water's kinds read
    from `folder` (world_kinds(), none when None); with `out` (a folder) writes frame_land.bin there. Returns {frame id: Land}."""
    facts = with_decks(facts, folder)
    kinds = world_kinds(folder, world_rooms or {}, wanted_rooms(table)) if folder else {}
    from bake import hand_layers, side_hand
    shells, ways = {}, ways_out(table)
    lands = make_all(table, facts, kinds, folder, shells, side_hand.face_lines(overlays_dir or hand_layers.OVERLAYS)[0], memo, ways)
    if out:
        with open(os.path.join(out, "frame_land.bin"), "wb") as handle:
            handle.write(encode(lands, shells, ways))
    return lands


def census(lands):
    lines = ["frame land: %d frames" % len(lands)]
    for fid, land in sorted(lands.items()):
        faces = int((land.face > 0).sum())
        lines.append("  %s: %dx%d cells, storeys %s, base %.2f, %d face points, bodies %s" % (
            fid, land.wide, land.deep, land.storeys, land.base, faces, ", ".join("%s %s(%s)" % (b["kind"], b["level"], b["kind_by"]) for b in land.bodies) or "none"))
    return "\n".join(lines)


def main(argv=None):
    import argparse
    from bake import coarse_bodies as cb
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    wd = os.path.join(here, "data", "world")
    parser = argparse.ArgumentParser(description="each local frame's land and water: a census (and with --out, frame_land.bin)")
    parser.add_argument("--map", required=True)
    parser.add_argument("--world", default=wd)
    parser.add_argument("--edges", default=None)
    parser.add_argument("--overlays", default=os.path.join(here, "data", "overlays"))
    parser.add_argument("--out", default=None, help="a folder to write frame_land.bin into")
    args = parser.parse_args(argv)
    table = cb.read_edges(args.edges or os.path.join(args.world, "edges.json.gz"))
    ids = {rid for f in (table.get("frames") or {}).values() for rid in f["rooms"]}
    wanted = wanted_rooms(table)
    base = cb.load_world(args.map, {rid: 0.0 for rid in ids | wanted}, args.overlays)
    print(census(run(table, base["rooms"], args.world, base["rooms"], args.out)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
