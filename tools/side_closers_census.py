#!/usr/bin/env python3
# ticket: FIX.530
"""The side closers census (block B5, 2026-11-28; FIX.530, MAPEDIT.1250, 1254, 1247): inside towns, houses and other local spaces a room's side
with no exit is sometimes drawn as NOTHING, open into the dark void, the floor cut short. For every drawn room of every local frame (an instance,
a miniature's frame, a legend's home, a hidden place: the edge table's `frames`) and every room the world's frame draws off its MMapper cell (a
miniature realised into the world, a hand's rectangle: the table's `world`), and for every side of it with no exit, it answers "what closes it"
from the baked files and the rules the game draws by. Read-only; it changes nothing.

What the game draws on a side with no exit (RoomSides.build_side(), SidePieces.of(), drawn_by_bake()): the bake's pieces (side_pieces.bin,
SideDraw) where the edge has pieces or the header lists it (`land`, `interface`, `held`); a cave shell's rock (cave_shell.bin's rooms,
RoomBuild.in_shell()); a city's own builders (the header's `city`, SidePieces.city_draws()); the step face to a higher floor beside it
(RoomFaces). Nothing else: a side the header marks `held` ("another drawer shows it": a model, a twin's pieces on the same line, a miniature) is
marked drawn with no pieces of its own, and where the other drawer does not stand there, nothing is drawn. So the census does not trust a
listing: it looks for what stands on the side's line, in the room's own frame and storey, at the room's floor, shown with the body in the room
(a building model's kit wall, `inside_only`, only in its rooms). The stage holds a side by the same rule (bake/side_pieces/closer_band.py on_line(),
holder_stands(): side_pieces.run(), side_frames.lay_storey(), T0), so the census reads its functions:

  pieces        pieces of the side's own edge that close it (the CLOSES bit) on its line, covering COVER_MOST of its length or more;
  twin          a `twin` hold: its twin's pieces on the line at the room's floor, shown with the body in the room (inside_only, and its rooms
                drawn with the body: a cellar drawn on its house's rectangle sees none of the house's walls, side_miniature.drawn_with());
  model         a `model` hold the body sees: the model is the room's inside (ADR 0093), or the room is across from it (a street before the
                house, its wall the model's inside); a model taken off with the body inside its building closes nothing;
  canopy        a tree room's leaves and limb on the side (bake/side_pieces/side_canopy.py, drawer "bake" for a room aloft);
  pieces_other  closing pieces of another edge of the same place on its line (a twin's wall, a room's rest, a ring): drawn with the room;
  shell         the room is a cave shell's: its rock closes every side;
  city          the city's own rooms draw the side (the header's `city`); `interface` (the city's icon beside it) likewise;
  land          the header's `land`: the raised land closes the side;
  face          a room of the same frame and storey across the line stands FACE_STEP or more higher and a rock face reaches its floor
                (face_reaches(): the step the bake recorded for the client, layout.var's grounds, is a face whose `ground` is that height, or
                the room draws its ground from the land, whose bank is the face); never under a house or where the wall stage knows no
                bank (side_kits.bankless()); a floor standing higher alone closes nothing;
  flush         a room of the same frame and storey across the line with its floor within FACE_STEP: the floor goes on (no void), unless
                the recorded step is a face there, between floors that do not agree;
  open_floor    the edge table's kind is `open` (a passage the bake keeps open, drawer "open"): nothing should stand there;
  stated_open   a side the bake holds `unstated` WITH a reason the edge table states (a face's closure `open_by`: a waterfront's quay, a ferry's
                or a ship's deck, a bridge, a hand's none): open on purpose, answered once (bake/side_pieces/side_open.py stated_open(), the stage's own rule);
  bridge        a side the bake holds `bridge`: the bridge's deck draws its own parapet there (side_small.deck_sides());
  mouth         a side the bake holds `mouth` where a laid cave mouth's footprint covers its line (side_small.under_mouth(), the stage's own test,
                read on mouth_seats.json): the mouth's rock is that side's;
  water         a local frame's side whose line and the points just across it lie under the frame land's water (frame_land.bin: a sea, a lake or
                a river): the water closes it, no piece need stand (side_water.wholly_wet()'s rule on the frame's land).

Classes (a side counted once, by its room and direction; rooms listed per class):
  closed_no_closer  a side of a built or roofed room (anything but open_air's) with none of the closers above: what the player sees as a
                    missing wall, the floor ending at the void. `why` names the header's listing where there is one (held model, twin,
                    miniature ...): the drawer the bake relied on that is not there;
  partly_closed     (a built or roofed room's side) closers on its line cover less than COVER_MOST of the side (a wall that stops short, a gap at a corner);
  flush_only        a built or roofed room's side with no wall, closed only by the floor of a room across going on flush: no void, but
                    open where MUME has no exit (a street side standing open into the next room);
  open_air          a side with no closer, or closed only in part, of a room under the open sky in natural terrain (a pasture, a wood in an instance): the frame's
                    land is meant to close it (frame_land.bin, not read here), counted apart so the main class is not swamped;
  fall_open         the same of a side the header holds as a fall's air or a drop (`fall_air`, `drop`): a fall room is drawn open on
                    purpose (the user, 2026-11-25: fall death traps stay undrawn), counted apart;
  rect_mismatch     a room whose own side pieces stand off the rectangle it is drawn on (none of the side's own closing pieces on its line
                    in its frame and storey, though the edge has some: the walls laid for another rectangle or frame), or whose floor plate
                    (surface.json) stands off its rectangle: listed per side, a room counted once;
  stacked           a room drawn on another room of its own place, or on a full cell of the world over a room's floor (its rectangle and
                    floor on the other's): the two floors and their walls fight (6169 the cellar on 6168, 15690 the Hidden Camp on 96013);
  no_record         a drawn room's side with no edge record at all (the bake decided nothing).

    python3 tools/side_closers_census.py [--world=DIR] [--map=MAP] [--frame=NAME ...] [--room=ID,ID ...] [--examples=N] [--json]

--room prints every side of those rooms with what the census says closes it (the check of a reported case); the counts stay the map's.
"""
from __future__ import annotations

