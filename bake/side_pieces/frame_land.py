"""A local frame's own land and water (FEAT.231 step B): every non-vessel frame with surface rooms stands on land of its own, so no storey of an
instance floats (the user, 2026-11-11, Ost-in-Edhil: "the 3+ levels float in the air"; "add the river waters down below at the piers").

The rule, one grid a frame (the edge bake's rows, data/world/edges.json.gz `frames`, bake/edges/frames.py: rectangle, storey,
floor, sky, terrain, water kind by the words and the world's water the room opens on):
  footing        under a room the land is the floor of the LOWEST room standing there (storey * LEVEL_HEIGHT + floor): every room stands on
                 the land or on a room of a lower storey in its column, and the land never rises over a lower room's floor (nothing covered);
                 a room of water's floor is its body's level, the land under it its bed (BED under the level)
  vessels       a ship's frame (the edge table's `vessel`, SeaLevel.is_ship()) gets no land: its storeys stand on its hull and its sea is
                 its mooring's (SeaLevel.sea_level(), ship_children()), which the frame's own rooms cannot know (FIX.596; decided by Fable,
                 2026-11-21: FIX.69/FIX.77 win for vessels, every other frame keeps this module's rule)
  rock           an underground room (sky "underground") is no footing: a column no footing room holds is ROCK (the client leaves it to
                 the surround) where an underground room there reaches the storey of its land (storey_plane()) or lies farther than BURIED_REACH cells from every
                 room under the sky; one wholly below the land and within that leaves the column as if no room were there (FIX.2459: cellar tunnels under a town's edge laid bare rock patches in its field). A
                 frame of underground rooms only (Moria's halls) has no land. A room of water a body runs through is footing whatever its sky (water_members(), R1: the sky is the
                 lid over the water, a water gate's arch, never whether it runs), and a room under a body's water (UNDERWATER) is its bed,
                 never footing (under_water(), R2: the surface owns the column)
  shell          in a frame the cave shell draws, on each storey, a point nearer a room of the shell than any other room of that storey is
                 the shell's rock on that storey (shell_rock(); on a storey with a room under the open sky, or any room the
                 shell does not draw, no further than the shell draws), so the surround of that storey draws none there (FIX.652, option C: the bake
                 decides once per point who owns the rock; FIX.974: a storey's rooms alone, never a kept room of another storey): every
                 frame of the shell's waves, land or none, gets a plane per storey it has rooms on, a bit a point, in the header's `shells`
                 (shell_plane(): the rooms' window, SHELL_REACH cells past it where kept rooms share the frame), the runtime surround's one
                 answer (FrameLandFile.shell_plane(frame, storey)). In a land, a point is the kind SHELL (no land there either) where
                 it is the shell's rock on the storey of the room its land comes from (storey_rock(), the same rule), less a room's own
                 and the strip past a mouth (the land's, FIX.640): a footing room's land is never taken by a cave of another storey.
  ways out       a frame's ways out (frame_ways_out(), the fact frame.way_out): the outside cell past each level way into a room the frame
                 does not hold is open ground, never the shell's rock, written for every frame in the header's `ways_out`: the game's
                 surround lays the way's ground there (FrameLandFile.ways_out(), InstanceSurround.way_tiles()) and the cave shell opens
                 its mouth onto it (MAPEDIT.1417: A Damp Cave 986's way out ended in a flat rock face)
  past the rooms each room's floor spreads SPREAD points past its rectangle (the lower of two wins, as side_frames.flat_ground(); a roofed
                 room's floor sunk under its storey spreads at the storey's level, spread_of()); where two
                 spreads of different floors meet, the open land eases from one floor to the other a terrace's grade a point
                 (between_rooms(), FIX.1910: no wedge stands half way between two rooms; a strip too narrow keeps the step
                 at the higher room's own side) and the land past the spread starts from the eased rim (past_the_rim()), then the
                 land slopes down one storey every TERRACE points, down to the ground of the dry room it borders (dry_ground(): at most
                 the frame's ground storey, so each side of a town runs on at its own field's level) and never under the frame's base,
                 which water keeps: the lowest spread, or the highest bank of a body that opens on the world's water where that is
                 higher (the river's plain: the land beside it is never under it).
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
                 open sea (the land's edge or a front's side), however near a room, is the sea; with no mask it lies right at a front's side across the room's width and on past the
                 rooms' spread out to the land's edge, wherever the nearest room is a front facing it.
  stated coast   a space whose coast a hand states (data/overlays/frame_sides_hand.json, frame_coast.py: the Grey Havens, FEAT.258) reads no
                 mask: land is the default, the sea stands only in the stated gulf, before the fronts and under the decks
                 these touch; its cliffs, rocks, streams and still water's banks are laid with it (finish_coast(), lay_streams())
  decks          a room the client draws as a deck (water_verdict.is_deck_room(): water.json `deck_fronts`, FIX.807) stands on
                 piles over the sea: where the sea mask holds its points (a front's, with no mask) the sea and its bed lie under its deck.
  bank           every body's shore is a bank, not a step (the sea's from lay_sea(), a river's or a lake's from make(), R4): the bed rises from BED under the level BANK points out to just under it at the shore,
                 and the open land past the shore falls to the level over BANK points (bank()), all under one sea sheet.
  hillside       a town whose space states one (bake/inputs/hillside_spec.py) has that slope for its open ground and under the rooms it names
                 (bake/side_pieces/frame_hill.py); a stream whose rooms it names runs down it in reaches at most FALL_STEP apart
                 (frame_course.follow()), a pool on it stays level
  faces          a drop of FACE_DROP or more from a point to its neighbour gives the higher point the face's family (bake/planes/face_kinds.py
                 edge_kind() of the two rooms the points hold or took their height from, with the water beside it); every dry open point
                 with no such drop has the family a face cut there would have (ground_faces(): edge_kind() of the room it took its height
                 from alone, none past every room's reach), because the client cuts the land under a drawn room or plot (FIX.1656)

frame_land.bin (the bake's world pack; the client's src/runtime/world/frame_land.gd reads it, step C):
  b"Z" + zstd(raw) (b"D" + zlib(raw) where zstd is missing); raw = b"FLND" + u32 header length + the header (json, utf-8) + the points
  header {"schema", "what", "per", "level_height", "face_drop", "bed", "kinds", "families", "record", "shell_reach",
          "frames": {frame id: {"west", "north", "wide", "deep", "offset", "count", "base", "storeys": [lowest, highest], "spans" (the bridges a fosse runs on under),
                                "beaches" (the dry rooms whose floor this land is, frame_coast.lay_beach()), "shell" (true in a
                                frame the cave shell draws), "bodies": [{"id", "level", "storey", "kind", "kind_by", "rooms", "opens"}]}},
          "shells": {frame id: {"west", "north", "wide", "deep", "count", "storeys": {storey: offset}}}}: every shell frame, the shell's
          rock (shell_plane(), shell_rock() by the storey's rooms) for each storey the frame has rooms on, as bits (numpy packbits, the
          first point the high bit) from the storey's offset, `count` points a storey (schema 5, FIX.974; a reader refuses another schema)
  a frame's points: wide * PER columns by deep * PER rows, row 0 the north (the same points as side_pieces.Ground and side_frames.flat_ground():
  point (j, i) at the lattice's x = west + (i + 0.5) / PER, y = north + 1 - (j + 0.5) / PER, a cell c spanning [c, c + 1)), planes one after
  another from `offset` (bytes into the points): height i16 (hundredths of a unit, the frame's own units: storey * LEVEL_HEIGHT + floor), kind
  u8 (KINDS), face u8 (0 no stated land, else 1 + face_kinds family: ROCK 1, CLAY 2, SANDSTONE 3, ICE 4, BANK 5, CHALK 6), water u8 (0 dry, else a
  body's id), storey i8 (storey_plane(): the storey of the room the point took its height from).

    python3 -m bake.side_pieces.frame_land --map MAP [--world DIR] [--edges FILE] [--out FILE]    a census of the frames' land (and with --out, the file)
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

from bake.shared import common, cover_codecs
from bake.planes import face_kinds as fk
from bake.side_pieces.shell_rock import OUT_SIDES, frame_ways_out, lattice_rect, outside_box, shell_rock, surface_storeys
from bake.shared import crossing_words, grid
from bake.shared import sea_cells
from bake.shared import surface_rank
from bake.side_pieces import frame_coast, frame_course, frame_earthworks, frame_hill, frame_land_file
from bake.edges import edge_index
from bake.water.water_verdict import is_deck_room
from bake.water.shape_over import SHAPE_OVER
from bake.room_rules.side_records import split_way

WATER_RULES = 2
STREAM_BANK = int(math.ceil(frame_course.BANK_RUN / grid.UNIT))
SCHEMA = 5
from bake.shared.grid import LEVEL_HEIGHT  # noqa: E402
PER = grid.FINE
SPREAD = 2 * PER
TERRACE = PER // 2
FACE_DROP = grid.STEP_MAX
BED = 1.5
SEA_DROP = 1.2
SEA_LOOK = 3
BANK = PER
COURSE_WALL_DEPTH = 0.5
COURSE_BANK = 0.5
FRAME_ON_MAP = 0.5
MARGIN_MOST = 16
OPEN, ROOM, ROCK, WATER, SHELL = range(5)
KINDS = ("open", "room", "rock", "water", "shell")
SHELL_REACH = 20
BURIED_REACH = 3
UNDERGROUND = "underground"
ROOFED = "roofed"
POOL = "pool"
REACH_KIND = {"lake": "lake", "shallow_lake": "lake", "river": "river", "shallow": "river", "course": "river"}
FLOW = {"river": fk.RUNNING, "lake": fk.STILL, "sea": fk.SEA}
CHANNEL_WAYS = ("north", "east", "south", "west")
BANK_RISE = SHAPE_OVER
COURSE_TAPER = 1.0
WEIR = 0.15
ROW = ("west", "south", "width", "height", "storey", "floor", "scale", "walls", "sky", "terrain", "water", "opens")


class Land:
    """One frame's land: `height` (deep * PER, wide * PER) float32 in the frame's units, `kind`, `face`, `water` uint8 on the same points,
    `storey` int8 on them (storey_plane()), the cells `west`, `north`, `wide`, `deep`, its `base` and `bodies` (frame_land.bin's frame entry). `slope` and `hillside`: the points whose land a town's stated hillside is and that statement."""
    slope = None
    hillside = None
    trees = None
    beaches = ()

    def __init__(self, west, north, wide, deep, height, kind, face, water, base, bodies, storeys, storey, shell=False, cover=None, dug=None, spans=(), hill=None):
        self.cover, self.dug, self.spans, self.hill = cover, dug, tuple(spans), hill
        self.west, self.north, self.wide, self.deep = west, north, wide, deep
        self.height, self.kind, self.face, self.water, self.storey = height, kind, face, water, storey
        self.base, self.bodies, self.storeys, self.shell = base, bodies, storeys, shell

    def stands_at(self, x, y):
        row, column = math.floor((self.north + 0.5 - y) * PER), math.floor((x + 0.5 - self.west) * PER)
        if not (0 <= row < self.height.shape[0] and 0 <= column < self.height.shape[1]):
            return False, -math.inf
        return int(self.kind[row, column]) in (ROCK, SHELL), float(self.height[row, column])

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

    def course_points(self, west, north, shape):
        ids = [body["id"] for body in self.bodies if "course" in body]
        if not ids:
            return np.zeros(shape, bool)
        near = distance_to(np.isin(self.water, ids), STREAM_BANK) <= STREAM_BANK
        return on_lattice(near, self, west, north, shape)

    def floor_points(self, west, north, shape):
        return on_lattice(self.kind == ROOM, self, west, north, shape)

    def wet_middle(self, row):
        x0, y0, x1, y1 = lattice_rect(row)
        px, py = point_axes(self.west, self.north, self.wide, self.deep)
        near = np.ix_(np.abs(py - (y0 + y1) / 2.0) < 1.0 / PER, np.abs(px - (x0 + x1) / 2.0) < 1.0 / PER)
        return bool((self.water[near] > 0).any())

    def holds_water(self, rid):
        return any(rid in body["rooms"] for body in self.bodies)

    def course_rooms(self):
        return {rid for body in self.bodies if "course" in body for rid in body["rooms"]}

    def dug_points(self, west, north, shape):
        """Whether the land is dug under its own ground (a town's fosse: frame_earthworks.lay()) on another grid of the same lattice, as at_points()."""
        if self.dug is None:
            return np.zeros(shape, bool)
        return on_lattice(self.dug > 0.0, self, west, north, shape)

    def slope_points(self, west, north, shape):
        """Whether the land is the town's stated hillside on another grid of the same lattice, as at_points()."""
        if self.slope is None:
            return np.zeros(shape, bool)
        return on_lattice(self.slope, self, west, north, shape)


class ShellPlane:
    """A shell frame's shell rock (shell_plane()), one plane a storey the frame has rooms on: `planes` {storey: bool (deep * PER,
    wide * PER)}, row 0 the north, on the land's lattice (point_axes()), one window for every storey."""

    def __init__(self, west, north, wide, deep, planes):
        self.west, self.north, self.wide, self.deep, self.planes = west, north, wide, deep, planes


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


def needs_land(rows):
    return any(row_field(r, "sky") != UNDERGROUND for r in rows.values())


FACE_HOLD = 16.0
FACE_BACK = 0.75


def faces_of_frame(lines, rows):
    """{room: [(side, way, height)]} of the hand face lines `lines` (bake/side_plan/side_hand.py face_lines()) on a frame's `rows`."""
    out = {}
    for rid, side, way, by, _name in lines or ():
        if rid in rows:
            out.setdefault(rid, []).append((side, way, by))
    return out


def face_step(by, past):
    return np.maximum(by - np.maximum(past - FACE_HOLD, 0.0) * FACE_BACK, 0.0)


def lay_faces(faces, rows, rects, tops, kind, height, px, py):
    """FIX.798 call C: past each hand face line's side of a frame room (`faces`, faces_of_frame()) the open land stands the line's height over
    the room's floor (`up`) or under it (`down`), from the natural face line (bake/land/face_line.py toward(): the lip wanders, never on the cell
    line) out FACE_HOLD units, then eases back at FACE_BACK; a room's own points and water are never moved, and the land is only raised
    (up) or only let down (down). In place."""
    from bake.land import face_line
    from bake.shared import vocab
    letter_of = vocab.letters(4)
    gx, gy = np.meshgrid(px, py)
    for rid, lines in sorted(faces.items()):
        if rid not in rects:
            continue
        x0, y0, x1, y1 = rects[rid]
        faced = {side for side, _way, _by in lines}
        cell = grid.FINE * grid.UNIT
        for side, way, by in lines:
            letter = letter_of[side]
            run = (FACE_HOLD + by / FACE_BACK) / cell
            if side in ("north", "south"):
                along = (gx >= x0 - (run if "west" in faced else 0.0)) & (gx <= x1 + (run if "east" in faced else 0.0))
                out = (gy - y1) if side == "north" else (y0 - gy)
            else:
                along = (gy >= y0 - (run if "south" in faced else 0.0)) & (gy <= y1 + (run if "north" in faced else 0.0))
                out = (gx - x1) if side == "east" else (x0 - gx)
            lip = face_line.bounded(face_line.toward(gx * cell, gy * cell, letter), 0.0, face_line.WANDER)
            past = out * cell - lip
            strip = along & (past > 0.0) & (kind == OPEN)
            if not strip.any():
                continue
            step = face_step(by, past)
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
    return terrain in common.WATER_TERRAINS and row_field(row, "water") != POOL


def _touching_groups(rids, rows, hill=None):
    """[[rooms]] of `rids` joined where their rectangles touch at one level (storey * LEVEL_HEIGHT + floor), or along a side where their floors
    meet on the town's stated hillside (`hill`)."""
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
            rb = lattice_rect(rows[b])
            if (abs(level[a] - level[b]) < 1e-3 and touches(ra, rb)) or (frame_course.side_of(ra, rb) and frame_hill.meet(hill, a, b, {a: ra, b: rb}, level)):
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
    top = lambda rid: int(rows[rid][4]) * LEVEL_HEIGHT + float(rows[rid][5])  # noqa: E731
    return {rid for rid, r in rows.items() if row_field(r, "terrain") == UNDERWATER_TERRAIN and rid not in members
            and any(top(m) > top(rid) + 1e-3 and overlap(lattice_rect(rows[m]), lattice_rect(r)) for m in members)}


UNDERWATER_TERRAIN = "UNDERWATER"


def bodies_of(rows, hill=None):
    """[(sorted rooms, level, storey)] of a frame's water bodies: the rooms of water_members() at one level whose rectangles touch, and those that
    meet on the town's stated hillside (`hill`), at the level of the lowest."""
    out = []
    for m in _touching_groups(water_members(rows), rows, hill):
        low = min(m, key=lambda rid: int(rows[rid][4]) * LEVEL_HEIGHT + float(rows[rid][5])) if hill is not None and hill.rooms.intersection(m) else m[0]
        out.append((m, int(rows[low][4]) * LEVEL_HEIGHT + float(rows[low][5]), int(rows[low][4])))
    out.sort(key=lambda b: (b[1], b[0]))
    return out


CURRENT = re.compile(r"\b(?:(?:water|river|current|stream)\s+flows?|current\s+(?:begins?\s+to\s+)?(?:tugs?|pulls?|carries|sweeps?)\s+you)"
                     r"\s+(?:(?:to|towards?)\s+(?:the\s+)?)?(north|south|east|west)(?:wards?)?\b", re.I)
FLOW_AXIS = {"north": [0, -1], "south": [0, 1], "east": [1, 0], "west": [-1, 0]}


def body_current(members, facts):
    stated = {word.lower() for rid in members for word in CURRENT.findall((facts.get(rid) or {}).get("text") or "")}
    return FLOW_AXIS[stated.pop()] if len(stated) == 1 else None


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


def ground_layer(terrain):
    if terrain in fk.HARD_TERRAIN:
        return cover_codecs.LAYERS.index("rock")
    if terrain in ("FIELD", "FOREST", "BRUSH", "HILLS"):
        return cover_codecs.LAYERS.index("grass_short")
    if terrain in ("CITY", "ROAD"):
        return cover_codecs.LAYERS.index("gravel")
    return cover_codecs.LAYERS.index("worn_ground")


def make(rows, facts=None, world_kinds=None, fronts=None, shelled=None, mouths=(), faces=None, works=None, ways=(), town_courses=(), courses_beyond=(), hill=None, aloft=(), parted=()):
    if not needs_land(rows):
        return None
    facts, world_kinds = facts or {}, world_kinds or {}
    front_sides = (fronts or {}).get("sides") or {}
    order = sorted(rows, key=str)
    coast = (fronts or {}).get("coast")
    bodies = bodies_of(rows, hill)
    waters = {rid for m, _, _ in bodies for rid in m}
    beds = under_water(rows, waters)
    footing = [rid for rid in order if (row_field(rows[rid], "sky") != UNDERGROUND or rid in waters) and rid not in beds and rid not in aloft]
    under = [rid for rid in order if row_field(rows[rid], "sky") == UNDERGROUND and rid not in waters and rid not in beds]
    tops = {rid: int(rows[rid][4]) * LEVEL_HEIGHT + float(rows[rid][5]) for rid in order}
    spreads = {rid: spread_of(rows[rid]) for rid in order}
    rects = {rid: lattice_rect(rows[rid]) for rid in order}
    plan, dry_sides = frame_course.select(rows, rects, tops, facts, bodies, [body_kind(rows, m, world_kinds) for m, _, _ in bodies], footing, ways,
                                          set((works or {}).get("spans", ())), hill)
    footing = [rid for rid in footing if rid not in plan.shaded]
    bodies = [(m, plan.lowered.get(n, level), storey) for n, (m, level, storey) in enumerate(bodies) if not plan.rooms.union(plan.shaded).intersection(m)]
    body_of = {rid: n + 1 for n, (m, _, _) in enumerate(bodies) for rid in m}
    spreads.update({rid: tops[rid] + BANK_RISE for group in plan.groups if frame_course.high_banks(group, facts) for rid in group.water})
    if works:
        spreads.update(frame_earthworks.approach_levels(works, rects, tops, footing))
    described = []
    channel_levels = []
    for n, (members, level, storey) in enumerate(bodies):
        kind, by, opens = body_kind(rows, members, world_kinds)
        described.append({"id": n + 1, "level": round(level, 3), "storey": storey, "kind": kind, "kind_by": by, "rooms": members, "opens": opens})
        if kind == "river":
            current = body_current(members, facts)
            if current:
                described[-1]["current"] = current
        if kind != "sea":
            for rid in members:
                spreads[rid] = level + BANK_RISE
        if opens:
            channel_levels.append(level + (BANK_RISE if kind != "sea" else 0.0))
    front_rooms = sorted((rid for rid in front_sides if rid in rows and row_field(rows[rid], "sky") != UNDERGROUND and rid not in body_of), key=str)
    sea_level, sea_body = None, None
    if front_rooms:
        seas = [b for b in described if b["kind"] == "sea"]
        if seas:
            sea_body = min(seas, key=lambda b: (b["level"], b["id"]))
            sea_level = sea_body["level"]
            if all(is_deck_room(facts.get(rid)) for b in seas for rid in b["rooms"]):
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
    area_rects = list(rects.values())
    if hill is not None:
        area_rects.append(frame_hill.area_rect(hill))
    from bake.inputs import ring_course
    lines = [ring_course.chained(course) for course in town_courses]
    for pts in lines + [[p for s in segments for p in (s["a"], s["b"])] for segments in courses_beyond]:
        pts = ring_course.lattice_points(pts)
        if pts:
            area_rects.append((min(p[0] for p in pts), min(p[1] for p in pts), max(p[0] for p in pts), max(p[1] for p in pts)))
    west, north, wide, deep = window_of(area_rects, margin)
    shape = (deep * PER, wide * PER)
    px, py = point_axes(west, north, wide, deep)

    def mask(rid):
        x0, y0, x1, y1 = rects[rid]
        return np.ix_((py >= y0) & (py <= y1), (px >= x0) & (px <= x1))

    owner = np.full(shape, -1, np.int32)
    for rid in sorted(footing, key=lambda r: (-tops[r], str(r))):
        owner[mask(rid)] = order.index(rid)
    kind = np.full(shape, OPEN, np.uint8)
    water = np.zeros(shape, np.uint8)
    seed = np.full(shape, np.nan)
    height = np.full(shape, np.nan)
    held = owner >= 0
    for k, rid in enumerate(order):
        here = owner == k
        if not here.any() or frame_hill.held(hill, rid):
            continue
        seed[here] = spreads[rid]
    dikes = decks_over_dikes(footing, body_of, rects, facts, tops)
    for rid in dikes:
        seed[mask(rid)] = spreads[rid]
    for k, rid in enumerate(order):
        here = owner == k
        if not here.any():
            continue
        if rid in body_of:
            water[here], kind[here], height[here] = body_of[rid], WATER, min(tops[rid], described[body_of[rid] - 1]["level"]) - BED
        else:
            kind[here], height[here] = OPEN if rid in plan.rooms else ROOM, tops[rid]
    shell = [rid for rid in order if rid in (shelled or ())]
    source = owner.copy()
    for body in described:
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
    for rid in dikes:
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
    source = np.where(footprint | (held & np.isin(owner, [order.index(rid) for rid in footing if frame_hill.held(hill, rid)])), owner, source)
    land_storey = storey_plane(source, order, rows, min(int(r[4]) for r in rows.values()))
    gx, gy = np.meshgrid(px, py)
    by_sky = np.zeros(shape, bool)
    for rid in order:
        if row_field(rows[rid], "sky") != UNDERGROUND:
            x0, y0, x1, y1 = rects[rid]
            by_sky |= np.hypot(np.maximum(np.maximum(x0 - gx, gx - x1), 0.0), np.maximum(np.maximum(y0 - gy, gy - y1), 0.0)) <= BURIED_REACH
    for rid in under:
        m = np.zeros(shape, bool)
        m[mask(rid)] = True
        kind[m & ~held & (kind == OPEN) & ((land_storey <= int(rows[rid][4])) | ~by_sky)] = ROCK
    if shell:
        storey_of = np.array([int(rows[rid][4]) for rid in order], np.int64)
        by_storey = np.where(source >= 0, storey_of[np.clip(source, 0, None)], np.iinfo(np.int64).min)
        rock = np.zeros(shape, bool)
        for storey, plane in storey_rock(rows, rects, shell, order, px, py).items():
            rock |= plane & (by_storey == storey)
        kind[rock & ~held & (kind != WATER) & ~outside(rects, mouths, px, py)] = SHELL
    seed = np.where(np.isnan(seed), base, seed)
    spreads_of = np.array([0 if wall_top(rid, rows, facts, low) else SPREAD for rid in order] or [SPREAD], np.int32)
    reach = np.where(source >= 0, spreads_of[np.clip(source, 0, None)], SPREAD)
    grade = np.maximum(ring - reach, 0) / TERRACE
    fall = np.where(reach == 0, np.ceil(grade), grade) * LEVEL_HEIGHT
    dry = [order.index(rid) for rid in footing if rid not in body_of and rid not in plan.still]
    near = ring <= reach
    if shell:
        kind[~held & (kind == OPEN) & inside_rock(rows, order, source) & ~outside(rects, mouths, px, py)] = ROCK
    spreading = (ring >= 0) & (water == 0) & near
    spread = between_rooms(np.where(near, seed, base), spreading & ((kind == OPEN) | (kind == ROOM)), spreading & (kind == OPEN) & (ring > 0),
                           spreading & (kind == ROOM) & (ring == 0) & (reach > 0))
    level = past_the_rim(np.where(near, spread, seed), ring, reach, source)
    past = np.maximum(dry_ground(np.array([spreads[r] for r in order] or [base]), np.isin(source, dry) & (kind != WATER),
                                 source, level, near, base), level - fall)
    open_ = np.isnan(height)
    height = np.where(open_, np.where(near, spread, past) + surface_rank.offset("frame_land"), height)
    slope = frame_hill.lay(hill, order, tops, owner, OPEN, kind, water, height, px, py) if hill is not None else None
    for body in described:
        if body["kind"] != "sea":
            laid = (water == body["id"]) & (kind == WATER) & (owner < 0)
            bank(height, kind, water, body["id"], body["level"], laid)
    if sea_level is not None:
        decks = [order.index(rid) for rid in footing if rid not in body_of and is_deck_room(facts.get(rid))]
        lay_sea(described, front_rooms, fronts, sea_level, rows, rects, order, source, ring, px, py, kind, water, height, sea_body, decks, plan.rooms)
    grounds = lay_streams(coast, described, rects, source, order, px, py, kind, water, height) if coast else []
    frame_course.lay(plan, dry_sides, described, rows, rects, tops, facts, parted, frame_course.Field(order, owner, px, py, kind, water, height, OPEN, WATER, hill, slope))
    lay_decks(described, footing, body_of, rows, rects, facts, owner, order, water, height, plan.over)
    lay_bridge_dikes(footing, body_of, rows, rects, facts, owner, order, water, height, tops)
    beaches = frame_coast.beach_rooms(coast, rects)
    levels = {body["id"]: (body["level"], body["kind"] == "sea") for body in described}
    sands = [frame_coast.lay_beach(rects[rid], tops[rid] + surface_rank.offset("frame_land"), levels, px, py, (OPEN, WATER), kind, water, height) for rid in beaches]
    caves = np.any(list(storey_rock(rows, rects, shell, order, px, py).values()), axis=0) if town_courses and shell else np.zeros(shape, bool)
    filled = [grounded for grounded in (course_ground(course, rows, order, footing, rects, spreads, owner, water, kind, height, source, px, py, caves, ways)
                                        for course in town_courses) if grounded is not None]
    beyond = [banded for banded in (beyond_ground(segments, rows, order, footing, rects, spreads, owner, water, kind, height, source, px, py)
                                    for segments in courses_beyond) if banded is not None]
    dug = frame_earthworks.lay(works, rows, rects, tops, footing, ways, kind, height, water, px, py, (ROCK, SHELL)) if works else None
    lay_faces(faces or {}, rows, rects, tops, kind, height, px, py)
    fam = ground_faces(faces_of(height, water, source, order, facts, rows, described), kind, water, source, order, facts, rows)
    cliffs = np.zeros(shape, bool)
    for _, cliff in filled:
        cliffs |= cliff
    fam[cliffs & (fam > 0)] = 1 + fk.ROCK
    storeys = [min(int(r[4]) for r in rows.values()), max(int(r[4]) for r in rows.values())]
    beside = {rid: frame_course.bed_ground(rows, rects, group, footing) for group in plan.groups for rid in [*group.water, *group.decks]}
    built = {rid for group in plan.groups for rid in group.decks if (kind[owner == order.index(rid)] == ROOM).any()}
    layers = np.array([ground_layer((rid not in built and beside.get(rid)) or row_field(rows[rid], "terrain")) for rid in order] + [ground_layer("")], np.uint8)
    cover = layers[source]
    for here, terrain in grounds:
        cover[here] = ground_layer(terrain)
    for sand in sands:
        cover[sand] = cover_codecs.LAYERS.index("sand")
    for laid, _ in filled:
        cover_ground(cover, laid, px, py)
    if dug is not None:
        cover[dug > 0.0] = ground_layer("")
    cover[cliffs] = cover_codecs.LAYERS.index("rock")
    for banded in beyond:
        cover_ground(cover, banded, px, py)
    if slope is not None:
        cover_ground(cover, slope & (kind == OPEN), px, py)
    for rid, strip in gate_strips(town_courses, rows, rects, ways, px, py):
        cover[strip & (kind == OPEN)] = layers[order.index(rid)]
    land = Land(west, north, wide, deep, height.astype(np.float32), kind, fam, water, round(base, 3), described, storeys,
                storey_plane(source, order, rows, storeys[0]), bool(shell), cover, dug, [rid for rid in (works or {}).get("spans", ()) if rid in rects],
                cliffs if cliffs.any() else None)
    land.beaches = tuple(beaches)
    if slope is not None:
        land.slope, land.hillside = slope, hill.stated()
        land.storey[slope] = hill.storey
        land.trees = frame_hill.woodland(hill, land, px, py, OPEN)
    return land


def gate_openings(courses):
    from bake.inputs import gate_assembly, ring_course
    from bake.side_pieces import side_kits
    named = sorted({s["assembly"] for course in courses for s in ring_course.wall_segments(course) if s["assembly"]})
    if not named:
        return {}
    table = gate_assembly.read(side_kits.box)
    return {name: table[name].width for name in named}


def gate_strips(courses, rows, rects, ways, px, py):
    from bake.inputs import ring_course
    openings = gate_openings(courses)
    x, y = np.meshgrid(px, py)
    for rid, side in ways:
        name = ring_course.assembly_at(courses, rows[rid], side) if int(rows[rid][4]) == 0 else ""
        if not name:
            continue
        x0, y0, x1, y1 = rects[rid]
        upright = side in ("east", "west")
        past = {"north": y - y1, "south": y0 - y, "east": x - x1, "west": x0 - x}[side]
        across = y - (y0 + y1) / 2.0 if upright else x - (x0 + x1) / 2.0
        half = openings[name] / 2.0 / (grid.FINE * grid.UNIT)
        yield rid, (past > 0.0) & (past < 1.0 / PER) & (np.abs(across) <= half)


def course_ground(course, rows, order, footing, rects, spreads, owner, water, kind, height, source, px, py, caves, ways):
    """(levelled ground, cliff) of a town's own `course`: a closed one levels all it encloses at the town's level, an open one only the strip its
    wall stands on, on both its sides, at the level of the rooms beside it (what lies between its ends is no town ground: a beach, a pond, a quay)."""
    from bake.inputs import ring_course
    walls = ring_course.wall_segments(course)
    ground_rooms = [rid for rid in footing if int(rows[rid][4]) == 0]
    if ring_course.is_open(course):
        level_rects = {rid: rects[rid] for rid in ground_rooms}
        ground_rooms = sorted({rid for s in walls for rid in ring_course.beside(s, level_rects)}, key=str)
    if not ground_rooms:
        return None
    rep = order.index(sorted(ground_rooms, key=str)[0])
    level = ring_course.town_level([spreads[rid] for rid in ground_rooms]) + surface_rank.offset("frame_land")
    x, y = np.meshgrid(px, py)
    enclosed = np.zeros(np.shape(x), bool) if ring_course.is_open(course) else course_mask(ring_course.lattice_points(ring_course.chained(course)), x, y)
    laid = level_band(enclosed, *course_outer(walls, x, y, both=ring_course.is_open(course)), level, rep, owner, water, kind, height, source)
    beyond = [outside_box(rects[rid], side) for rid, side in ways if rid in ground_rooms and side in OUT_SIDES]
    lift = course_cliffs(course, [rects[rid] for rid in ground_rooms], beyond, x, y)
    buried = (kind == ROCK) & caves
    cliff = np.isfinite(lift) & ((level + lift > height) | buried) & (owner < 0) & (water == 0) & (kind != SHELL) & ((kind != ROCK) | buried)
    height[cliff] = np.maximum(height[cliff], level + lift[cliff])
    kind[cliff] = OPEN
    source[cliff] = rep
    return laid & ~cliff, cliff


def beyond_ground(segments, rows, order, footing, rects, spreads, owner, water, kind, height, source, px, py):
    from bake.inputs import ring_course
    level_rects = {rid: rects[rid] for rid in footing if int(rows[rid][4]) == 0}
    beside = sorted({rid for s in segments for rid in ring_course.beside(s, level_rects)}, key=str)
    if not beside:
        return None
    level = ring_course.town_level([spreads[rid] for rid in beside]) + surface_rank.offset("frame_land")
    x, y = np.meshgrid(px, py)
    band, bank, bank_t = course_outer(segments, x, y, both=True)
    return level_band(np.zeros(np.shape(x), bool), band, bank, bank_t, level, order.index(beside[0]), owner, water, kind, height, source)


def level_band(inside, wall_band, bank, bank_t, level, rep, owner, water, kind, height, source):
    free = (owner < 0) & (water == 0) & (kind != ROCK) & (kind != SHELL)
    mask = (inside | wall_band) & free
    bank_mask = bank & free & ~inside & ~wall_band
    t = bank_t[bank_mask]
    height[bank_mask] = (level * (1.0 - t) + height[bank_mask] * t).astype(height.dtype)
    height[mask] = level
    laid = mask | bank_mask
    kind[laid] = OPEN
    water[laid] = 0
    source[laid] = rep
    return laid


def course_cliffs(course, rooms, beyond, x, y):
    from bake.inputs import ring_course
    from bake.land import face_line
    cell = grid.FINE * grid.UNIT
    lift = np.full(np.shape(x), -np.inf)
    for seg in ring_course.cliff_segments(course):
        a, b = ring_course.lattice(seg["a"]), ring_course.lattice(seg["b"])
        nx, ny = ring_course.outward(seg["a"], seg["b"])
        upright = abs(nx) > 0.5
        letter = ("e" if nx > 0 else "w") if upright else ("n" if ny > 0 else "s")
        out = (x - a[0]) * nx + (y - a[1]) * ny
        run = y if upright else x
        lo, hi = sorted((a[1], b[1]) if upright else (a[0], b[0]))

        def spans(rect, a=a, nx=nx, ny=ny, upright=upright):
            x0, y0, x1, y1 = rect
            depth = max((px - a[0]) * nx + (py - a[1]) * ny for px, py in ((x0, y0), (x1, y1)))
            return (y0, y1, depth) if upright else (x0, x1, depth)

        before = [depth for r0, r1, depth in map(spans, rooms) if r0 < hi and r1 > lo and depth <= 0.0]
        foot = max(before) if before else 0.0
        lip = (face_line.WANDER + face_line.toward(x * cell, y * cell, letter)) / 2.0
        past = (out - foot) * cell - lip
        by = np.full(np.shape(x), seg["rise"])
        reach = [span for span in map(spans, [*rooms, *beyond]) if span[2] >= -1e-6]
        for sign, end, low, far in ((1.0, hi, "n" if upright else "e", float(run.max())), (-1.0, lo, "s" if upright else "w", float(run.min()))):
            stops = [far] + [r0 if sign > 0 else r1 for r0, r1, _depth in reach if (r1 > hi if sign > 0 else r0 < lo)]
            free = max(min((stop - end) * sign for stop in stops), 0.0) * cell
            wander = np.minimum((face_line.WANDER + face_line.toward(x * cell, y * cell, low)) / 2.0, free)
            gone = np.maximum((run - end) * sign * cell - wander, 0.0)
            sheer = max(seg["rise"] - FACE_BACK * (free - face_line.WANDER), 0.0)
            by = np.where((gone > 0.0) & (out * cell <= lip), -np.inf, by - gone * FACE_BACK - np.where(gone > 0.0, sheer, 0.0))
        rock = np.where(past > 0.0, by - np.maximum(past - FACE_HOLD, 0.0) * FACE_BACK, np.minimum(by, 0.0))
        lift = np.where(out > foot, np.maximum(lift, rock), lift)
    return lift


def course_outer(segments, x, y, both=False):
    from bake.inputs import ring_course
    wall_band = np.zeros(np.shape(x), bool)
    bank = np.zeros(np.shape(x), bool)
    bank_t = np.full(np.shape(x), np.inf)
    for seg in segments:
        a, b = ring_course.lattice(seg["a"]), ring_course.lattice(seg["b"])
        length = math.hypot(b[0] - a[0], b[1] - a[1])
        if length <= 1e-9:
            continue
        n = ring_course.outward(seg["a"], seg["b"])
        dx, dy = (b[0] - a[0]) / length, (b[1] - a[1]) / length
        u = (x - a[0]) * dx + (y - a[1]) * dy
        v = (x - a[0]) * n[0] + (y - a[1]) * n[1]
        v = np.abs(v) if both else v
        along = (u >= -COURSE_WALL_DEPTH - COURSE_BANK) & (u <= length + COURSE_WALL_DEPTH + COURSE_BANK)
        wall_band |= along & (v >= -1e-6) & (v <= COURSE_WALL_DEPTH)
        beyond = along & (v > COURSE_WALL_DEPTH) & (v <= COURSE_WALL_DEPTH + COURSE_BANK)
        bank |= beyond
        t = np.clip((v - COURSE_WALL_DEPTH) / COURSE_BANK, 0.0, 1.0)
        bank_t = np.where(beyond, np.minimum(bank_t, t), bank_t)
    return wall_band, bank, bank_t


def course_mask(poly, x, y):
    from bake.inputs import ring_course
    return ring_course.inside(poly, x, y)


def cover_ground(cover, mask, px, py):
    """Grass with rubble patches on the course's town ground: a stable patch by each cell's lattice position."""
    from bake.shared import cover_codecs as cc
    x, y = np.meshgrid(px, py)
    ix = np.round((x - px[0]) * grid.FINE).astype(np.int64)
    iy = np.round((y - py[-1]) * grid.FINE).astype(np.int64)
    grain = ((ix * 73856093) ^ (iy * 19349663)) & 0xFFFF
    grass = np.full(np.shape(cover), cc.LAYERS.index("grass_short"), np.uint8)
    grass[grain % 19 == 0] = cc.LAYERS.index("stony")
    grass[grain % 47 == 0] = cc.LAYERS.index("scree")
    cover[mask] = grass[mask]


def course(rect, way, px, py):
    """R5 of the instance study: the points of the course a body runs on by from its room's side `way` (CHANNEL_WAYS) to the land's edge,
    bool (py.size, px.size). The room's width, its two banks the natural face line laid from the room's two sides along the way
    (bake/land/face_line.py toward(): it wanders, never on the cell line; the user's rule, "no straight lines in nature"), taking their whole
    wander over COURSE_TAPER cells past the room so the course leaves the room's side where it lies. Before it ran a box the room's width,
    ruler-straight to the edge (Tharbad's Greyflood a 16-unit canal west and east)."""
    from bake.land import face_line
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
    course_of = {b["id"]: b["course"] for b in land.bodies if "course" in b}
    wet = [rid for rid, r in rows.items() if is_water(r)]
    for group in _touching_groups(wet, rows):
        ids = sorted({body_of[r] for r in group if r in body_of})
        if len({course_of.get(i, -i) for i in ids}) > 1:
            out["joined"].append(ids)
    px, py = point_axes(land.west, land.north, land.wide, land.deep)

    def points(rid):
        x0, y0, x1, y1 = lattice_rect(rows[rid])
        m = np.zeros(land.height.shape, bool)
        m[np.ix_((py >= y0) & (py <= y1), (px >= x0) & (px <= x1))] = True
        return m

    def middles(rid):
        x0, y0, x1, y1 = lattice_rect(rows[rid])
        m = np.zeros(land.height.shape, bool)
        m[np.ix_(np.abs(py - (y0 + y1) / 2.0) < 1.0 / PER, np.abs(px - (x0 + x1) / 2.0) < 1.0 / PER)] = True
        return m

    for rid in wet:
        if row_field(rows[rid], "sky") != "open":
            continue
        b = body_of.get(rid)
        if b is not None and np.all(land.water[middles(rid) if b in course_of else points(rid)] == b):
            continue
        stacked = any(o != rid and o in wet and row_field(rows[o], "sky") == "open" and abs(level(o) - level(rid)) > 1e-3
                      and overlap(lattice_rect(rows[o]), lattice_rect(rows[rid])) for o in rows)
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


def inside_rock(rows, order, source):
    surface = surface_storeys(rows, order)
    under = np.array([int(rows[rid][4]) not in surface for rid in order] or [True], bool)
    return (source < 0) | under[np.clip(source, 0, None)]


def shell_plane(rows, shelled, ways=(), land=None):
    """The ShellPlane of a frame the cave shell draws, None where no room of it is the shell's. One plane a storey the frame has rooms on,
    by that storey's rooms alone (FIX.974): a point is the shell's rock where it is nearer a shell room of the storey than any other room of
    the storey (shell_rock(), which on a surface storey or beside other rooms stops where the shell's mesh does), so a kept room of another storey never takes
    the shell's rock nor gives it; a storey with no shell room has a plane with none. One window for every storey: every room the shell's, the rooms' window and nothing past it (past the plane all is
    open in a shell frame), a cell more where it has a way out; kept rooms beside: SHELL_REACH cells past them, so the plane holds the whole
    surround. The outside cell of each of its ways out (`ways`, frame_ways_out()) is never the shell's on the way's storey: the surround
    lays the way's ground there (InstanceSurround.way_tiles()), the shell's mouth opens onto it."""
    order = sorted(rows, key=str)
    shell = [rid for rid in order if rid in (shelled or ())]
    if not shell:
        return None
    rects = {rid: lattice_rect(rows[rid]) for rid in order}
    margin = SHELL_REACH if len(shell) < len(order) else (1 if ways else 0)
    west, north, wide, deep = window_of(rects.values(), margin)
    px, py = point_axes(west, north, wide, deep)
    planes = {}
    for storey, plane in storey_rock(rows, rects, shell, order, px, py).items():
        here = [rid for rid in order if int(rows[rid][4]) == storey]
        planes[storey] = plane & ~outside(rects, [w for w in ways if w[0] in here], px, py)
        if land is not None and land.hill is not None and any(holds(land, rects[rid]) for rid in shell if rid in here):
            planes[storey] |= on_lattice(land.hill, land, west, north, plane.shape)
    return ShellPlane(west, north, wide, deep, planes)


def holds(land, rect):
    px, py = point_axes(land.west, land.north, land.wide, land.deep)
    x0, y0, x1, y1 = rect
    return bool(land.hill[np.ix_((py >= y0) & (py <= y1), (px >= x0) & (px <= x1))].any())


def on_lattice(mask, land, west, north, shape):
    rows = np.arange(shape[0]) + (land.north - north) * PER
    cols = np.arange(shape[1]) + (west - land.west) * PER
    held = ((rows >= 0) & (rows < mask.shape[0]))[:, None] & ((cols >= 0) & (cols < mask.shape[1]))[None, :]
    return held & mask[np.ix_(np.clip(rows, 0, mask.shape[0] - 1), np.clip(cols, 0, mask.shape[1] - 1))]


def storey_rock(rows, rects, shell, order, px, py):
    """{storey: the points the cave shell's rock owns on it} for each storey of `order`'s rooms: shell_rock() over that storey's rooms
    alone, so a room of another storey never owns nor cuts it (FIX.974). The one source of the shell's rock for the surround's plane
    (shell_plane()) and the land's kind SHELL (make(), by the storey of the room each point's land comes from)."""
    out = {}
    for storey in sorted({int(rows[rid][4]) for rid in order}):
        here = [rid for rid in order if int(rows[rid][4]) == storey]
        out[storey] = shell_rock(rows, rects, [rid for rid in shell if rid in here], here, px, py)
    return out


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


def ways_out(table):
    """{frame: [(room, side)]} of every frame of the edge table with a way out (frame_ways_out())."""
    if not table.get("edges"):
        return {}
    index = edge_index.edges_by_room(table)
    out = {}
    for fid, f in sorted((table.get("frames") or {}).items()):
        found = frame_ways_out(f["rooms"], edge_index.edges_of_rows(table, index, f["rooms"]))
        if found:
            out[fid] = found
    return out


def parted_waters(table):
    frame_of = {rid: fid for fid, frame in (table.get("frames") or {}).items() for rid, row in frame["rooms"].items() if is_water(row)}
    out = defaultdict(list)
    for edge in table.get("edges") or ():
        a, b = edge.get("a"), edge.get("b")
        if a in frame_of and frame_of[a] == frame_of.get(b) and edge.get("kind") == "closed" and edge.get("kind_by") == "no exit":
            out[frame_of[a]].append(tuple(sorted((a, b))))
    return {fid: tuple(sorted(set(pairs))) for fid, pairs in out.items()}


def storey_plane(source, order, rows, lowest):
    """The storey each point's land stands for: the storey of the room it took its height from (`source`: the lowest room over it, the room
    whose floor it spreads or terraces down from, the body's room its channel or sea runs from), the frame's lowest where none."""
    of = np.array([int(rows[rid][4]) for rid in order] or [lowest], np.int8)
    return np.where(source >= 0, of[np.clip(source, 0, None)], lowest).astype(np.int8)


WALL_TOP_WORDS = re.compile(r"\b(?:ramparts?|battlements?|parapets?|wall[- ]?walks?|walls?)\b", re.I)
WALL_BESIDE_WORDS = re.compile(r"\b(?:below|beneath|under|beside|by|near|inside|outside|behind|before|along|against|through|past|in|"
                               r"foot|gate|gates|breach|opening)\b[^,]*\b(?:ramparts?|battlements?|parapets?|walls?)\b"
                               r"|\bwalls?\s+(?:street|road|lane|way)\b", re.I)
WALL_TOP_HAND = {
    "109493": False,
    "109506": False,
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


def beside(values, fill):
    pad = np.pad(values, 1, constant_values=fill)
    return [pad[:-2, 1:-1], pad[2:, 1:-1], pad[1:-1, :-2], pad[1:-1, 2:]]


def between_rooms(levels, ground, open_, floors):
    step = LEVEL_HEIGHT / TERRACE
    under, over = np.where(floors, levels, -np.inf), np.where(floors, levels, np.inf)
    while True:
        up = np.where(ground, np.maximum(under, np.maximum.reduce(beside(under, -np.inf)) - step), under)
        down = np.where(ground, np.minimum(over, np.minimum.reduce(beside(over, np.inf)) + step), over)
        if np.array_equal(up, under) and np.array_equal(down, over):
            break
        under, over = up, down
    ramp = np.minimum(under, over)
    levels = np.where(open_ & np.isfinite(ramp), np.maximum(levels, ramp), levels)
    while True:
        rise = np.minimum.reduce(beside(np.where(ground, levels, np.inf), np.inf)) + step
        high = open_ & (rise < levels - 1e-6)
        if not high.any():
            return levels
        levels[high] = rise[high]


def past_the_rim(levels, ring, reach, source):
    levels = levels.copy()
    for k in range(1, int(ring.max()) + 1):
        here = (ring == k) & (ring > reach)
        if not here.any():
            continue
        inner = [np.where((r == k - 1) & (s == source), v, -np.inf) for v, r, s in zip(beside(levels, np.inf), beside(ring, -9), beside(source, -9), strict=True)]
        rim = np.maximum.reduce(inner)
        out = here & np.isfinite(rim)
        levels[out] = rim[out]
    return levels


def dry_ground(levels, dry, source, seed, spread, base):
    ground = np.full(source.shape, np.nan)
    ground[dry] = np.clip(levels[source[dry]], base, max(base, 0.0))
    if not dry.any():
        return np.full(source.shape, base)
    while np.isnan(ground).any():
        pad = np.pad(ground, 1, constant_values=np.nan)
        ground = np.where(np.isnan(ground), np.fmin.reduce([pad[:-2, 1:-1], pad[2:, 1:-1], pad[1:-1, :-2], pad[1:-1, 2:]]), ground)
    ground = np.where(spread, np.minimum(ground, np.maximum(seed, base)), ground)
    step = LEVEL_HEIGHT / TERRACE
    while True:
        pad = np.pad(ground, 1, constant_values=np.inf)
        sides = [pad[:-2, 1:-1], pad[2:, 1:-1], pad[1:-1, :-2], pad[1:-1, 2:]]
        corners = [pad[:-2, :-2], pad[:-2, 2:], pad[2:, :-2], pad[2:, 2:]]
        lower = np.minimum(np.minimum.reduce(sides) + step, np.minimum.reduce(corners) + step * math.sqrt(2.0))
        lower = np.minimum(lower, ground)
        if np.array_equal(lower, ground):
            return ground
        ground = lower


def spread_of(row):
    """The level a room's floor spreads past its rectangle at: its floor, but a roofed room's floor sunk under its storey (a cellar, a
    sunken hall) stays inside its walls and spreads at its storey's level, so the land round a building is not dug down to it."""
    storey, floor = int(row[4]) * LEVEL_HEIGHT, float(row[5])
    return storey if row_field(row, "sky") == "roofed" and floor < 0.0 else storey + floor


HAND_FRONTS = {
    "space:the-coastal-path": {"1802": ["south"]},
}


def lay_sea(described, front_rooms, fronts, level, rows, rects, order, source, ring, px, py, kind, water, height, joins=None, decks=(), shaped=()):
    """The frame's sea (module text): where the world's sea mask holds the frame's points (`fronts` "sea_at", the frame on its map cells), every
    open point and every deck's (`decks`, indexes into `order`) the mask holds that is joined to the open sea (the land's edge, a front's
    side; a yard the rooms close round stays land) is the sea's; with no mask, from each front right at its sea side
    across the room's width through the rooms' spread, and on over the open points past the spread where the nearest room (`source`) is a
    front lying beyond one of its sea sides, and under a front's deck. A body of the sea's kind at `level`, appended to `described`; where the
    frame has rooms of the sea (`joins`, their body) the sea is that body. A stated coast's sea is coast_sea()'s, no mask nor spread. Its
    shore is a bank (bank()). Water still to be shaped (`shaped`, frame_course.py) keeps its rooms and a point of bank round them."""
    gx, gy = np.meshgrid(px, py)
    held = (ring <= 1) & np.isin(source, [order.index(rid) for rid in shaped])
    open_ = (kind == OPEN) & ~held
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
    coast = fronts.get("coast")
    if coast:
        reach = beyond = coast_sea(coast, described, joins, front_rooms, fronts, rows, rects, order, decks, open_, deck, px, py, shaped)
    elif sea_at is not None:
        reach = (open_ | deck) & sea_at(gx, gy)
        edge = np.zeros(kind.shape, bool)
        edge[[0, -1], :] = edge[:, [0, -1]] = True
        beyond = reach & (edge | seed)
    else:
        reach = open_ & (ring > SPREAD) & wedge
        beyond = seed
    while True:
        pad = np.pad(beyond, 1)
        grown = beyond | (reach & (pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]))
        if np.array_equal(grown, beyond):
            break
        beyond = grown
    if sea_at is None and not coast and beyond.any():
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
    before = height.copy()
    bank(height, kind, water, n, level, beyond)
    if coast:
        finish_coast(coast, described, n, before, ring == 0, gx, gy, kind, water, height)


def coast_sea(coast, described, joins, front_rooms, fronts, rows, rects, order, decks, open_, deck, px, py, shaped=()):
    """The sea's points of a stated coast (frame_coast.sea_reach()): the rooms of the lowest storey keep their shore, the sea's own rooms and
    the decks stand in it, and water still to be shaped (`shaped`) keeps a pond's shore."""
    storey = min(int(rows[rid][4]) for rid in front_rooms)
    wet = {rid for body in described for rid in body["rooms"]} | set(shaped)
    still = [rid for body in described if body is not joins for rid in body["rooms"]] + sorted(shaped, key=str)
    over = {order[k] for k in decks}
    dry = [rid for rid in order if int(rows[rid][4]) == storey and rid not in wet and rid not in over]
    return frame_coast.sea_reach(coast, rects, {rid: fronts["sides"][rid] for rid in front_rooms}, dry, still, open_, deck, px, py)


def finish_coast(coast, described, n, before, rooms, gx, gy, kind, water, height):
    """What a stated coast has beside its sea `n`, in place: its cliffs keep the land's height and the bed's depth up to the shore, a pond's
    half of the strip between it and the sea stands over the pond (WEIR), and its rocks rise from the bed."""
    level = described[n - 1]["level"]
    steep = frame_coast.within(coast.get("cliffs", ()), *frame_coast.wander(gx, gy)) & (kind != ROOM)
    height[steep] = before[steep]
    seaward = distance_to(water == n, BANK)
    for body in described:
        if body["kind"] != "sea" and body["rooms"]:
            pond = distance_to(water == body["id"], BANK)
            crest = (kind == OPEN) & np.isfinite(pond) & np.isfinite(seaward) & (pond <= seaward)
            height[crest] = np.maximum(height[crest], body["level"] + WEIR)
    frame_coast.raise_rocks(coast, water == n, level, BED, gx, gy, rooms, kind, water, height)


def lay_streams(coast, described, rects, source, order, px, py, kind, water, height):
    """A stated coast's streams, each a river of its own on the land the sea left and under the rooms it is stated to run
    `under`. Returns [(points, terrain)]: the ground the hand states round them."""
    gx, gy = np.meshgrid(px, py)
    grounds = []
    for row in coast.get("streams", ()):
        level = float(row["level"])
        spanned = np.isin(source, [order.index(rid) for rid in frame_coast.rooms_over(row, rects)])
        here = frame_coast.stream_points(row, gx, gy) & (water == 0) & ((kind == OPEN) | (kind == ROOM) & spanned)
        n = len(described) + 1
        described.append({"id": n, "level": level, "storey": min(int(math.floor(level / LEVEL_HEIGHT)) + 1, 0), "kind": "river", "kind_by": "hand",
                          "rooms": [], "opens": "", "current": FLOW_AXIS[row["current"]]})
        water[here], height[here] = n, level - BED
        kind[here & (kind == OPEN)] = WATER
        bank(height, kind, water, n, level, here)
        if row.get("wood"):
            grounds.append((frame_coast.within([{"line": row["wood"]}], gx, gy) & (kind == OPEN), "FOREST"))
    return grounds


def lay_decks(described, footing, body_of, rows, rects, facts, owner, order, water, height, bridges=frozenset()):
    for rid in footing:
        spans = rid in bridges and not (water[owner == order.index(rid)] > 0).any()
        if rid in body_of or not (spans or is_deck_room(facts.get(rid))):
            continue
        a = rects[rid]
        touching = [body_of[w] for w in sorted(body_of, key=str) if described[body_of[w] - 1]["kind"] != "sea" and touches(a, rects[w])]
        if not touching:
            continue
        body = described[touching[0] - 1]
        here = (owner == order.index(rid)) & (water == 0)
        if body["level"] > int(rows[rid][4]) * LEVEL_HEIGHT + float(rows[rid][5]) - DECK_OVER_LEAST or not here.any():
            continue
        water[here], height[here] = body["id"], body["level"] - BED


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
        height[here] = min(tops[u] for u in below) + surface_rank.offset("frame_land")
        done.append(rid)
    return done


def decks_over_dikes(footing, body_of, rects, facts, tops):
    name = lambda rid: str((facts.get(rid) or {}).get("name") or "")
    out = {}
    for rid in footing:
        if rid in body_of or not crossing_words.on_a_bridge(name(rid)):
            continue
        below = [u for u in footing if u not in body_of and crossing_words.under_a_bridge(name(u)) and touches(rects[rid], rects[u])
                 and tops[u] <= tops[rid] - DECK_OVER_LEAST]
        if below:
            out[rid] = below
    return out


DECK_OVER_LEAST = 0.3


def touches(a, b):
    """Whether two rectangles (x0, y0, x1, y1) meet or overlap."""
    return grid.rects_meet(grid.sized(a), grid.sized(b))


def overlap(a, b):
    """Whether two rectangles (x0, y0, x1, y1) share area."""
    return grid.rects_overlap(grid.sized(a), grid.sized(b))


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
    that face out of the frame (no room across, or one of another frame); with the world's sea mask only those
    whose front's cell or one of SEA_LOOK cells beyond it on the map (`facts` x, y) touches the sea ("world"), and where most of the frame's rooms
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
    step = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
    kept = {}
    for rid, sides in found.items():
        fact = facts.get(rid)
        if fact is None:
            continue
        x, y = int(fact["x"]), int(fact["y"])
        for side in sides:
            dx, dy = step[side]
            if any(sea_cells.touches_sea(mask, box, per, x + dx * k, y + dy * k) for k in range(SEA_LOOK + 1)):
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
    from bake.shared import world_io
    world = world_io.as_folder(folder)
    if not (world.exists(sea_cells.MASK_FILE) and world.exists(world_io.META)):
        return None
    meta = world.meta
    spec = meta.get("classes") or {}
    box = meta.get("box") or {}
    if not spec or not box:
        return None
    return sea_cells.read_sea_mask(folder, spec), box, sea_cells.mask_texels_per_cell(meta)


def room_reader(order, facts, rows):
    """A function of a room's index in `order` (-1: none, None) giving its face_kinds.Room, each read once."""
    rooms = {}

    def room(k):
        if k < 0:
            return None
        if k not in rooms:
            rid = order[k]
            f = facts.get(rid) or {}
            rooms[k] = fk.Room(rid, f.get("terrain") or row_field(rows[rid], "terrain"), f.get("text") or "", bool(f.get("undrawn")), False, {},
                               f.get("region") or "", f.get("name") or "")
        return rooms[k]
    return room


def ground_faces(fam, kind, water, source, order, facts, rows):
    """`fam` with the family a face cut there would have (fk.edge_kind() of the point's source room alone, no drop, no water) on every dry
    open point that has no face yet: the game cuts the land under a drawn room or plot (FrameLand.make()) and that face is the point's
    own land's. A point with a face, a room, rock, water or shell keeps what it has."""
    out = fam.copy()
    bare = (fam == 0) & (kind == OPEN) & (water == 0)
    if not bare.any():
        return out
    room = room_reader(order, facts, rows)
    for k in np.unique(source[bare]).tolist():
        out[bare & (source == k)] = 1 + fk.edge_kind(room(k), None, None)[0]
    return out


def drop_points(height):
    """The points that stand FACE_DROP or more above a neighbour: where a drop is (the points faces_of() tags by their own drop)."""
    out = np.zeros(height.shape, bool)
    across, down = height[:, :-1] - height[:, 1:], height[:-1, :] - height[1:, :]
    out[:, :-1] |= across >= FACE_DROP
    out[:, 1:] |= -across >= FACE_DROP
    out[:-1, :] |= down >= FACE_DROP
    out[1:, :] |= -down >= FACE_DROP
    return out


def faces_of(height, water, source, order, facts, rows, bodies):
    """face u8 of each point: 1 + face_kinds family of the largest drop of FACE_DROP or more to a neighbour, 0 none."""
    shape = height.shape
    out = np.zeros(shape, np.uint8)
    most = np.zeros(shape)
    kind_of = {b["id"]: b["kind"] for b in bodies}
    cache = {}
    room = room_reader(order, facts, rows)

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
    """`facts` with each room the client draws as a deck over water marked `deck_front` (water.json `deck_fronts` in `folder`: settle_input.py's,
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
    that holds the room (REACH_KIND), the sea where the room's cell touches the sea mask.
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
            if sea_cells.touches_sea(sea, box, per, int(room["x"]), int(room["y"])):
                out[rid] = "sea"
    return out


def wanted_rooms(table):
    """The world rooms the frames' rooms of water open on (the rows' `opens`)."""
    return {str(row_field(r, "opens")).split(":", 1)[-1] for f in (table.get("frames") or {}).values() for r in f["rooms"].values()
            if row_field(r, "opens")}


NO_SHELL = {"rooms": frozenset(), "frames": frozenset()}


def shell_of_record(record):
    """The cave shell's record (bake/cave_shell/shell_members.py: {"rooms", "frames", "isles"}) as the sets shelled() asks: the rooms the shell
    stands round (isles) are its too, as it draws their floor."""
    return {"rooms": frozenset(str(rid) for rid in record["rooms"]) | frozenset(str(rid) for rid in record.get("isles", ())),
            "frames": frozenset(str(fid) for fid in record["frames"])}


def shelled(fid, rows, shell):
    """The rooms of frame `fid` the cave shell draws: a frame of the shell's waves, each room the shell's record names (`shell`, shell_of_record())."""
    if fid not in shell["frames"]:
        return set()
    return {rid for rid in rows if str(rid) in shell["rooms"]}


def make_all(table, facts=None, world_kind=None, folder=None, shells=None, lines=None, memo=None, ways=None, shell=None, works=None, courses=None, coasts=None, hills=None):
    """{frame id: Land} of every frame of the edge table that gets a land; `folder` the bake's world whose sea mask keeps a sea front (sea_fronts()).
    With `shells` (a dict), fills it with {frame id: ShellPlane} of the cave shell's frames (shell_plane()). `lines`: the hand face lines
    (bake/side_plan/side_hand.py face_lines()). `memo`: a bake.side_pieces.side_keys.Memo: each frame's make() from the piece store where its arguments (its rows,
    its rooms' facts, the world kinds its rows open on, its sea fronts, shell, mouths and faces) are the same. `ways`: ways_out(table), made
    here when None. `shell`: the cave shell's record (shell_of_record()), none when no frame has a shell. `works`: {frame: its
    earthworks} (earthworks_spec.on_map()). `courses`: {space: its ring courses}. `coasts`: {frame: its coast} (frame_coast.read()): such a frame reads no sea mask.
    `hills`: {frame: its Hillside} (hillside_spec.on_map())."""
    from bake.inputs import ring_course
    out, works, coasts, hills = {}, works or {}, coasts or {}, hills or {}
    courses = courses or {}
    ends = sea_ends(table)
    shell = shell or NO_SHELL
    waves = shell["frames"]
    ways = ways_out(table) if ways is None else ways
    facts, world_kind = facts or {}, world_kind or {}
    frames = sorted(fid for fid, frame in (table.get("frames") or {}).items() if not frame.get("vessel"))
    args = {}
    walked = split_way.walked_roofs()
    parted = parted_waters(table)

    def fronts_of(fid, rows):
        coast = coasts.get(fid)
        fronts = sea_fronts(table, fid, facts, None if coast else folder, ends)
        return frame_coast.with_fronts(coast, fronts) if coast else fronts

    def inputs(fid):
        if fid in args:
            return args[fid]
        rows = table["frames"][fid]["rooms"]
        shell_here = shelled(fid, rows, shell)
        mouths_here = ways.get(fid, ()) if fid in waves else ()
        faces = faces_of_frame(lines, rows)
        args[fid] = (rows, facts, world_kind, fronts_of(fid, rows) if needs_land(rows) else None, shell_here, mouths_here, faces, works.get(fid), ways.get(fid, ()), courses.get(fid) or (),
                     [found for _, own in sorted(courses.items()) for course in own if (found := ring_course.segments_beyond(course, fid))], hills.get(fid), tuple(sorted(walked.intersection(rows))), parted.get(fid, ()))
        return args[fid]

    def one(fid):
        values = inputs(fid)
        rows, shell = values[0], values[4]
        land = make(*values)
        return land, (shell_plane(rows, shell, ways.get(fid, ()), land) if shells is not None and shell else None)
    if memo is not None:
        from bake.side_pieces import side_keys

        def view(fid):
            rows, _, _, fronts, shell, mouths_here, faces, stated, _, own_courses, beyond, hill, aloft, apart = inputs(fid)
            opens = {str(row_field(r, "opens")).split(":", 1)[-1] for r in rows.values() if row_field(r, "opens")}
            return side_keys.canon({"rows": rows, "facts": {rid: facts.get(rid) for rid in sorted(rows)}, "kinds": {r: world_kind.get(r) for r in sorted(opens)},
                                    "fronts": fronts, "shell": shell, "mouths": mouths_here, "faces": faces, "works": stated, "plane": shells is not None,
                                    "ways": ways.get(fid, ()), "courses": own_courses, "beyond": beyond, "openings": gate_openings(own_courses), **({"hillside": hill.stated()} if hill is not None else {}), **({"aloft": aloft} if aloft else {}), **({"parted": apart} if apart else {})})
        made = memo.by_view("frame_land", frames, lambda fids: {fid: one(fid) for fid in fids}, view=view)
    else:
        made = {fid: one(fid) for fid in frames}
    for fid in frames:
        land, plane = made[fid]
        if land is not None:
            out[fid] = land
        if plane is not None:
            shells[fid] = plane
    return out


def dike_faults(works, lands, table, facts):
    """What is wrong with the towns' stated dikes (`works`, earthworks_spec.on_map()) in their made `lands`, a line each naming the town and the
    place: a town with no dug land, a bridge of another frame, a stretch or a bridge's middle left whole (frame_earthworks.breaks())."""
    out = []
    if not works:
        return out
    ways = ways_out(dict(table, frames={fid: f for fid, f in (table.get("frames") or {}).items() if fid in works}))
    for fid, stated in sorted(works.items()):
        land, rows = lands.get(fid), ((table.get("frames") or {}).get(fid) or {}).get("rooms") or {}
        if land is None or land.dug is None:
            out.append("%s: its dike is not dug in its land" % fid)
            continue
        away = [rid for rid in stated.get("spans", ()) if rid not in rows]
        if away:
            out.append("%s: its dike's bridge %s is no room of the town" % (fid, ", ".join(away)))
            continue
        rects = {rid: lattice_rect(row) for rid, row in rows.items()}
        for (x, y), units in frame_earthworks.breaks(stated, land.dug, rects, ways.get(fid, ()), *point_axes(land.west, land.north, land.wide, land.deep)):
            near = min(sorted(rects), key=lambda rid: float(frame_earthworks.box_distance(rects[rid], x + 0.5, y + 0.5)))
            out.append("%s: its dike is whole ground for %d units from cell (%s, %s), by %s %s" % (
                fid, units, x, y, near, (facts.get(near) or {}).get("name") or ""))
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
        if land.trees:
            frames[fid]["trees"] = land.trees
        if land.cover is not None:
            frames[fid]["cover_offset"] = at + len(blob)
            blob += land.cover.tobytes()
        if land.slope is not None:
            frames[fid]["slope_offset"] = at + len(blob)
            blob += land.slope.astype(np.uint8).tobytes()
        if land.shell:
            frames[fid]["shell"] = True
        if land.spans:
            frames[fid]["spans"] = list(land.spans)
        if land.beaches:
            frames[fid]["beaches"] = list(land.beaches)
        blobs.append(blob)
        at += len(blob)
    planes = {}
    for fid in sorted(shells or {}):
        plane = shells[fid]
        storeys = {}
        for storey in sorted(plane.planes):
            bits = np.packbits(plane.planes[storey].astype(bool).ravel()).tobytes()
            storeys[str(storey)] = at
            blobs.append(bits)
            at += len(bits)
        planes[fid] = {"west": plane.west, "north": plane.north, "wide": plane.wide, "deep": plane.deep, "count": plane.wide * PER * plane.deep * PER,
                       "storeys": storeys}
    head = json.dumps({"schema": SCHEMA, "what": "each local frame's own land and water (bake/side_pieces/frame_land.py, FEAT.231)", "per": PER,
                       "ways_out": {fid: [list(w) for w in found] for fid, found in sorted((ways or {}).items())},
                       "level_height": LEVEL_HEIGHT, "face_drop": FACE_DROP, "bed": BED, "kinds": list(KINDS), "families": list(fk.KINDS),
                       "record": "a frame's points (wide*per columns, deep*per rows, row 0 the north) from offset, planes: height i16 (/100, the frame's "
                                 "units: storey*level_height + floor), kind u8 (kinds), face u8 (0 a point of no stated land: a room, rock, water or shell point; else 1 + families index, the face a drop or a cut there has), water u8 (0 dry, "
                                 "else a body's id), storey i8 (the storey of the room the point took its height from, the lowest where none); "
                                 "little endian. Optional cover_offset points at cover_codecs layer u8 per point", "frames": frames, "shell_reach": SHELL_REACH, "shells": planes,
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
    head, body = frame_land_file.split(data)
    if head.get("schema") != SCHEMA:
        raise ValueError("frame_land.bin schema %s, this reader's %d: bake it again" % (head.get("schema"), SCHEMA))
    lands = {}
    for fid, f in head["frames"].items():
        count, at = int(f["count"]), int(f["offset"])
        shape = (int(f["deep"]) * PER, int(f["wide"]) * PER)
        h = np.frombuffer(body, "<i2", count, at).reshape(shape).astype(np.float32) / 100.0
        at += 2 * count
        planes = [np.frombuffer(body, np.uint8, count, at + k * count).reshape(shape) for k in range(3)]
        storey = np.frombuffer(body, np.int8, count, at + 3 * count).reshape(shape)
        cover = np.frombuffer(body, np.uint8, count, f["cover_offset"]).reshape(shape) if "cover_offset" in f else None
        lands[fid] = Land(f["west"], f["north"], f["wide"], f["deep"], h, planes[0], planes[1], planes[2], f["base"], f["bodies"], f["storeys"],
                          storey, bool(f.get("shell", False)), cover, None, f.get("spans", ()))
        lands[fid].trees, lands[fid].beaches = f.get("trees"), tuple(f.get("beaches", ()))
        if "slope_offset" in f:
            lands[fid].slope = np.frombuffer(body, np.uint8, count, f["slope_offset"]).reshape(shape).astype(bool)
    if shells is not None:
        for fid, f in (head.get("shells") or {}).items():
            count, shape = int(f["count"]), (int(f["deep"]) * PER, int(f["wide"]) * PER)
            shells[fid] = ShellPlane(f["west"], f["north"], f["wide"], f["deep"], {
                int(storey): np.unpackbits(np.frombuffer(body, np.uint8, (count + 7) // 8, int(at)))[:count].reshape(shape).astype(bool)
                for storey, at in f["storeys"].items()})
    return head, lands


def run(table, facts, folder=None, world_rooms=None, out=None, overlays_dir=None, memo=None, shell=None, courses=None, works=None, hills=None):
    """The side pass's call (side_frames.lay(), before the frames' sides): every frame's Land on the map's `facts`, the world water's kinds read
    from `folder` (world_kinds(), none when None); `works` the towns' earthworks (earthworks_spec.on_map()), `hills` their hillsides (hillside_spec.on_map()); with `out` (a folder) writes frame_land.bin there. Returns {frame id: Land}."""
    facts = with_decks(facts, folder)
    kinds = world_kinds(folder, world_rooms or {}, wanted_rooms(table)) if folder else {}
    from bake.side_plan import side_hand
    from bake.shared import hand_layer_files
    from bake.inputs import ring_course
    if courses is None:
        courses = ring_course.read(overlays_dir or hand_layer_files.OVERLAYS)
    shells, ways = {}, ways_out(table)
    lands = make_all(table, facts, kinds, folder, shells, side_hand.face_lines(overlays_dir or hand_layer_files.OVERLAYS)[0], memo, ways,
                     shell_of_record(shell) if shell is not None else None, works=works, courses=courses,
                     coasts=frame_coast.read(overlays_dir or hand_layer_files.OVERLAYS), hills=hills)
    if out:
        with open(os.path.join(out, "frame_land.bin"), "wb") as handle:
            handle.write(encode(lands, shells, ways))
    return lands


def census(lands):
    lines = ["frame land: %d frames" % len(lands)]
    for fid, land in sorted(lands.items()):
        faces = int(drop_points(land.height).sum())
        lines.append("  %s: %dx%d cells, storeys %s, base %.2f, %d drop points, bodies %s" % (
            fid, land.wide, land.deep, land.storeys, land.base, faces, ", ".join("%s %s(%s)" % (b["kind"], b["level"], b["kind_by"]) for b in land.bodies) or "none"))
    return "\n".join(lines)


def main(argv=None):
    import argparse
    from bake.coarse_plan import plan_world as pw
    from bake.land import landform_field
    here = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    wd = os.path.join(here, "data", "world")
    parser = argparse.ArgumentParser(description="each local frame's land and water: a census (and with --out, frame_land.bin)")
    parser.add_argument("--map", required=True)
    parser.add_argument("--world", default=wd)
    parser.add_argument("--edges", default=None)
    parser.add_argument("--overlays", default=os.path.join(here, "data", "overlays"))
    parser.add_argument("--out", default=None, help="a folder to write frame_land.bin into")
    args = parser.parse_args(argv)
    table = pw.read_edges(args.edges or os.path.join(args.world, "edges.json.gz"))
    from bake.inputs import earthworks_spec, hillside_spec
    from bake.side_pieces import side_kits
    side_kits.use(table)
    ids = {rid for f in (table.get("frames") or {}).values() for rid in f["rooms"]}
    wanted = wanted_rooms(table)
    base = pw.load_world(args.map, {rid: 0.0 for rid in ids | wanted}, args.overlays, None, *landform_field.hill_and_dry(args.world))
    print(census(run(table, base["rooms"], args.world, base["rooms"], args.out, args.overlays, works=earthworks_spec.on_map(args.map, args.overlays),
                     hills=hillside_spec.on_map(args.map, args.overlays))))
    return 0


if __name__ == "__main__":
    sys.exit(main())