import argparse
import collections
import copy
import gzip
import json
import math
import os
import sys
import time

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.side_pieces import closer_band
from bake.side_pieces import side_kits
from bake.shared import found_layer, side_key  # noqa: E402
from bake.side_pieces import hold_proofs
from bake.side_pieces import gap_rule
from bake.side_pieces import side_open  # noqa: E402
from bake.side_pieces import side_miniature  # noqa: E402
from bake.side_pieces import side_small  # noqa: E402
from bake.side_plan.side_stand import FACE_STEP, FLOOR_AGREE  # noqa: E402
from bake.shared.paths import ROOT  # noqa: E402
from bake.shared import game_file  # noqa: E402

CLASSES = ("closed_no_closer", "partly_closed", "flush_only", "open_air", "fall_open", "rect_mismatch", "stacked", "no_record")
FALLS = ("fall_air", "drop")   # the header's held reasons of a fall's open air (bake/side_pieces/side_compose.py): a fall room is left undrawn on purpose
CLOSERS = ("pieces", "pieces_other", "twin", "model", "canopy", "shell", "city", "interface", "land", "face", "flush", "open_floor", "stated_open",
           "bridge", "mouth", "water")
SIDES = ("west", "north", "east", "south")
from bake.shared.grid import CELL_UNITS as CELL  # noqa: E402  (FIX.800: the one home; Grid.SIZE: units a cell)
CLOSES_BIT = 0x80           # SidePieces.CLOSES_BIT: the piece closes its side
COVER_MOST, ACROSS = closer_band.COVER_MOST, closer_band.ACROSS       # the stage's rule (bake/side_pieces/closer_band.py on_line(), holder_stands())
from bake.shared.grid import LEVEL_HEIGHT as STOREY  # noqa: E402  (FIX.800: the one home; Grid.LEVEL_HEIGHT)
STACK_SHARE = 0.8           # share of the smaller rectangle another covers to be drawn on it
STACK_FLOOR = 2.3           # floors closer than this (half a storey) are one floor
LINE_EPS = 0.02             # cells: two rectangles' sides on one line
PLATE_EPS = 0.05            # cells: a floor plate's middle off its rectangle's centre
CANOPY = {"crown", "limb"}  # SideDraw.CANOPY_PIECES: a tree room's leaves and limb, laid at its platform (bake/side_pieces/side_canopy.py)
BUILT_TERRAIN = set(hold_proofs.BUILT_TERRAIN)


# --- the baked inputs ---------------------------------------------------------------------------------------------------------------------

def world_dir(given=""):
    """The folder with edges.json.gz and side_pieces.bin: --world, else MUME_WORLD_FINE, else this tree's data/world."""
    for d in (given, os.environ.get("MUME_WORLD_FINE", ""), os.path.join(ROOT, "data", "world")):
        if d and os.path.exists(os.path.join(d, "edges.json.gz")):
            return d
    raise SystemExit("side_closers_census: no edges.json.gz (give --world=DIR)")


def read_pieces(path):
    """(header, columns) of side_pieces.bin: columns {frame, storey, x, y, z, w, h, closes, edge} per piece, x and y in units of the frame
    (SidePieces.piece()), frame an index into the header's `frames` (0 the world)."""
    from bake.side_pieces import side_pieces_file  # noqa: PLC0415  (the file's one reader)
    head, rec = side_pieces_file.read(path)
    n = len(rec)
    where = side_pieces_file.placed(head, rec)
    frame, storey = where["frame"], where["storey"]
    cols = {"frame": frame, "storey": storey, "x": where["x"], "y": where["y"],
            "z": rec["z"] / 100.0, "w": rec["w"] / 100.0, "h": rec["h"] / 100.0, "closes": (rec["role"] & CLOSES_BIT) != 0,
            "edge": rec["edge"].astype(np.int64), "yaw": rec["yaw"] / 65535.0 * 2.0 * math.pi}
    names = head.get("meshes", [])
    from bake.side_pieces import side_variants  # noqa: PLC0415
    linear = np.array([n.startswith("kit:") or n in side_variants.linear() for n in names] or [False], bool)
    cols["linear"] = linear[rec["mesh"]] if len(names) else np.zeros(n, bool)
    canopy = np.array([n in CANOPY for n in names] or [False], bool)
    cols["canopy"] = canopy[rec["mesh"]] if len(names) else np.zeros(n, bool)
    kit = np.array([n.startswith("kit:") for n in names] or [False], bool)
    cols["kit"] = kit[rec["mesh"]] if len(names) else np.zeros(n, bool)      # a kit module: long across its yaw, its face (side_kits.lay())
    return head, cols


def shell_rooms(path):
    """The rooms a cave shell walls and roofs (cave_shell.bin's frames' rooms: TileStore.owns()); empty with no file."""
    if not os.path.exists(path):
        return set()
    from bake.tiles import pack
    header = pack.read_store(path)[0]
    return {str(r) for f in header.get("frames", {}).values() for r in f.get("rooms", [])}


def read_grounds(path, rooms):
    """{room: ground record} of `rooms` from layout.var, the layout the client draws from."""
    if not os.path.exists(path):
        raise SystemExit("side_closers_census: no layout.var beside edges.json.gz: the steps the client draws are not known")
    table = game_file.read_file(path)["tables"]["grounds"]
    starts, data = table["starts"], table["bytes"]
    return {rid: game_file.decode(data[starts[i]:starts[i + 1]]) for rid, i in table["index"].items() if rid in rooms}


class Pieces:
    """The pieces of side_pieces.bin bucketed by frame, storey and cell, for what stands along a line."""

    def __init__(self, head, cols):
        self.head, self.cols = head, cols
        cols.setdefault("z_world", cols["z"] + cols["storey"] * STOREY)     # a world frame piece's height off the world's level (height_of())
        self.frames = {f: i for i, f in enumerate(head.get("frames", [""]))}
        self.edges = head.get("edges", [])
        self.index = {k: i for i, k in enumerate(self.edges)}
        self.owners = [side_key.rooms_of(k) for k in self.edges]
        self.inside = {self.index[k]: set(v) for k, v in (head.get("inside_only") or {}).items() if k in self.index}     # {edge: the rooms it shows in}
        cx = np.floor(cols["x"] / CELL).astype(np.int64)
        cy = np.floor(cols["y"] / CELL).astype(np.int64)
        keys = ((cols["frame"].astype(np.int64) * 64 + (cols["storey"].astype(np.int64) + 32)) * 1_000_000 + (cx + 500_000)) * 1_000_000 + (cy + 500_000)
        order = np.argsort(keys, kind="stable")
        sk = keys[order]
        cuts = np.flatnonzero(np.diff(sk)) + 1
        starts = np.concatenate(([0], cuts))
        ends = np.concatenate((cuts, [len(sk)]))
        self._order = order
        self._buckets = {int(sk[s]): (int(s), int(e)) for s, e in zip(starts, ends)} if len(sk) else {}
        by_edge = collections.defaultdict(list)
        for i, e in enumerate(cols["edge"].tolist()):
            by_edge[e].append(i)
        self.by_edge = {e: np.array(v, np.int64) for e, v in by_edge.items()}

    def near(self, frame, storey, x0, x1, y0, y1):
        """Indices of the pieces of frame index `frame`, storey `storey` within the box (units)."""
        out = []
        for cx in range(int(math.floor(x0 / CELL)), int(math.floor(x1 / CELL)) + 1):
            for cy in range(int(math.floor(y0 / CELL)), int(math.floor(y1 / CELL)) + 1):
                key = ((frame * 64 + (storey + 32)) * 1_000_000 + (cx + 500_000)) * 1_000_000 + (cy + 500_000)
                span = self._buckets.get(key)
                if span:
                    out.append(self._order[span[0]:span[1]])
        if not out:
            return np.zeros(0, np.int64)
        got = np.concatenate(out)
        c = self.cols
        keep = (c["x"][got] >= x0) & (c["x"][got] <= x1) & (c["y"][got] >= y0) & (c["y"][got] <= y1)
        return got[keep]


# --- the rooms ----------------------------------------------------------------------------------------------------------------------------

class Room:
    __slots__ = ("id", "frame", "place", "x", "y", "w", "h", "storey", "floor", "scale", "sky", "terrain", "moved", "name")

    def __init__(self, rid, frame, place, rect, storey, floor, scale, sky, terrain, moved, name=""):
        self.id, self.frame, self.place = rid, frame, place
        self.x, self.y, self.w, self.h = (float(v) for v in rect)
        self.storey, self.floor, self.scale = int(storey), float(floor), float(scale)
        self.sky, self.terrain, self.moved, self.name = sky, terrain, moved, name

    def line(self, side):
        """(axis, at, lo, hi) of side `side` in cells: axis "x" a west/east side at x = at, along y lo..hi; "y" a north/south one."""
        if side == "west":
            return "x", self.x, self.y, self.y + self.h
        if side == "east":
            return "x", self.x + self.w, self.y, self.y + self.h
        if side == "south":
            return "y", self.y, self.x, self.x + self.w
        return "y", self.y + self.h, self.x, self.x + self.w

    def open_air(self):
        return hold_proofs.open_air(self.terrain, self.sky)


def load_rooms(table, heights, places, terrains, names, cells=None):
    """{room: Room} of every local frame's room (the table's `frames`) and every room the world draws off its cell (`world`); `cells` (the map's
    {room: (x, y, z)}), when given, adds the world's other rooms at their cells as neighbours (Room.moved False)."""
    out = {}
    for fid, frame in (table.get("frames") or {}).items():
        for rid, row in (frame.get("rooms") or {}).items():
            out[rid] = Room(rid, fid, fid, row[0:4], row[4], row[5], row[6], row[8] if len(row) > 8 else "", row[9] if len(row) > 9 else "",
                            True, names.get(rid, ""))
    for rid, row in (table.get("world") or {}).items():
        if rid in out:
            continue
        terrain = terrains.get(rid, "")
        out[rid] = Room(rid, "", places.get(rid, "world"), row[0:4], row[4], (heights.get(rid) or {}).get("floor", 0.0), row[5],
                        "roofed" if terrain in BUILT_TERRAIN else "open", terrain, True, names.get(rid, ""))
    for rid, (x, y, z) in (cells or {}).items():
        if rid in out or rid not in heights:
            continue
        out[rid] = Room(rid, "", "world", (x - 0.5, y - 0.5, 1.0, 1.0), z, heights[rid].get("floor", 0.0), 1.0,
                        "roofed" if terrains.get(rid, "") in BUILT_TERRAIN else "open", terrains.get(rid, ""), False, names.get(rid, ""))
    return out


class Grid:
    """Rooms by frame, storey and cell, for the rooms beside a line or under a rectangle."""

    def __init__(self, rooms):
        self.cells = collections.defaultdict(list)
        for r in rooms.values():
            for cx in range(int(math.floor(r.x)), int(math.floor(r.x + r.w - 1e-6)) + 1):
                for cy in range(int(math.floor(r.y)), int(math.floor(r.y + r.h - 1e-6)) + 1):
                    self.cells[(r.frame, r.storey, cx, cy)].append(r)

    def around(self, frame, storey, x0, x1, y0, y1):
        seen = {}
        for cx in range(int(math.floor(x0)) - 1, int(math.floor(x1)) + 2):
            for cy in range(int(math.floor(y0)) - 1, int(math.floor(y1)) + 2):
                for r in self.cells.get((frame, storey, cx, cy), ()):
                    seen[r.id] = r
        return list(seen.values())


# --- what closes a side -------------------------------------------------------------------------------------------------------------------

def faces_of(table):
    """{"room:dir": edge record} of the table's edges, both faces."""
    out = {}
    for e in table.get("edges") or ():
        for k in ("a", "b"):
            if e.get(k) and e.get("dir_" + k):
                out["%s:%s" % (e[k], e["dir_" + k])] = (e, k)
    return out


def line_of(room, side):
    """closer_band.on_line()'s line of `room`'s side `side`, in units: (axis, at, lo, hi, the room's depth across it)."""
    axis, at, lo, hi = room.line(side)
    return axis, at * CELL, lo * CELL, hi * CELL, (room.w if axis == "x" else room.h) * CELL


def shown_in(pieces, room, idx):
    """Pieces `idx` the client shows with the body in `room`: all but a building model's kit walls, shown only in its rooms (inside_only)."""
    idx = np.asarray(idx, np.int64)
    if not len(idx) or not pieces.inside:
        return idx
    return idx[np.array([room.id in pieces.inside.get(int(e), (room.id,)) for e in pieces.cols["edge"][idx].tolist()], bool)]


def on_line(pieces, room, side, idx, level=True):
    """closer_band.on_line() (the stage's rule) of pieces `idx` on `room`'s side `side`, at the height each stands at as the room's floor is
    given (height_of())."""
    cols = dict(pieces.cols, z=pieces.cols["z_world"] if not room.frame else pieces.cols["z"])
    return closer_band.on_line(cols, np.asarray(idx, np.int64), line_of(room, side), room.floor, room.scale, room.open_air(), level)


def height_of(c, idx, room):
    """The height pieces `idx` stand at, as `room`'s floor is given: in a local frame off the storey's level (both); in the world's frame the
    floor is heights.json's (its storey's lift in it) and a piece's z is off its own storey's level (SidePieces: the world's rooms off its
    land at their storeys), so the piece stands at z + storey * STOREY."""
    return c["z"][idx] if room.frame else c["z_world"][idx]


def side_box(room, side):
    axis, at, lo, hi = room.line(side)
    pad = ACROSS + 0.5
    if axis == "x":
        return at * CELL - pad, at * CELL + pad, lo * CELL - 4, hi * CELL + 4
    return lo * CELL - 4, hi * CELL + 4, at * CELL - pad, at * CELL + pad


def across_rooms(grid, room, side):
    """The rooms of `room`'s frame and storey whose rectangle meets its side `side` from across the line (sharing a stretch of it)."""
    axis, at, lo, hi = room.line(side)
    out = []
    box = (at - 0.1, at + 0.1, lo, hi) if axis == "x" else (lo, hi, at - 0.1, at + 0.1)
    for o in grid.around(room.frame, room.storey, *box):
        if o.id == room.id:
            continue
        if axis == "x":
            far = o.x + o.w if side == "west" else o.x
            share = min(hi, o.y + o.h) - max(lo, o.y)
        else:
            far = o.y + o.h if side == "south" else o.y
            share = min(hi, o.x + o.w) - max(lo, o.x)
        if abs(far - at) <= LINE_EPS and share > LINE_EPS:
            out.append((o, share / max(hi - lo, 1e-6)))
    return out


WET_SHARE = 0.9             # share of the points just across a frame's side line the water covers, at least, for the water to close it


def frame_water(ctx, room, side):
    """Whether the water of room `room`'s local frame (frame_land.bin: Land.water, a body's id on its points) covers the points of its side `side`'s
    line and the points just across it (a point's step beyond the line, PER to the cell), WET_SHARE or more of them: a shore the sea or a lake
    closes, where no piece stands. False for a room of the world (its water is the sheet, side_water's) or a frame with no land."""
    land = (ctx.get("lands") or {}).get(room.frame)
    if land is None or not room.frame:
        return False
    from bake.side_pieces import frame_land
    per = float(frame_land.PER)
    axis, at, lo, hi = room.line(side)
    out = 1.0 if side in ("north", "east") else -1.0
    ts = [lo + (hi - lo) * (k + 0.5) / 10.0 for k in range(10)]
    wet = {}
    for name, off in (("line", 0.0), ("across", out / per)):
        xs, ys = ([at + off] * len(ts), ts) if axis == "x" else (ts, [at + off] * len(ts))
        col = [min(max(int(math.floor((x - land.west) * per)), 0), land.water.shape[1] - 1) for x in xs]
        row = [min(max(int(math.floor((land.north - y) * per)), 0), land.water.shape[0] - 1) for y in ys]
        wet[name] = sum(1 for r, c in zip(row, col) if land.water[r, c] > 0) / float(len(ts))
    return wet["line"] >= COVER_MOST and wet["across"] >= WET_SHARE


def under_mouth(ctx, room, side, e):
    """Whether a laid cave mouth's footprint covers room `room`'s side `side` (side_small.under_mouth(), the stage's own test): the side's ends in
    world units as coarse_bodies.stretch_of() gives them (a cell line's corners), the mouths' footprints of mouth_seats.json."""
    if not ctx.get("mouth_laid") or ctx.get("box") is None:
        return False
    axis, at, lo, hi = room.line(side)
    ends = ((at * CELL, lo * CELL), (at * CELL, hi * CELL)) if axis == "x" else ((lo * CELL, at * CELL), (hi * CELL, at * CELL))
    return side_small.under_mouth(e, ctx["mouth_laid"], ends, ctx["box"][0], ctx["box"][1])


def recorded_step(ctx, room, side):
    """The step the bake recorded on `room`'s side `side` (MapElevation.across()), {} for none."""
    steps = ctx["grounds"].get(room.id, {}).get("ac")
    return steps[SIDES.index(side)] if steps else {}


def no_bank(ctx, edge, k):
    """Whether the wall stage knows no bank to show a step on face `k` of `edge` (side_kits.bankless(): a house over an open room)."""
    faces = {}
    for f in ("a", "b"):
        kit = edge.get("kit_" + f)
        if kit and edge.get(f):
            across = ctx["rooms"].get(edge[f])
            faces[f] = {"roofed": bool(kit.get("roofed")), "under_rock": bool(across) and across.sky == "underground"}
    return any(both[("a", "b").index(k)] for both in side_kits.bankless(faces))


def face_reaches(ctx, room, side, up):
    """Whether a rock face is drawn from `room`'s floor on side `side` up to `up` above it: a room that draws its ground from the land
    has the land's bank; any other draws the face of its recorded step, as high as the step's `ground` (RoomFaces.face_rows())."""
    if no_bank(ctx, *ctx["faces"]["%s:%s" % (room.id, side)]):
        return False
    if ctx["grounds"].get(room.id, {}).get("S"):
        return True
    step = recorded_step(ctx, room, side)
    return bool(step.get("face")) and not step.get("plinth") and step.get("ground", 0.0) >= up - FLOOR_AGREE


def closers(ctx, room, side):
    """(verdict, closers, notes) of `room`'s side `side`: verdict "exit" (a way), "no_record", "closed" (COVER_MOST covered or a whole closer), "flush_only" (only a flush floor across, in a built room),
    "partly", "open" (nothing); closers {name: what}; notes the header's listing and what was found off the line."""
    face = "%s:%s" % (room.id, side)
    rec = ctx["faces"].get(face)
    if rec is None:
        return "no_record", {}, {}
    e, k = rec
    if e.get("exit_" + k):
        return "exit", {}, {}
    p = ctx["pieces"]
    own_key = face + "|" if face + "|" in p.index else e.get("key", "")
    notes, found = {}, {}
    kit = e.get("kit_" + k) or {}
    notes["kit"] = "%s %s" % (kit.get("cause", ""), kit.get("look") or kit.get("kit") or kit.get("family", "")) if kit else "none"
    held = (p.head.get("held") or {}).get(own_key)
    if held:
        notes["held"] = held
    if held == side_open.UNSTATED and side_open.stated_open(e):
        found["stated_open"] = "open on purpose (%s)" % ", ".join(sorted({str((e.get(c) or {}).get("open_by")) for c in ("closure_a", "closure_b") if (e.get(c) or {}).get("open_by")}))
    if held == "bridge":
        found["bridge"] = "the bridge's deck draws its parapet"
    if held == "mouth" and under_mouth(ctx, room, side, e):
        found["mouth"] = "a laid cave mouth's footprint covers the line"
    if frame_water(ctx, room, side):
        found["water"] = "the frame's water covers the line and the points across it"
    if e.get("kind") == "open":
        found["open_floor"] = "edge kind open (%s)" % e.get("kind_by", "")
    if room.id in ctx["shell"]:
        found["shell"] = "cave shell room"
    if own_key in ctx["city"]:
        found["city"] = "the city's own side"
    if own_key in ctx["interface"]:
        found["interface"] = "beside a city's icon"
    if own_key in ctx["land"]:
        found["land"] = "the header's land: raised land closes it"
    axis, _at, lo, hi = room.line(side)
    span_lo, span_hi = lo * CELL, hi * CELL
    frame = p.frames.get(room.frame)
    spans = []
    own = p.by_edge.get(p.index.get(own_key, -1), np.zeros(0, np.int64))
    if len(own) and p.cols["canopy"][own].any():
        found["canopy"] = "a tree room's canopy (%d leaf clumps and limbs of %s)" % (int(p.cols["canopy"][own].sum()), own_key)
    elif len(own) and not len(shown_in(p, room, own)):     # the edge's kit wall is a building model's inside, the model the face this room sees
        across = e.get("b" if k == "a" else "a")
        if hold_proofs.holder_stands("model", room.id, ctx["over"].get(room.id), beside=bool(across) and across in ctx["over"]) and not room.open_air():
            found["model"] = "a building model's wall, its inside shown only in %s" % ",".join(sorted(p.inside.get(p.index.get(own_key, -1), ())))
    elif len(own):
        here = own[(p.cols["frame"][own] == (frame if frame is not None else -1)) & ((p.cols["storey"][own] == room.storey) | (not room.frame))]
        sel, own_spans = on_line(p, room, side, shown_in(p, room, here))
        if own_spans:
            found["pieces"] = "%d closing pieces of %s" % (len(sel), own_key)
            spans += own_spans
        elif p.cols["closes"][own].any():
            off = own[p.cols["closes"][own]]
            above = []
            faced = [ctx["rooms"][r] for r in (e.get("b" if k == "a" else "a"),) if r and r in ctx["rooms"]]
            for o in faced + [o for o, _ in across_rooms(ctx["grid"], room, side)]:
                if o.floor - room.floor >= FACE_STEP and face_reaches(ctx, room, side, o.floor - room.floor):
                    higher = copy.copy(room)
                    higher.floor = o.floor
                    on_above, above_spans = on_line(p, higher, side, here)
                    if above_spans:
                        above, found["pieces"] = above_spans, "%d closing pieces of %s, on %s's floor (the higher room owns the wall)" % (len(on_above), own_key, o.id)
                        spans += above_spans
                        break
            flat, _ = on_line(p, room, side, here, level=False)
            if above:
                pass
            elif flat:
                z = height_of(p.cols, np.array(flat), room)
                notes["own_off_line"] = "%d closing pieces of %s on the drawn line at %.2f..%.2f, the floor at %.2f" % (
                    len(flat), own_key, float(z.min()), float(z.max()), room.floor)
            else:
                frames = sorted({p.head["frames"][f] or "world" for f in p.cols["frame"][off].tolist()})
                notes["own_off_line"] = "%d closing pieces of %s, none on the drawn line (laid in %s)" % (len(off), own_key, ", ".join(frames))
    if frame is not None:
        storeys = (room.storey,) if room.frame else range(room.storey - 2, room.storey + 3)
        near = np.concatenate([p.near(frame, s, *side_box(room, side)) for s in storeys])
        near = near[p.cols["edge"][near] != p.index.get(own_key, -1)]
        sel, other_spans = on_line(p, room, side, shown_in(p, room, near))
        mine, foreign, theirs = [], collections.Counter(), collections.defaultdict(list)
        for i, s in zip(sel, other_spans):
            owners = p.owners[int(p.cols["edge"][i])]
            if room.id not in owners and not any(side_miniature.drawn_with(ctx.get("storeys") or {}, o, room.id) for o in owners):
                continue        # another storey of the room's miniature: not drawn with the body in it (Storeys.drawn_with(), SideDraw.shows())
            if any(ctx["rooms"].get(o) is not None and ctx["rooms"][o].place == room.place for o in owners) or room.id in owners:
                mine.append(s)
            else:
                foreign[p.edges[int(p.cols["edge"][i])]] += 1
                theirs[p.edges[int(p.cols["edge"][i])]].append(s)
        if mine:
            found["pieces_other"] = "%d closing pieces of other edges of %s" % (len(mine), room.place)
            spans += mine
        if foreign:
            notes["pieces_of_other_place"] = ", ".join("%s (%d)" % kv for kv in foreign.most_common(3))
        if held == "twin":      # a twin's pieces on the line close the side where they are shown to a body in the room (hold_proofs.holder_stands())
            shown = [s for k, ss in theirs.items() if hold_proofs.holder_stands("twin", room.id, twin_laid=True, shown_to=ctx["inside_only"].get(k)) for s in ss]
            if shown and hold_proofs.holder_stands("twin", room.id, twin_laid=True, share=gap_rule.covered(spans + shown, span_lo, span_hi)):
                found["twin"] = "%d closing pieces of its twin's wall, shown with the body in %s" % (len(shown), room.id)
                spans += shown
    across = e.get("b" if k == "a" else "a")
    if held == "model" and not room.open_air() and hold_proofs.holder_stands("model", room.id, ctx["over"].get(room.id), beside=bool(across) and across in ctx["over"]):
        found["model"] = "the model is shown in the room (%s)" % (ctx["over"].get(room.id) or "the model across")      # hold_proofs.holder_stands()
    flush_share = 0.0
    for o, share in across_rooms(ctx["grid"], room, side):
        up = o.floor - room.floor
        if up >= FACE_STEP:
            if face_reaches(ctx, room, side, up):
                found["face"] = "%s stands %.1f higher" % (o.id, up)
                spans.append((span_lo, span_hi))
            else:
                notes["face_undrawn"] = "%s stands %.1f higher, no rock face drawn up to it" % (o.id, up)
        elif up > FLOOR_AGREE and recorded_step(ctx, room, side).get("face"):
            notes["face_undrawn"] = "%s stands %.1f higher across a face, no wall covers it" % (o.id, up)
        elif abs(up) < FACE_STEP:
            found.setdefault("flush", "%s's floor (%.1f) goes on" % (o.id, o.floor - room.floor))
            flush_share += share
        else:
            notes["drop"] = "%s lies %.1f lower" % (o.id, room.floor - o.floor)
    whole = {"open_floor", "shell", "city", "interface", "land", "canopy", "model", "stated_open", "bridge", "mouth", "water"} & set(found)
    share = gap_rule.covered(spans, span_lo, span_hi) + flush_share
    if whole or share >= COVER_MOST:
        if gap_rule.covered(spans, span_lo, span_hi) < COVER_MOST and not whole and not room.open_air():
            return "flush_only", found, notes
        return "closed", found, notes
    return ("partly" if share > 0.05 else "open"), found, notes


def stacked_on(ctx, room):
    """The room `room` is drawn on (STACK_SHARE of its rectangle, its floor within STACK_FLOOR), of its own place or, for a room the size of a
    cell, any; "" for none."""
    for o in ctx["grid"].around(room.frame, room.storey, room.x, room.x + room.w, room.y, room.y + room.h):
        if o.id == room.id or abs(o.floor - room.floor) >= STACK_FLOOR:
            continue
        ix = min(room.x + room.w, o.x + o.w) - max(room.x, o.x)
        iy = min(room.y + room.h, o.y + o.h) - max(room.y, o.y)
        if ix <= LINE_EPS or iy <= LINE_EPS:
            continue
        if ix * iy >= STACK_SHARE * min(room.w * room.h, o.w * o.h) and (o.place == room.place or room.scale >= 0.99 and o.scale >= 0.99):
            return o.id
    return ""


def plate_off(ctx, room):
    """How far (cells) room `room`'s floor plate (surface.json `plates[*].middle`) stands from its rectangle's centre, 0 with no plate."""
    plate = ctx["plates"].get(room.id)
    if not plate or "middle" not in plate:
        return 0.0
    mx, my = plate["middle"]
    return math.hypot(mx - (room.x + room.w / 2), my - (room.y + room.h / 2))


# --- the census ---------------------------------------------------------------------------------------------------------------------------

def context(world, map_path=""):
    """What the census reads: the edge table, side_pieces.bin, layout.var's ground records, the shell's rooms, heights.json floors, surface.json plates, found.json's levels
    (the place of a room realised into the world) and, where the map is at hand, names, terrain and the world's other rooms as neighbours."""
    with gzip.open(os.path.join(world, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        table = json.load(handle)
    head, cols = read_pieces(os.path.join(world, "side_pieces.bin"))
    pieces = Pieces(head, cols)

    def read(name, default):
        path = os.path.join(world, name)
        if not os.path.exists(path):
            return default
        with open(path, encoding="utf-8") as handle:
            return json.load(handle)
    heights_doc = read("heights.json", {})
    from bake.inputs.spaces import drawn_floors
    drawn = drawn_floors(heights_doc.get("rooms", {}), fixed=heights_doc.get("fixed"))      # the floor the stage lays a room's sides at (a realised room's `stand`, not its `floor`)
    heights = {r: dict(row, floor=drawn.get(r, row.get("floor", 0.0))) for r, row in heights_doc.get("rooms", {}).items()}
    plates = read("surface.json", {}).get("plates", {})
    found = found_layer.load() if os.path.exists(found_layer.PATH) else {}
    levels = (found.get("bake") or {}).get("levels") or {}
    places = {r: str(v.get("space") or "world") for r, v in levels.items() if isinstance(v, dict)}
    names, terrains, cells = {}, {}, None
    if map_path and os.path.exists(map_path):
        from bake.shared import mapxml
        m = mapxml.read_map(map_path)
        names = {r: v["name"] for r, v in m.items()}
        terrains = {r: v["terrain"] for r, v in m.items()}
        cells = {r: (v["x"], v["y"], v["z"]) for r, v in m.items()}
    rooms = load_rooms(table, heights, places, terrains, names, cells)
    lands = {}
    if os.path.exists(os.path.join(world, "frame_land.bin")):
        from bake.side_pieces import frame_land
        with open(os.path.join(world, "frame_land.bin"), "rb") as handle:
            lands = frame_land.decode(handle.read())[1]
    box = read("world.json", {}).get("box")
    return {"lands": lands, "box": (box["west"], box["north"]) if box else None,
            "mouth_laid": side_small.mouth_laid_of(world) if os.path.exists(os.path.join(world, "mouth_seats.json")) else {}, "table": table, "faces": faces_of(table), "pieces": pieces, "rooms": rooms, "grid": Grid(rooms),
            "grounds": read_grounds(os.path.join(world, "layout.var"), rooms),
            "shell": shell_rooms(os.path.join(world, "cave_shell.bin")), "city": set(head.get("city") or ()),
            "interface": set(head.get("interface") or ()), "land": set(head.get("land") or ()), "plates": plates,
            "inside_only": head.get("inside_only") or {}, "over": side_small.table_over(table), "storeys": side_miniature.recorded_storeys(found)}


def census(ctx, frames=None):
    """{"rooms", "sides", "counts", "sides_by_class", "closers", "by_terrain", "rows"}: every local room's every side with no exit, classed."""
    rows, closer_counts, sides = [], collections.Counter(), 0
    by_terrain = collections.defaultdict(collections.Counter)
    tested = 0
    for room in sorted(ctx["rooms"].values(), key=lambda r: (r.frame, r.id)):
        if not room.moved or (frames and room.frame not in frames):
            continue
        tested += 1
        under = stacked_on(ctx, room)
        if under:
            rows.append({"class": "stacked", "room": room.id, "side": "", "frame": room.frame or "world", "place": room.place, "name": room.name,
                         "terrain": room.terrain, "why": "drawn on %s (%s)" % (under, ctx["rooms"][under].name or ctx["rooms"][under].place)})
        off = plate_off(ctx, room)
        if off > PLATE_EPS:
            rows.append({"class": "rect_mismatch", "room": room.id, "side": "", "frame": room.frame or "world", "place": room.place,
                         "name": room.name, "terrain": room.terrain, "why": "floor plate %.2f cells off the rectangle the sides are laid on" % off})
        for side in SIDES:
            verdict, found, notes = closers(ctx, room, side)
            if verdict == "exit":
                continue
            sides += 1
            for c in found:
                closer_counts[c] += 1
            base = {"room": room.id, "side": side, "frame": room.frame or "world", "place": room.place, "name": room.name, "terrain": room.terrain,
                    "closers": found, "notes": notes}
            if "own_off_line" in notes:
                rows.append(dict(base, **{"class": "rect_mismatch", "why": notes["own_off_line"]}))
            cls = {"no_record": "no_record", "partly": "partly_closed", "open": "closed_no_closer", "flush_only": "flush_only"}.get(verdict)
            if cls in ("partly_closed", "closed_no_closer") and room.open_air():
                cls = "open_air"
            elif cls in ("partly_closed", "closed_no_closer") and notes.get("held") in FALLS:
                cls = "fall_open"
            if cls:
                why = "; ".join("%s: %s" % kv for kv in notes.items() if kv[0] != "kit") or "no closer, no listing"
                why += " (kit record: %s)" % notes.get("kit", "none")
                rows.append(dict(base, **{"class": cls, "why": why}))
                by_terrain[cls][room.terrain or "?"] += 1
    main = [r for r in rows if r["class"] == "closed_no_closer"]
    causes = {"kit_record": dict(collections.Counter("none" if r["notes"].get("kit") == "none" else "kit" for r in main)),
              "held": dict(collections.Counter(r["notes"].get("held", "(not listed)") for r in main).most_common()),
              "frame": dict(collections.Counter("world (realised)" if r["frame"] == "world" else "local frame" for r in main)),
              "own_off_line": sum("own_off_line" in r["notes"] for r in main),
              "pieces_of_other_place": sum("pieces_of_other_place" in r["notes"] for r in main)}
    counts = {c: len({r["room"] for r in rows if r["class"] == c}) for c in CLASSES}
    side_counts = {c: sum(1 for r in rows if r["class"] == c and r["side"]) for c in CLASSES}
    return {"rooms": tested, "sides": sides, "counts": counts, "sides_by_class": side_counts, "closers": dict(closer_counts),
            "by_terrain": {c: dict(v.most_common()) for c, v in by_terrain.items()}, "main_causes": causes, "rows": [r for r in rows if r["class"]]}


# --- pieces and stand-in boxes far off the land (the floating cubes over 110560, 2026-11-30) ---------------------------------------------

def floating_pieces(pieces, floors, land):
    """{edge key: count} of the world frame's pieces (a tree's canopy aside, aloft by design) whose base stands more than a storey over the
    land (the highest of the 3x3 map cells round its point: land(cx, cy) -> height or None) AND over the drawn floor of every room of its edge
    (`floors` {room: floor}): a wall or stone hanging in the air. Read-only; the stage lays them (bake/side_pieces/side_pieces.py)."""
    c = pieces.cols
    found = collections.Counter()
    for i in np.flatnonzero((c["frame"] == 0) & ~c["canopy"]):
        cx, cy = int(round(c["x"][i] / CELL)), int(round(c["y"][i] / CELL))
        lands = [v for v in (land(cx + a, cy + b) for a in (-1, 0, 1) for b in (-1, 0, 1)) if v is not None]
        edge = int(c["edge"][i])
        floor = [floors[o] for o in pieces.owners[edge] if o in floors]
        if lands and floor and c["z_world"][i] - max(lands) > STOREY and c["z_world"][i] - max(floor) > STOREY:
            found[pieces.edges[edge]] += 1
    return found


def stand_in_masses(world_rows, cells, floors, land, taken, drawn_elsewhere=lambda rid: False):
    """[{room, cell, land, floor, rise}] of the closed building boxes the client stands in the world's holes (MapWindow.build_mass(): a box of
    the cell's size on `land` at the cell's MMapper place) for the rooms the world draws off their cell (`world_rows`, the table's `world`;
    `cells` {room: (x, y, z)}); a hole is a cell no drawn room covers (`taken(x, y, z)`). `rise` is the land the box stands on over the
    floor of the room that left it: a face step or more (FACE_STEP) and the box hangs over the place that room is drawn. Only storey 0 (a
    lower storey is under the land, an upper one is drawn with the body above). An upper bound: the client draws only the holes with two
    drawn flanks and near the body (SpaceNesting.holes(), DiscoveryPolicy.hole_drawn()). A room the world draws elsewhere
    (`drawn_elsewhere(rid)`: a hand's or a rule's move, a miniature's room realised into the world) leaves no box at all (ADR 0187)."""
    out = []
    for rid in sorted(world_rows):
        cell = cells.get(rid)
        if cell is None or drawn_elsewhere(rid) or rid not in floors or cell[2] != 0 or taken(*cell):
            continue
        under = land(int(cell[0]), int(cell[1]))
        if under is None:
            continue
        out.append({"room": rid, "cell": [int(cell[0]), int(cell[1]), int(cell[2])], "land": round(under, 2), "floor": round(floors[rid], 2),
                    "rise": round(under - floors[rid], 2)})
    return out


def floating_report(world, ctx, map_path):
    """(pieces {edge: count}, masses [rows a face step or more off]) of the baked world; needs world.json's land and the map's cells."""
    from bake.shared import mapxml, world_io
    land = world_io.cell_heights(world)
    with open(os.path.join(world, "heights.json"), encoding="utf-8") as handle:
        floors = {r: float(v.get("floor", 0.0)) for r, v in json.load(handle).get("rooms", {}).items()}
    pieces = floating_pieces(ctx["pieces"], floors, land)
    cells = {r: (v["x"], v["y"], v["z"]) for r, v in mapxml.read_map(map_path).items()} if map_path and os.path.exists(map_path) else {}
    covered = {(int(round(r.x + 0.5)), int(round(r.y + 0.5)), r.storey) for r in ctx["rooms"].values() if not r.frame and not r.moved}
    world_rows = ctx["table"].get("world") or {}
    # Every row of the table's `world` is a room the world draws off its MMapper cell: none leaves a box there (ADR 0187, FIX.732).
    masses = [m for m in stand_in_masses(world_rows, cells, floors, land, lambda x, y, z: (x, y, z) in covered, lambda rid: rid in world_rows)
              if abs(m["rise"]) >= FACE_STEP]
    return pieces, masses


def floating_bands(pieces, masses):
    """The report-only band lines of data/count_bands.json: floating pieces' edges and hole boxes off their room's floor. Never a failure."""
    from bake.shared import count_bands
    return [count_bands.check("floating_piece_edges", len(pieces), "world pieces hanging over land and floor: %d edges" % len(pieces))[1],
            count_bands.check("stand_in_mass_off_floor", len(masses), "hole boxes a face step off the floor of the room that left: %d" % len(masses))[1]]


def explain(ctx, ids):
    """Every side of rooms `ids`: its verdict, closers and notes (the check of a reported case)."""
    out = []
    for rid in ids:
        room = ctx["rooms"].get(rid)
        if room is None:
            out.append({"room": rid, "side": "", "verdict": "not a local room (on the world's land at its cell, or not drawn)"})
            continue
        for side in SIDES:
            verdict, found, notes = closers(ctx, room, side)
            out.append({"room": rid, "name": room.name, "frame": room.frame or "world", "side": side, "verdict": verdict, "closers": found, "notes": notes})
        under = stacked_on(ctx, room)
        if under:
            out.append({"room": rid, "name": room.name, "frame": room.frame or "world", "side": "", "verdict": "stacked on %s" % under, "closers": {}, "notes": {}})
    return out


def bands(counts):
    """The report-only band line of data/count_bands.json for the census's counts (census()["sides_by_class"]): never a failure (ADR 0149)."""
    from bake.shared import count_bands
    n = counts["closed_no_closer"]
    return [count_bands.check("side_closers_closed_no_closer", n, "side closers closed_no_closer: %d sides" % n)[1]]


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--world", default="", help="the folder of edges.json.gz and side_pieces.bin (default MUME_WORLD_FINE, else data/world)")
    ap.add_argument("--map", default="", help="the MMapper XML (names, terrain, the world's rooms as neighbours); default the store's map")
    ap.add_argument("--frame", action="append", help="only this frame (repeatable; \"\" the world's moved rooms)")
    ap.add_argument("--room", action="append", help="print every side of these rooms (ID or ID,ID; repeatable)")
    ap.add_argument("--examples", type=int, default=15, help="rooms listed per class")
    ap.add_argument("--floating", action="store_true", help="also count pieces and hole boxes far off the land and floor (needs the map)")
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)
    started = time.time()
    map_path = args.map
    if not map_path:
        try:
            from bake.shared import mapxml
            map_path = mapxml.default_map() or ""
        except Exception:      # noqa: BLE001 -- no map: the census runs without names and the world's neighbours
            map_path = ""
    ctx = context(world_dir(args.world), map_path)
    out = census(ctx, set(args.frame) if args.frame else None)
    out["seconds"] = round(time.time() - started, 1)
    if args.floating:
        pieces, masses = floating_report(world_dir(args.world), ctx, map_path)
        out["floating"] = {"piece_edges": dict(pieces.most_common()), "pieces": sum(pieces.values()), "masses": masses}
    ids = [i for a in args.room or () for i in a.split(",") if i]
    if ids:
        out["explained"] = explain(ctx, ids)
    if args.json:
        print(json.dumps(out, indent=1))
        return 0
    print("side closers census: %d local rooms, %d sides with no exit, %.1f s" % (out["rooms"], out["sides"], out["seconds"]))
    print("  closers found: " + ", ".join("%s %d" % (c, out["closers"].get(c, 0)) for c in CLOSERS))
    for c in CLASSES:
        print("  %-17s %5d rooms %6d sides  %s" % (c, out["counts"][c], out["sides_by_class"][c],
                                                   ", ".join("%s %d" % kv for kv in list(out["by_terrain"].get(c, {}).items())[:8])))
    print("\n".join("  " + line for line in bands(out["sides_by_class"])))
    print("  closed_no_closer by cause: " + json.dumps(out["main_causes"]))
    for c in CLASSES:
        rooms = collections.OrderedDict()
        for r in out["rows"]:
            if r["class"] == c:
                rooms.setdefault(r["room"], []).append(r)
        if not rooms:
            continue
        print("%s (%d rooms; most sides first):" % (c, len(rooms)))
        for rid, rs in sorted(rooms.items(), key=lambda kv: -len(kv[1]))[:args.examples]:
            print("  %-7s %-28s %-34s %-5s %s" % (rid, rs[0]["name"][:28], rs[0]["frame"][:34], ",".join(r["side"][:1] for r in rs if r["side"]) or "-",
                                                  rs[0]["why"][:110]))
    if "floating" in out:
        f = out["floating"]
        print("floating: %d world piece edges (%d pieces) over land and floor; %d hole boxes a face step off their room's floor" % (
            len(f["piece_edges"]), f["pieces"], len(f["masses"])))
        for line in floating_bands(f["piece_edges"], f["masses"]):
            print("  " + line)
        print("  edges: " + ", ".join(list(f["piece_edges"])[:args.examples]))
        print("  boxes: " + ", ".join("%s (rise %.1f)" % (m["room"], m["rise"]) for m in f["masses"][:args.examples]))
    for r in out.get("explained", []):
        print("%-7s %-5s %-9s closers %s  notes %s" % (r["room"], r["side"], r["verdict"], json.dumps(r.get("closers", {})), json.dumps(r.get("notes", {}))))
    return 0


if __name__ == "__main__":
    sys.exit(main())
