"""Pieces on the final land for every composed side (borders design §4, §5, §7, §9, slice P1.5, FEAT.67).

Input: the plan (data/world/sides.json from bake/side_compose.py), the edge table, and the FINAL land (height_fine.bin after the planes stage,
read the way GroundHeight reads it: the grid's triangles, cut by parity). Output: data/world/side_pieces.bin, one record per piece, sorted by tile.

Per composed edge (a CLOSED or VOID course, an OPENING or DRAWN enclosure):
  lay      clusters of 3-12 pieces along the side (one hero, a few mid, the rest small), on a centreline that wanders across the band; a cover row
           behind any gap the front row leaves ("variety from depth"); dressing round them; secondaries in their stretches; a join into the
           closed course beside an enclosure
  clear    an exit's way (corridor) is kept free of pieces taller than 0.4 (T3)
  foot     each piece stands on the ground: the base inside [-bury, +0.05] of the land at its hull, a hero rock buried >= 15%; a piece the ground does
           not allow shrinks, then is dropped (T1)
  close    T0: the widest walkable gap along a closed side stays under 0.9 through every layer; a filler cluster goes into any gap left
  frame    an entrance gets its frame (posts, lintel, cleft flanks, ford stones, mouth), at the plan point, in the world frame (T7, T8)
Coarse sides under a town wall, ruin, forest or marsh body get theirs from bake/side_bodies.py (ridge, escarpment and hand sides are land: no
pieces); cave kit walls theirs from bake/side_kits.py. Plate sides and sides with a reason carry no pieces. The checks stop the bake on a failure.
World frame: east x, north y, units (cell (X, Y)'s middle at (16 X, 16 Y)); the plan frame of sides.json has its lattice corner (cx, cy) at
(16 cx, 16 cy) so the plan is shifted by half a cell (PLAN_SHIFT).

    python3 -m bake.side_pieces --map MAP [--sides FILE]     the report over data/world (composes in memory without --sides)
"""
from __future__ import annotations

import json
import math
import os
import pickle
import random
import struct
import sys
import types
from collections import Counter

import numpy as np

from bake import course_heights, hand_receipts
from bake import way_records
from bake import model_doors
from bake import coarse_bodies as cb
from bake import side_checks as chk, support
from bake import side_census as census
from bake.side_census import exempt_spans      # the gap rule's exits (FIX.496: beside the census of open sides)
from bake import side_bodies as sb
from bake import side_city as sc_city, city_ring
from bake import side_compose as sc
from bake import side_record as sr
from bake import side_land, side_canopy as cn, side_frame as fr, side_kits as sk, canyon_dress as cd, side_houses as sh
from bake import side_fallen as fallen, side_water as sw, side_stones as ss, side_portals as portals, side_small as sm, side_sparse as sparse, side_scree as scree
from bake import side_miniature
from bake import side_takers as st
from bake import side_stretches as stretches
from bake.spaces import VACATED_IN, drawn_floors, faces_vacated

CELL = cb.CELL
PLAN_SHIFT = CELL / 2.0
OVER_WALL = "over_wall"     # FIX.833 (Fable's calls A, D): the header's `held` reason of a way whose side another room's closed face stands on (the wall wins, the way is drawn as its marker; the header's `over_wall` {way key: the wall's key})
FAILURES = ("T0", "T1", "T3", "T7", "T8", "T9", "T10")      # the side checks; T10 (FIX.793 S4a): two keys' courses on one stretch (side_stretches.owners())
SCHEMA, TILE = 1, 64.0
ENCLOSURE_BAND = 3.2        # an enclosure's band depth in units (a fence, a wall, a hedge line is thin; split evenly across the side)
FILL_H = 1.15                 # FIX.496: a filler stands this tall at the least, over side_checks.CLOSE_H
WAY_HALF_LEN, FILL_ROUNDS = 4.0, 5     # an exit's corridor reaches this far each way across the side line; the fill's rounds
MESHES = ["rock", "stone", "log", "wall", "fence", "post", "mound", "reed", "snow", "ice", "tree", "tuft", "lintel", "mouth", "recess", "step", "cobble",
          "rubble", "scree", "thicket", "lip_crag", "crown", "limb", "block",     # block: one stone of a dry-stone or ruin wall (FIX.396); lip_crag, scree, thicket: kinds the client draws with a model of their own (SideDraw.MODEL_OF), a stand-in else
          "wall_broken", "fence_fallen", "ruin_run", "ruin_breach", "ruin_run_numenorean"]     # FEAT.318: the desolation models (SideDraw.MODEL_OF), each one long piece
ROUND_MESHES = ("rock", "mound", "scree", "thicket", "lip_crag")    # a course's big round pieces are its heroes
ROLES = ["core", "hero", "cover", "small", "enclosure", "join", "filler", "frame", "lintel", "ford", "mouth", "kit_wall", "kit_seam", "kit_post", "kit_door", "kit_mouth",
         "kit_plain"]
NONBLOCK_ROLES = ("ford", "mouth", "kit_door", "kit_mouth")      # drawn in the way, never stood in the way (stones under water, a recess quad, a doorway's hole)
CLOSES_BIT = 0x80             # a record's role byte: the piece closes its side or stands on a side with no exit (far()); the role's index is the low 7 bits

REED_GREEN, SEDGE = 0x6f9450, 0x9a9642   # a reed is fresh green; a sedge tussock dry yellow-green: neither a boulder's grey nor the bank's brown (the user, 2026-11-05)

# kind -> (mesh, width, height, bury_lo, bury_hi, linear, colour, dress mesh, dress width, dress height, dress share)
SPEC = {
    "cliff_face": ("rock", 1.8, 1.8, 0.2, 0.5, False, 0x8a8478, "stone", 0.6, 0.35, 0.8),
    "earth_bank": ("mound", 2.0, 0.7, 0.1, 0.5, False, 0x6b5a45, "tuft", 0.7, 0.3, 0.8),   # P1.8 placeholder (the bank's): the hill's earthen face; its look is sides'
    "crag": ("rock", 2.2, 2.6, 0.2, 0.5, False, 0x857f74, "stone", 0.6, 0.35, 0.6),
    "lip_crag": ("lip_crag", 2.2, 2.6, 0.2, 0.5, False, 0x857f74, "stone", 0.6, 0.35, 0.6),     # a ridge lip's overhang (side_bodies.lay_lip), the crest crag model
    "scree": ("scree", 0.9, 0.7, 0.1, 0.5, False, 0x908a80, "stone", 0.4, 0.25, 1.0),
    "boulder_field": ("rock", 1.5, 1.3, 0.2, 0.5, False, 0x8c8679, "tuft", 0.7, 0.3, 0.5),
    "crevice": ("rock", 1.4, 1.0, 0.2, 0.5, False, 0x7d776c, "stone", 0.5, 0.3, 0.8),
    "ledge": ("rock", 1.3, 0.9, 0.2, 0.5, False, 0x8a8478, "tuft", 0.7, 0.3, 0.5),
    "rockfall": ("rock", 1.3, 1.0, 0.2, 0.5, False, 0x908a80, "stone", 0.5, 0.3, 0.8),
    "ice": ("ice", 1.4, 1.4, 0.2, 0.5, False, 0xd2d8d6, "ice", 0.5, 0.3, 0.6),
    "snow": ("rock", 1.8, 0.9, 0.2, 0.6, False, 0xa9adb0, "stone", 0.5, 0.3, 0.4),     # FIX.631: low pale rocks the land's snow dusts (GroundCover), never the white drift stand-in, which stood as flat white lumps on the Redhorn's cliffs
    "ridge": ("rock", 1.5, 1.0, 0.2, 0.5, False, 0x857f74, "tuft", 0.8, 0.3, 0.8),
    "steep_hillside": ("thicket", 1.6, 1.2, 0.1, 0.5, False, 0x4d6a3a, "tree", 0.8, 5.0, 0.35),     # MAPEDIT.505: green growth is the thicket model, no stand-in mound
    "bank": ("mound", 2.0, 0.7, 0.1, 0.5, False, 0x6b5a45, "tuft", 0.7, 0.3, 0.8),
    "gully": ("mound", 1.8, 0.7, 0.1, 0.5, False, 0x6b5a45, "stone", 0.5, 0.3, 0.7),
    "ditch": ("mound", 1.8, 0.65, 0.1, 0.5, False, 0x6b5a45, "reed", 0.6, 0.35, 0.8),
    "stream_bed": ("stone", 0.9, 0.6, 0.1, 0.5, False, 0x8c8679, "reed", 0.6, 0.4, 0.8),
    "forest_edge": ("thicket", 1.8, 1.4, 0.1, 0.5, False, 0x3f6232, "tree", 0.8, 5.5, 0.4),
    "deadfall": ("log", 2.8, 0.9, 0.1, 0.3, True, 0x6a5238, "mound", 1.2, 0.4, 0.5),
    "bramble": ("thicket", 1.8, 1.6, 0.1, 0.5, False, 0x4a5a2c, "tuft", 0.7, 0.3, 0.6),
    "lone_tree": ("tree", 1.0, 7.0, 0.05, 0.3, False, 0x5a4a30, "mound", 1.4, 0.8, 1.2),
    "reed_bed": ("reed", 1.3, 1.9, 0.1, 0.5, False, REED_GREEN, "tuft", 0.6, 0.3, 0.6),
    "marsh_pool": ("reed", 1.3, 1.9, 0.1, 0.5, False, REED_GREEN, "tuft", 0.6, 0.3, 0.6),
    "tussock": ("tuft", 1.1, 0.4, 0.1, 0.5, False, SEDGE, "tuft", 0.5, 0.25, 0.3),
    "shore": ("stone", 1.0, 0.7, 0.1, 0.5, False, 0x8c8679, "reed", 0.6, 0.4, 0.6),
    "hedgerow": ("thicket", 1.8, 1.5, 0.1, 0.5, False, 0x3f6232, "tuft", 0.6, 0.3, 0.5),
    "drystone_wall": ("block", 0.6, 1.2, 0.1, 0.6, True, 0x9a9486, "stone", 0.4, 0.25, 0.0),   # bury_hi 0.6: its base stones sink into a slope (FEAT.271, 1122 S up the bank to the bridge: at 0.3 they shrank and fell, a gap-toothed course)
    "broken_wall": ("wall_broken", 3.6, 1.3, 0.1, 0.3, True, 0x9a9486, "stone", 0.4, 0.25, 0.6),     # FEAT.318: a ruined room's field wall, the broken dry-stone model
    "ruined_wall": ("block", 0.6, 0.9, 0.1, 0.3, True, 0x8c8679, "rubble", 0.9, 0.5, 0.0),
    "town_wall": ("wall", 2.0, 3.2, 0.1, 0.3, True, 0xa8a294, "stone", 0.5, 0.3, 0.1),
    "palisade": ("post", 0.8, course_heights.height_of("palisade"), 0.1, 0.3, True, 0x7a6244, "tuft", 0.5, 0.3, 0.0),
    "fence": ("fence", 2.0, course_heights.height_of("fence"), 0.2, 0.4, True, 0x8b6b45, "tuft", 0.6, 0.3, 0.4),         # MAPEDIT.901: 1.1 stood a shin-high rail beside a man-high gate
    "field_fence": ("fence", 2.0, course_heights.height_of("fence"), 0.2, 0.4, True, 0x8b6b45, "tuft", 0.6, 0.3, 0.4),   # (the user, 2026-11-16: "make the fence higher. like 1m at least. and thicker")
    "building_back": ("wall", 2.5, 3.0, 0.1, 0.3, True, 0xa09a8c, "stone", 0.5, 0.3, 0.3),
    "dune": ("mound", 2.5, 1.0, 0.1, 0.5, False, 0xc8b88a, "tuft", 0.7, 0.3, 0.8),
    "rapids": ("rock", 1.6, 1.4, 0.2, 0.5, False, 0x7f7a70, "stone", 0.6, 0.35, 0.0), "marsh_scrub": ("thicket", 1.8, 1.3, 0.1, 0.5, False, 0x56603f, "reed", 0.6, 0.35, 0.5),   # FIX.496b: what closes a sparse side, low wet-brush scrub (side_sparse)
}
DEFAULT_KIND = "bramble"
FOOT_ROUND = 0.5             # a round stand-in (rock, mound, reed, tree) touches the ground on half its visible radius; walls, fences and logs on all of it
GROW = {"wall": 1.4, "fence": 1.4, "log": 1.5, "tree": 1.0, "post": 1.4, "block": 1.4, "lintel": 1.0, "step": 1.0, "cobble": 1.0,
        "wall_broken": 1.4, "fence_fallen": 1.0, "ruin_run": 1.4, "ruin_breach": 1.4, "ruin_run_numenorean": 1.4}    # how much taller a piece may grow to sink into a slope
MIN_H = 0.6                  # a closing piece stands at least this tall (the wall rule says 0.5)
STRAIGHT_KINDS = ("fence", "field_fence", "drystone_wall", "broken_wall", "ruined_wall", "building_back", "town_wall", "palisade", "rapids")    # built lines run straight along their side (the user, 2026-11-05)
WALL_BESIDE = 2.0            # no blocker of the fine pass stands within this (and its own radius) of a side a town or city wall already closes
WALL_RUBBLE = (1.5, 1.9)     # a ruin wall's gaps close with heaps this tall (FIX.496: over CLOSE_H; at 0.6-0.9, and at 1.05-1.3 still, MAPEDIT.411, a break read as a way through)
WALL_BOX_KINDS = ("drystone_wall", "ruined_wall")
LONG_MESHES = ("wall", "fence", "wall_broken", "fence_fallen", "ruin_run", "ruin_breach", "ruin_run_numenorean")    # drawn long along the side (SideDraw.LINEAR)
DESOLATION: dict = {}           # {room id: (state, marks)} of the pass's world (world["desolation"], bake/desolation.py load_states()): run() sets it
RUIN_MAKE: dict = {}            # edge key -> the people a ruin course's standing stretches are built by ("numenorean", "elven"; else Mannish): run() sets it    # a stone wall is a chain of low boxes along the side's line (the client draws a post as a box: a wall, not a row of boulders)
WALL_BOX = 0.6               # a wall box's length and thickness along the line
WALL_TALL = (1.5, 1.8)       # a dry-stone wall's height (FIX.439: a man's height; one constant)
RUIN_TALL = (1.8, 2.3)       # a ruin wall's standing stretches (FIX.439)
RUIN_STUB = (0.25, 0.45)     # a broken stretch's stubs
RUIN_SECTION = (1.8, 5.0)    # a ruin wall's stretches, standing, stubs or a rubble heap
RUIN_BREAKS = (0.3, 0.45)    # of a ruin wall's pieces: a share are rubble heaps, a share low broken stubs (the gaps between them get rubble: T0)


def line(g, kind, u):
    """Where a piece of `kind` stands across the side at u: a built line on the side's own line, a natural course on the wandering centreline."""
    if kind in STRAIGHT_KINDS:
        return max(g.lo + 0.4, min(g.hi - 0.4, 0.0))
    return g.centre(u)


def rubble_of(rng, p):
    """A wall piece turned into a heap of rubble that closes (a ruin wall's break)."""
    p.mesh, p.yaw = "rubble", rng.uniform(0, 2 * math.pi)
    p.h = rng.uniform(*WALL_RUBBLE)
    p.r, p.ar = FOOT_ROUND * p.wr, p.wr
    return p


def seed_of(*parts):
    return sc.seed_of(*parts)


def tint(base, rng, spread=14):
    """The palette colour with a shade: one brightness shift for all three channels and a hair of noise on each, so a tint keeps its colour's hue (an
    independent shift per channel turned greys pink or blue; the user, 2026-11-05: piece tints off)."""
    shade = rng.randint(-spread, spread)
    chans = [((base >> s) & 255) + shade + rng.randint(-2, 2) for s in (16, 8, 0)]
    return (max(0, min(255, chans[0])) << 16) | (max(0, min(255, chans[1])) << 8) | max(0, min(255, chans[2]))


# =================================================================================================================================
# the land
# =================================================================================================================================
class Ground:
    """height_fine read as GroundHeight.land_at_point() does: `per` points a cell, the grid's triangles cut by parity. `fine` is [rows, cols] (north
    to south); the cuts of cuts.bin (cliff faces) are not read: the ground between a cut's two sides is the triangles'. Outside the box it is 0."""

    def __init__(self, fine, west, north, wide, deep, per=8, cuts=None, sheet=None):
        self.fine, self.west, self.north, self.wide, self.deep, self.per = np.asarray(fine, np.float32), west, north, wide, deep, per
        self.cuts = cuts
        self.sheet = sheet                                                    # the water's sheet on the same points (NaN where dry); None: no water
        self.closed = None              # a frame's: on the same points, side_water.WATER or PIT where no piece stands (side_frames.flat_ground()); None: none

    def water_at(self, X, Y):
        """The water's surface at world points (X, Y): the sheet of the nearest grid point, NaN where there is none (no water, or outside the box)."""
        X = np.asarray(X, float)
        if self.sheet is None:
            return np.full(X.shape, np.nan)
        px = np.floor((X / CELL - (self.west - 0.5)) * self.per).astype(np.int64)
        py = np.floor(((self.north + 0.5) - np.asarray(Y, float) / CELL) * self.per).astype(np.int64)
        inside = (px >= 0) & (px < self.wide * self.per) & (py >= 0) & (py < self.deep * self.per)
        out = self.sheet[np.clip(py, 0, self.deep * self.per - 1), np.clip(px, 0, self.wide * self.per - 1)].astype(float)
        return np.where(inside, out, np.nan)

    def cut_at(self, X, Y):
        """Whether the quad of the grid's points under (X, Y) is split by a cut of cuts.bin (a cliff face: sheer, no ground to stand a piece on, and
        closed to a walker)."""
        X = np.asarray(X, float)
        if self.cuts is None:
            return np.zeros(X.shape, bool)
        px = (X / CELL - (self.west - 0.5)) * self.per - 0.5
        py = ((self.north + 0.5) - np.asarray(Y, float) / CELL) * self.per - 0.5
        ix, iy = np.floor(px).astype(np.int64), np.floor(py).astype(np.int64)
        w, d = self.wide * self.per - 1, self.deep * self.per - 1
        x0, x1, y0, y1 = np.clip(ix, 0, w), np.clip(ix + 1, 0, w), np.clip(iy, 0, d), np.clip(iy + 1, 0, d)
        c = self.cuts
        return ((c[y0, x0] & 3) != 0) | ((c[y0, x1] & 2) != 0) | ((c[y1, x0] & 1) != 0)

    def at(self, X, Y):
        X, Y = np.asarray(X, float), np.asarray(Y, float)
        east, north = X / CELL, Y / CELL
        px = (east - (self.west - 0.5)) * self.per - 0.5
        py = ((self.north + 0.5) - north) * self.per - 0.5
        ix, iy = np.floor(px), np.floor(py)
        fx, fy = px - ix, py - iy
        ixi, iyi = ix.astype(np.int64), iy.astype(np.int64)
        w, d = self.wide * self.per - 1, self.deep * self.per - 1
        x0, x1 = np.clip(ixi, 0, w), np.clip(ixi + 1, 0, w)
        y0, y1 = np.clip(iyi, 0, d), np.clip(iyi + 1, 0, d)
        h00, h10, h01, h11 = (self.fine[y0, x0].astype(float), self.fine[y0, x1].astype(float), self.fine[y1, x0].astype(float),
                              self.fine[y1, x1].astype(float))
        even = ((ixi + iyi) & 1) == 0
        ev = np.where(fx >= fy, h00 + fx * (h10 - h00) + fy * (h11 - h10), h00 + fy * (h01 - h00) + fx * (h11 - h01))
        od = np.where(fx + fy <= 1.0, h00 + fx * (h10 - h00) + fy * (h01 - h00), h11 + (1 - fx) * (h01 - h11) + (1 - fy) * (h10 - h11))
        out = np.where(even, ev, od)
        inside = (east >= self.west - 0.5) & (east <= self.west + self.wide - 0.5) & (north <= self.north + 0.5) & (north >= self.north - self.deep + 0.5)
        return np.where(inside, out, 0.0)


def inside_box(ground, x, y):
    """Whether world point (x, y) lies in the land's box (outside it the ground reads 0: nothing is drawn there)."""
    east, north = x / CELL, y / CELL
    return ground.west - 0.5 <= east <= ground.west + ground.wide - 0.5 and ground.north - ground.deep + 0.5 <= north <= ground.north + 0.5


def ground_of(world_json_path, fine_path):
    """The Ground of a bake folder: world.json's height_fine block and box, height_fine.bin."""
    from bake import fineio
    with open(world_json_path, encoding="utf-8") as handle:
        w = json.load(handle)
    hf = w["height_fine"]
    flat = fineio.read_fine(fine_path, hf.get("codec", "zstd"), hf["width"] * hf["height"])
    per = hf["points_per_cell"]
    box = w["box"]
    cuts = None
    cut_path = os.path.join(os.path.dirname(fine_path), "cuts.bin")
    if os.path.exists(cut_path):
        import zlib
        with open(cut_path, "rb") as handle:
            raw = handle.read()
        try:
            raw = zlib.decompress(raw)
        except zlib.error:
            pass
        if len(raw) == hf["width"] * hf["height"]:
            cuts = np.frombuffer(raw, np.uint8).reshape(hf["height"], hf["width"])
    sheet = sw.sheet_of(os.path.join(os.path.dirname(fine_path), "water_sheet.bin"), w, (hf["height"], hf["width"]))
    return Ground(flat.reshape(hf["height"], hf["width"]).astype(np.float32), box["west"], box["north"], hf["width"] // per, hf["height"] // per, per, cuts, sheet)


# =================================================================================================================================
# one side's frame
# =================================================================================================================================
class Geo:
    """A side as a frame: p (world), unit d along it (p to q), unit n out of face a, length, the band across it [lo, hi] and the centreline."""

    def __init__(self, key, p, q, n, lo, hi, course, lo_t=0.0, hi_t=CELL, forward=True):
        self.key, self.px, self.py = key, p[0], p[1]
        length = math.hypot(q[0] - p[0], q[1] - p[1])
        self.L, self.dx, self.dy = length, (q[0] - p[0]) / length, (q[1] - p[1]) / length
        self.nx, self.ny = n
        self.lo, self.hi = lo, hi
        self.course, self.lo_t, self.hi_t, self.forward = course, lo_t, hi_t, forward
        self.dir = math.atan2(self.dy, self.dx)

    def xy(self, u, v):
        return self.px + self.dx * u + self.nx * v, self.py + self.dy * u + self.ny * v

    def uv(self, X, Y):
        return (X - self.px) * self.dx + (Y - self.py) * self.dy, (X - self.px) * self.nx + (Y - self.py) * self.ny

    def centre(self, u):
        c = self.course
        t = self.lo_t + u if self.forward else self.hi_t - u
        wob = 0.75 * math.sin(2 * math.pi * t / c["wave"] + c["phase"]) + 0.25 * math.sin(2 * math.pi * t / c["swell"] + c["phase"] * 1.3)
        mid = (self.lo + self.hi) / 2.0
        return max(self.lo + 0.4, min(self.hi - 0.4, mid + c["amp"] * wob))

    def span(self):
        return self.hi - self.lo


def plan_to_world(pt):
    return pt[0] * CELL - PLAN_SHIFT, pt[1] * CELL - PLAN_SHIFT


def geo_of(world, e, rec, runs):
    """The Geo of an edge record, or None where the edge has no frame on the land."""
    rooms = world["rooms"]
    a = rooms.get(e["a"])
    if a is None or e.get("dir_a") not in cb.SIDES:
        return None
    p, q = cb.stretch_of(rooms, e)                  # the stretch the edge's rooms share, not a's whole side (FIX.417)
    n = cb.SIDES[e["dir_a"]]
    key = e["key"]
    if "blocker" in rec:
        d = rec["depth"]
        lo, hi = -d["a"], d["b"] + d["beyond"]
        run = runs.get(rec["run"], {})
        course = run.get("course") or sc.run_course(key, 1, d["total"])
        return Geo(key, plan_to_world(p), plan_to_world(q), n, lo, hi, course, rec["at"][0], rec["at"][1], rec["forward"])
    half = ENCLOSURE_BAND / 2.0
    return Geo(key, plan_to_world(p), plan_to_world(q), n, -half, half, sc.run_course(key, 1, ENCLOSURE_BAND))


# =================================================================================================================================
# laying pieces on a side
# =================================================================================================================================
class Piece:
    """r is the footing radius (the hull T1 tests: the contact patch, half the visible radius of a round stand-in), wr the visible radius (corridor
    tests, the file), ar the half length along the side's line (the gap tests)."""
    __slots__ = ("mesh", "role", "u", "v", "r", "wr", "ar", "h", "yaw", "tint", "blo", "bhi", "lift", "x", "y", "z", "kind", "cap", "k", "shut")

    def __init__(self, g, mesh, role, u, v, r, ar, h, yaw, col, blo, bhi, kind, lift=0.0, wr=None):
        self.mesh, self.role, self.u, self.v, self.r, self.ar, self.h, self.yaw, self.tint = mesh, role, u, v, r, ar, h, yaw, col
        self.wr = r if wr is None else wr
        self.blo, self.bhi, self.lift, self.kind = blo, bhi, lift, kind
        self.x, self.y = g.xy(u, v)
        self.z = 0.0
        self.cap = 0.0                                                        # a wall's base stone: the height of the courses stacked on it (stack_walls)
        self.k, self.shut = 1.0, False                                        # its side's scale and whether it has no exit (census.mark() at run()'s end)


def make(g, rng, kind, role, u, w, v, scale=1.0):
    """One piece of `kind`'s core mesh, width w, at (u, v) on the side."""
    mesh, wm, hm, blo, bhi, linear, col, *_ = SPEC.get(kind, SPEC[DEFAULT_KIND])
    boxed = kind in WALL_BOX_KINDS
    h = hm if boxed else sparse.scrub_h(kind, max(MIN_H, hm * (w / wm) ** 0.6) * scale, scale)
    if boxed:
        w = min(w, 1.0)
        yaw = g.dir
    elif kind in STRAIGHT_KINDS and mesh in LONG_MESHES:
        yaw = g.dir
    else:
        yaw = g.dir + rng.uniform(-0.1, 0.1) if mesh in LONG_MESHES else (g.dir + rng.uniform(-1.2, 1.2) if mesh == "log" else g.dir + rng.uniform(-0.3, 0.3) + math.pi * rng.randint(0, 1) if mesh == "thicket" else rng.uniform(0, 2 * math.pi))     # a thicket's model is long: along the side, so it closes what its footprint does (MAPEDIT.407)
    if mesh in LONG_MESHES + ("log",) or boxed:
        dy = yaw - g.dir
        ar = w / 2.0 * abs(math.cos(dy)) + 0.15 * abs(math.sin(dy))
    else:
        ar = (w / 2.0 if mesh != "tree" else min(w, 1.0) / 2.0) * chk.HEAP_CREST.get(kind, chk.HEAP_CREST.get(mesh, 1.0))
    wr = w / 2.0 if mesh != "tree" else min(w, 1.0) / 2.0
    r = wr if mesh in LONG_MESHES + ("log",) or boxed else FOOT_ROUND * wr
    if role == "hero":
        blo = max(blo, 0.18)
    return Piece(g, mesh, role, u, v, r, ar, h, yaw, fr.wall_tint(col, rng) if boxed else tint(col, rng), blo, bhi, kind, wr=wr)


def dress(g, rng, kind, core, role="small"):
    """Dressing beside a core piece: tufts, stones, trees, scrub, spilled to the outward side."""
    mesh, wm, hm, blo, bhi, linear, col, dm, dw, dh, share = SPEC.get(kind, SPEC[DEFAULT_KIND])
    out = []
    n = int(share) + (1 if rng.random() < share - int(share) else 0)
    for _ in range(n):
        w = dw * rng.uniform(0.7, 1.3)
        u = core.u + rng.uniform(-1.0, 1.0)
        u = max(w / 2, min(g.L - w / 2, u))
        v = line(g, kind, u) + rng.uniform(-0.5, 0.5) * (min(g.span(), 1.2) if kind in STRAIGHT_KINDS else g.span())
        v = max(g.lo + 0.3, min(g.hi - 0.3, v))
        h = dh * rng.uniform(0.7, 1.3)
        wr = w / 2 if dm != "tree" else 0.4
        out.append(Piece(g, dm, role, u, v, FOOT_ROUND * wr, wr, h, rng.uniform(0, 6.28), tint(REED_GREEN if dm == "reed" else col, rng, 20),
                         0.05 if dm == "tree" else 0.2, 0.5, kind, wr=wr))
    return out


def lay_stone_wall(g, rng, kind, u0, u1, role="core"):
    """A dry-stone or ruin wall's base course over [u0, u1] (FIX.396: bake/side_stones.py)."""
    return ss.lay_stone_wall(sys.modules[__name__], g, rng, kind, u0, u1, role)


def stack_walls(g, ps):
    """The courses over a side's standing wall stones (FIX.396: bake/side_stones.py)."""
    return ss.stack_walls(sys.modules[__name__], g, ps)


def lay_course(g, rng, kind, u0, u1, role="core", raw=False):
    """Clusters along [u0, u1] of the side, then a cover row behind every gap. Returns the pieces (core, cover, dressing). A see-through kind is
    closed by scrub with its growth as dressing (bake/side_sparse.py, FIX.496b) unless `raw` (a marsh's pools behind its closing line)."""
    if kind in sparse.KINDS and not raw:
        return sparse.lay(sys.modules[__name__], g, rng, kind, u0, u1, role)
    if kind in WALL_BOX_KINDS:
        return lay_stone_wall(g, rng, kind, u0, u1, role) if u1 - u0 >= 0.3 else []
    mesh, wm, hm, blo, bhi, linear, *_ = SPEC.get(kind, SPEC[DEFAULT_KIND])
    out, spans = [], []
    if u1 - u0 < 0.3:
        return out
    if kind == "lone_tree":
        uc = (u0 + u1) / 2.0
        tree = make(g, rng, kind, "hero", uc, 1.0, g.centre(uc))
        tree.h = rng.uniform(6.0, 10.0)
        out.append(tree)
        for i in range(4):
            out.extend([make(g, rng, "bramble", "small", max(0.4, min(g.L - 0.4, uc + rng.uniform(-1.8, 1.8))), 1.3, g.centre(uc) + rng.uniform(-1.0, 1.0))])
        return out
    u = u0 + rng.random() * 0.5
    straight = kind in STRAIGHT_KINDS
    while u < u1 - 0.2:
        if linear:
            n_big, n_small = rng.randint(3, 12), 0
            classes = ["mid"] * n_big
        else:                                                               # a clump: one or two heroes, a few mids, the small ones few and tucked in
            n = rng.randint(3, 12)
            n_hero = 2 if n >= 8 and rng.random() < 0.4 else 1
            n_mid = rng.randint(2, 4)
            n_small = min(max(0, n - n_hero - n_mid), int(0.4 * n))
            classes = ["hero"] * n_hero + ["mid"] * n_mid
            rng.shuffle(classes)
        coff = 0.0 if straight or linear else rng.uniform(-0.25, 0.25) * g.span()     # the clump sits to one side of the centreline
        bigs = []
        for cl in classes:
            f = {"hero": rng.uniform(2.0, 3.4), "mid": rng.uniform(0.7, 1.5) if not linear else rng.uniform(0.85, 1.15)}[cl]
            w = wm * f
            if u + w > u1:
                w = u1 - u
            if w < 0.35:
                u = u1
                break
            uc = u + w / 2.0
            jit = 0.0 if straight else (0.1 if linear else 0.3)
            v = line(g, kind, uc) + coff + rng.uniform(-jit, jit) * g.span()
            v = max(g.lo + 0.3, min(g.hi - 0.3, v))
            p = make(g, rng, kind, cl if cl == "hero" and mesh in ROUND_MESHES else role, uc, w, v)
            if kind == "ruined_wall":
                roll = rng.random()
                if roll < RUIN_BREAKS[0]:
                    rubble_of(rng, p)
                elif roll < RUIN_BREAKS[0] + RUIN_BREAKS[1]:
                    p.h = rng.uniform(0.25, 0.4)                            # a low broken stub: no longer shuts the line, the gap beside it gets rubble
            out.append(p)
            bigs.append(p)
            if p.h >= chk.WALL_H:
                spans.append((uc - p.ar, uc + p.ar))
            out.extend(dress(g, rng, kind, p))
            u += w * (0.75 if linear else rng.uniform(0.35, 1.0))            # neighbours touch or overlap, never a string of evenly spaced beads
        for _ in range(n_small if bigs else 0):
            a_ = rng.choice(bigs)
            w = wm * rng.uniform(0.35, 0.6)
            uc = max(w / 2, min(g.L - w / 2, a_.u + rng.uniform(-0.9, 0.9) * a_.wr))
            side = 1.0 if rng.random() < 0.5 else -1.0
            v = a_.v + side * (a_.wr + w / 2) * rng.uniform(0.3, 0.8)       # a pebble in the lee of its boulder, overlapping it
            v = max(g.lo + 0.3, min(g.hi - 0.3, v))
            p = make(g, rng, kind, role, uc, w, v)
            out.append(p)
            spans.append((uc - p.ar, uc + p.ar))
        u += rng.random() ** 1.5 * 3.0
    out.extend(cover(g, rng, kind, u0, u1, spans))
    return fallen.fallen_fences(sys.modules[__name__], g, rng, kind, out) if kind in fallen.FENCE_KINDS else out


def cover(g, rng, kind, u0, u1, spans, role="cover"):
    """Pieces in the layer behind, over every free span (> 0.3) of [u0, u1] the spans leave."""
    wm = SPEC.get(kind, SPEC[DEFAULT_KIND])[1]
    out = []
    for a, b in chk.gaps(spans, u0, u1):
        if b - a < 0.3:
            continue
        n = max(1, int(math.ceil((b - a) / (wm * 1.3))))
        step = (b - a) / n
        for i in range(n):
            uc = a + step * (i + 0.5)
            side = 1.0 if rng.random() < 0.5 else -1.0
            v = max(g.lo + 0.3, min(g.hi - 0.3, line(g, kind, uc) + (0.0 if kind in STRAIGHT_KINDS else side * 0.25 * g.span())))
            p = make(g, rng, kind, role, uc, step + 0.5, v)
            out.append(rubble_of(rng, p) if kind == "ruined_wall" else p)
    return out


def lay_side(g, rng, rec, plain_joins=False):
    """All pieces of a composed closed side: its main kind with the secondaries' stretches, the joins of an enclosure beside it. `plain_joins`: the
    side touches a room drawn smaller than its cell or elsewhere than its plan cell (world["unframed"]), whose gate is on the room's own side, not where this enclosure was framed: the
    joins are laid as the course's own role, so the client does not hand the whole edge back to its old builders (S4b B10: a "join" role marks an
    edge SidePieces.of() leaves out unless framed_here())."""
    main = rec["blocker"]
    sec = [dict(s, **{"from": max(0.0, s["from"]), "to": min(g.L, s["to"])}) for s in rec.get("secondary") or ()]      # FIX.666: on the side's own stretch only
    sec = sorted((s for s in sec if s["to"] > s["from"]), key=lambda s: s["from"])
    out, at = [], 0.0
    for s in sec:
        if s["from"] > at:
            out.extend(lay_course(g, rng, main, at, s["from"]))
        out.extend(sparse.stretch(sys.modules[__name__], g, rng, main, s))      # FIX.496b: a reed stretch beside a wall is the wall, reeds at its foot
        at = s["to"]
    if at < g.L:
        out.extend(lay_course(g, rng, main, at, g.L))
    for j in rec.get("joins") or ():
        c = plan_to_world(j["corner"])
        near_p = math.hypot(c[0] - g.px, c[1] - g.py) < math.hypot(c[0] - g.xy(g.L, 0)[0], c[1] - g.xy(g.L, 0)[1])
        span = (0.0, min(g.L, j["units"])) if near_p else (max(0.0, g.L - j["units"]), g.L)
        kind = j["kind"] if j["kind"] in SPEC else DEFAULT_KIND; out.extend(lay_course(g, rng, kind, span[0], span[1], "core" if kind == main or plain_joins else "join"))    # of the side's own kind: its course (farm court 110450)
    return out


# =================================================================================================================================
# entrances: corridors, enclosure runs, frames
# =================================================================================================================================
def entrance_gap(g, rec):
    """(u centre, width) of the entrance on the side."""
    ent = rec["entrance"]
    return g.uv(ent["at"][0] - PLAN_SHIFT, ent["at"][1] - PLAN_SHIFT)[0], ent["width"]


def exit_way(g, uc, width, e=None, scale=1.0):
    """The ONE window of a way through side `g` (FIX.833 hole 2): its corridor, a rectangle centred on the line at `uc`, along the side's normal
    (the way through), min(width, CLEAR_WAY) wide and WAY_HALF_LEN each way across the line; at a room's `scale` (FEAT.210: a room drawn smaller
    than its cell) as narrow, as short and as low. Every way's: a framed one (corridor_of()), every other side with a flagged exit
    (flagged_ways()) and a town ring's way laid apart (city_ring.way_apart()); the pass clears its pieces out of it (clear_ways()), verify()'s T3
    holds it (side_checks.corridor_hits()) and writes it beside the file (way_row(), side_frames.WAYS_FILE), where the census of the drawn file reads it."""
    cx, cy = g.xy(uc, 0.0)
    w = {"key": g.key, "cx": cx, "cy": cy, "ax": g.nx, "ay": g.ny, "hw": min(width, chk.CLEAR_WAY) / 2.0, "hl": WAY_HALF_LEN, "u": uc, "w": width,
         "to": str((e or {}).get("across") or (e or {}).get("b") or "")}
    if scale < 1.0:
        w.update(hw=w["hw"] * scale, w=w["w"] * scale, hl=w["hl"] * scale, h=chk.CLEAR_H * scale)
    return w


def corridor_of(g, rec, e=None, scale=1.0):
    """The exit's way as a record ({"to": the room it leads into, from edge `e`}): every way, a secret's too (FIX.793 S3: no wall runs whole
    over a way; the game draws its cover). A plate's entrance the bake lays (a frame's room, a way out of a frame laid on its face alone,
    side_portals) and a secret whose doorway or leaf shows (FIX.512: `whole` false) are ways like any (batch D4, FIX.597, decision 2): with no
    corridor a frame's ring ran across the door (Fornost 3893 north: ring:town modules over its doorway) and T0 filled the gap; the land pass
    leaves a plate's way laid apart before it asks (run()). exit_way() at the entrance's gap."""
    uc, w = entrance_gap(g, rec)
    return exit_way(g, uc, w, e, scale)


def window_width(way_sides, e, rid=None):
    """The width of edge `e`'s window (WaySides, the edge step's side rows: bake/way_records.py window_of()) at room `rid`'s face, else at its
    first face with a flagged exit; CLEAR_WAY where the row has none."""
    row = way_sides.get(e.get("edge") or e["key"]) or {}
    for r in [rid] if rid else [r for r, f in ((e.get("a"), "exit_a"), (e.get("b"), "exit_b")) if r and e.get(f)]:
        win = way_records.window_of(row, r) if row else None
        if win and win.get("width"):
            return float(win["width"])
    return chk.CLEAR_WAY


def way_on(rooms, e, width, scale=1.0):
    """exit_way() at the middle of edge `e`'s stretch (coarse_bodies.stretch_of() on `rooms`: where side_compose stands every entrance), None
    where the edge has no line in `rooms`."""
    g = geo_of({"rooms": rooms}, e, {}, {})
    return exit_way(g, g.L / 2.0, width, e, scale) if g is not None else None


def flagged_ways(world, edges, ways, skip=()):
    """{key: corridor} of every side with a flagged exit (`exit_a` or `exit_b`, FIX.833: every exit of the map is one record's flag) that has no
    corridor in `ways` yet: an open way, a way to no room of the map (unmapped), a twin's, a knob's or a city's way. Nothing the pass lays, and
    nothing T3 lets stand, is in such a window but under the exceptions in `skip`: Fable's calls A and D (a way drawn as the marker of the wall
    over it, `over_wall`)."""
    out = {}
    for e in edges:
        key = e["key"]
        if key in ways or key in skip or key in out or e.get("dir_a") not in cb.SIDES or not (e.get("exit_a") or e.get("exit_b")):
            continue
        w = way_on(world["rooms"], e, window_width(world.get("way_sides") or {}, e), sm.scale_of(world, e))
        if w is not None:
            out[key] = w
    return out


# =================================================================================================================================
# the pass
# =================================================================================================================================
def corridors_near(index, x0, y0, x1, y1):
    out = []
    for i in range(int(math.floor(x0 / CELL)) - 1, int(math.floor(x1 / CELL)) + 2):
        for j in range(int(math.floor(y0 / CELL)) - 1, int(math.floor(y1 / CELL)) + 2):
            out.extend(index.get((i, j), ()))
    return out


def columns(ps):
    return {"x": np.array([p.x for p in ps]), "y": np.array([p.y for p in ps]), "r": np.array([p.r for p in ps]), "h": np.array([p.h for p in ps]),
            "blo": np.array([p.blo for p in ps]), "bhi": np.array([p.bhi for p in ps]), "lift": np.array([p.lift for p in ps]),
            "grow": np.array([GROW.get(p.mesh, 3.0) for p in ps])}


def stand(ground, ps, on_cut=False, fell=None):
    """T1 placement of a list of pieces: sets z (and the shrunk r, h), returns the pieces that stand and the count dropped. `on_cut`: the lip crags of a
    ridge (lay_lip) stand beside their cut's face by design, so the ring-in-a-cut-quad test is made on the middle only (the footing T1 is the same)."""
    if not ps:
        return [], 0
    c = columns(ps)
    z, r, h, ok = chk.footing(ground, c["x"], c["y"], c["r"], c["h"], c["blo"], c["bhi"], c["lift"], c["grow"])
    if ground.cuts is not None or ground.closed is not None:
        ring_x = c["x"][:, None] + (0.0 if on_cut else c["r"][:, None]) * chk.RING_X[None, :]
        ring_y = c["y"][:, None] + (0.0 if on_cut else c["r"][:, None]) * chk.RING_Y[None, :]
        ok &= ~(ground.cut_at(ring_x, ring_y) | sw.over_pit(ground, ring_x, ring_y)).any(axis=1) | np.array([p.kind == "canopy" for p in ps], bool)     # a cliff face or a drop is no place to stand a piece (a tree room's canopy hangs at the platform)
    keep = []
    for i, p in enumerate(ps):
        if ok[i]:
            if r[i] != p.r:
                k = r[i] / p.r
                p.ar *= k
                p.wr *= k
            p.z, p.r, p.h = float(z[i]), float(r[i]), float(h[i])
            keep.append(p)
        elif fell is not None:
            fell.append(p)
    return keep, len(ps) - len(keep)


SHIFTS = (0.75, -0.75, 1.5, -1.5, 2.5, -2.5, 3.5, -3.5)      # across its band, where stand_across() tries a piece the ground under it cannot carry
STEP_MOVERS = ROUND_MESHES + ("stone", "tuft", "reed")      # the natural pieces stand_across() moves; a built line's stay on it


def stand_across(g, ground, ps, counts=None):
    """stand(), and a piece the ground cannot carry where it was laid (a step in the land under it: a cliff on the line) moved across its side's
    band, nearest first, to where the ground carries it, before it is dropped (as sw.nudge_dry() moves one out of the water). Laid on a floor
    level, such pieces stood half in the step's face; on the support they fell and opened the side (FIX.792: 21902|21915, 112027|112028)."""
    fell = []
    keep, _ = stand(ground, ps, fell=fell)
    for p in fell:
        if p.mesh not in STEP_MOVERS or p.role in ("frame", "lintel", "mouth") or p.lift > 0:
            continue        # a built course's block keeps its line (a town wall's own: beside_walls())
        v0 = p.v
        for dv in SHIFTS:
            if not g.lo <= v0 + dv <= g.hi:
                continue
            p.v = v0 + dv
            p.x, p.y = g.xy(p.u, p.v)
            moved, _ = stand(ground, [p])
            if moved:
                keep.append(p)
                if counts is not None:
                    counts["moved_off_steps"] += 1
                break
        else:
            p.v = v0
            p.x, p.y = g.xy(p.u, p.v)
    return keep, len(ps) - len(keep)


def clear_ways(ps, ways, ground, by=None):
    """Drop the pieces taller than CLEAR_H (a bridge's way: BRIDGE_CLEAR_H) that stand in a way of `ways` (T3, T9). Returns (kept, dropped); `by`, a
    Counter, gets the pieces dropped for a bridge's way under "bridge"."""
    if not ps or not ways:
        return ps, 0
    X, Y = np.array([p.x for p in ps]), np.array([p.y for p in ps])
    R, H = np.array([p.wr for p in ps]), np.array([p.h for p in ps])
    bad = np.zeros(len(ps), bool)
    for w in ways:
        dx, dy = X - w["cx"], Y - w["cy"]
        along, across = dx * w["ax"] + dy * w["ay"], dx * -w["ay"] + dy * w["ax"]
        near = (np.abs(along) < w["hl"] + R) & (np.abs(across) < w["hw"] + R - 0.05) & (H > w.get("h", chk.CLEAR_H))
        if by is not None and w.get("bridge"):
            by["bridge"] += int((near & ~bad).sum())
        bad |= near
    keep = [p for p, b in zip(ps, bad) if not b or p.lift > 0 or p.role in NONBLOCK_ROLES]
    return keep, len(ps) - len(keep)


def bridges_of(world, edges, fixed):
    """The bridges' ways (T9): for every bridge or deck of heights.json's `fixed` that stands in the map, a rectangle on the deck's middle along its
    way (the exits it has, as the surface reads them), the deck's width with a margin, the deck and four units of each bank."""
    allr = dict(world.get("plates") or {})
    allr.update(world["rooms"])
    dirs = {}
    for e in edges:
        if e.get("kind") in ("closed", "void"):
            continue
        for rk, dk in (("a", "dir_a"), ("b", "dir_b")):
            if e.get(rk) in fixed:
                dirs.setdefault(e[rk], set()).add(e.get(dk) or sc.opposite(e.get("dir_a") or ""))
    out = []
    for rid in sorted(fixed, key=str):
        if (fixed[rid] or {}).get("kind") not in ("bridge", "deck") or rid not in allr:
            continue
        ds = dirs.get(rid, set())
        along_x = sm.deck_along_x(ds)
        cx, cy, hw, hl = sm.bridge_box(allr[rid], along_x)
        out.append({"key": "bridge:" + str(rid), "cx": cx, "cy": cy, "ax": 1.0 if along_x else 0.0, "ay": 0.0 if along_x else 1.0,
                    "hw": hw, "hl": hl, "h": chk.BRIDGE_CLEAR_H, "bridge": True, "u": 0.0, "w": 2 * hw})
        # A way off the deck across its axis (257 Bridge before the Grey Havens: north, south and west to 1122 Harlond East Gate) is an approach
        # too: half a box from the deck's middle toward that side only, so the side of a room drawn on that line (1384 under the bridge: a hedge
        # stood across the way into Harlond, the user 2026-11-27) leaves the way free. `approach`: no deck of its own (side_small.deck_sides()).
        for side in sorted(ds & ({"north", "south"} if along_x else {"east", "west"})):
            ax, ay, ahw, ahl = sm.bridge_box(allr[rid], not along_x)
            sign = 1.0 if side in ("east", "north") else -1.0
            ax, ay = (ax + sign * ahl / 2.0, ay) if not along_x else (ax, ay + sign * ahl / 2.0)
            out.append({"key": "bridge:" + str(rid), "cx": ax, "cy": ay, "ax": 0.0 if along_x else 1.0, "ay": 1.0 if along_x else 0.0,
                        "hw": ahw, "hl": ahl / 2.0, "h": chk.BRIDGE_CLEAR_H, "bridge": True, "u": 0.0, "w": 2 * ahw, "approach": side})
    return out


def wall_lines(world, edges, sides):
    """The world segments of the sides a town or city wall already closes (a coarse town_wall body, a kit building wall): [(P, Q)]; never of a
    plate a frame draws elsewhere (`frame_of`: its map cell here is empty; MAPEDIT.411, 11432 south held "wall" with nothing drawn)."""
    allr = dict(world.get("plates") or {})
    allr.update(world["rooms"])
    out = []
    for e in edges:
        rec = sides.get(e["key"]) or {}
        if e.get("a") not in world["rooms"] and (world.get("frame_of") or {}).get(e.get("a")): continue      # noqa: E701
        room = allr.get(e.get("a"))
        city = rec.get("kit") == "building_wall" and any((allr.get(e.get(k)) or {}).get("terrain") == "CITY" for k in ("a", "b"))
        if not (str(e.get("coarse") or "").startswith("town_wall") or city):
            continue
        if room is None or e.get("dir_a") not in cb.SIDES:
            continue
        p, q = cb.corners_of(room, e["dir_a"])
        out.append((plan_to_world(p), plan_to_world(q)))
    return out


def wall_index(lines):
    index = {}
    for seg in lines:
        for i in range(int(math.floor(min(seg[0][0], seg[1][0]) / CELL)) - 1, int(math.floor(max(seg[0][0], seg[1][0]) / CELL)) + 2):
            for j in range(int(math.floor(min(seg[0][1], seg[1][1]) / CELL)) - 1, int(math.floor(max(seg[0][1], seg[1][1]) / CELL)) + 2):
                index.setdefault((i, j), []).append(seg)
    return index


def seg_dist(X, Y, seg):
    (px, py), (qx, qy) = seg
    dx, dy = qx - px, qy - py
    t = np.clip(((X - px) * dx + (Y - py) * dy) / (dx * dx + dy * dy), 0.0, 1.0)
    return np.hypot(X - px - t * dx, Y - py - t * dy)


def walls_near(index, g):
    """The wall segments a side's cells hold."""
    x1, y1 = g.xy(g.L, 0)
    out = []
    for i in range(int(math.floor(min(g.px, x1) / CELL)), int(math.floor(max(g.px, x1) / CELL)) + 1):
        for j in range(int(math.floor(min(g.py, y1) / CELL)), int(math.floor(max(g.py, y1) / CELL)) + 1):
            for seg in index.get((i, j), ()):
                if seg not in out:
                    out.append(seg)
    return out


def beside_walls(ps, segs):
    """Drop the pieces within WALL_BESIDE (and their own radius) of a wall segment. Returns (kept, dropped)."""
    if not ps or not segs:
        return ps, 0
    X, Y, R = np.array([p.x for p in ps]), np.array([p.y for p in ps]), np.array([p.wr for p in ps])
    bad = np.zeros(len(ps), bool)
    for seg in segs:
        bad |= seg_dist(X, Y, seg) < WALL_BESIDE + R
    keep = [p for p, b in zip(ps, bad) if not b or p.role in ("frame", "lintel", "mouth", "ford")]
    return keep, len(ps) - len(keep)


def wall_spans(g, segs):
    """The spans of the side's line within reach of a wall that closes beside it: no gap there is the fine pass's (T0, T8 hold the wall's word)."""
    if not segs:
        return []
    us = np.arange(0.25, g.L, 0.5)
    X, Y = g.xy(us, 0.0)
    near = np.zeros(len(us), bool)
    for seg in segs:
        near |= seg_dist(X, Y, seg) < WALL_BESIDE + 1.0
    return [(float(u - 0.25), float(u + 0.25)) for u, b in zip(us, near) if b]


def closes(p, k=None):     # k: the side's scale (FEAT.210: a room drawn smaller than its cell, its walls as low); a wall's stone with its courses (FIX.496). The file
    k = p.k if k is None else k     # FIX.505: the file flags it (CLOSES_BIT, census.far()): the client never hides it at a distance
    return p.h + p.cap >= chk.CLOSE_H * k and (p.lift <= 0 or p.role == "kit_wall") and p.role not in NONBLOCK_ROLES \
        and p.mesh not in sparse.MESHES      # FIX.496b: reeds, tufts and tree trunks are seen and walked through, whatever their height


def blocking_spans(ps, k=1.0):
    return [(p.u - p.ar, p.u + p.ar) for p in ps if closes(p, k)]


def side_gaps(g, ps, ground, ways, extra=(), kind=None):
    """The free spans of the side as T0 fills it (census.gaps_of(): the pieces' shadow; with `kind`, where they make no barrier, FIX.496b)."""
    return census.gaps_of(sys.modules[__name__], g, ps, ground, ways, extra, kind)[0]


def off_ways(g, ground, ways, p):
    """A filler a way keeps out of its place (its reach in a bridge's approach beside the side, which the gap rule does not exempt: FIX.411, the
    course of the North Bruinen's bank by 7014 A Natural Bridge) moved across the band, nearest its place first, to where no way holds it and,
    unless water may hold it, the land is dry; as it was where no place is free."""
    if not ways or not clear_ways([p], ways, ground)[1]:
        return p
    u, v0, wet = p.u, p.v, sw.wets([p])[0]
    for v in sorted(np.arange(g.lo + 0.4, g.hi - 0.4 + 0.01, 0.25), key=lambda v: (abs(v - v0), v)):
        p.v = float(v)
        p.x, p.y = g.xy(u, p.v)
        if not clear_ways([p], ways, ground)[1] and not (wet and sw.in_water(ground, np.array([p.x]), np.array([p.y]))[0]):
            return p
    p.v = v0
    p.x, p.y = g.xy(u, v0)
    return p


def inside_gap(g, p, a, b):
    """Filler `p` moved along the line so that its footprint (the larger of its half length and its radius) stays within its gap [a, b] where the
    gap is that wide: past a gap's end lies a piece that closes, or a way the gap rule exempts, which clear_ways() would drop it from (FIX.792:
    21902|21915's fence fillers reached 0.3 into a bridge's way and fell, the side's ends left open)."""
    reach = max(p.ar, p.wr)
    if b - a >= 2.0 * reach:
        p.u = min(max(p.u, a + reach), b - reach)
        p.x, p.y = g.xy(p.u, p.v)
    return p


def close_side(g, rng, kind, ps, ground, ways, counts, extra=(), whole=False):
    """T0 on one side: fillers into every gap of 0.9 or more, up to FILL_ROUNDS times. Returns (pieces, widest gap left)."""
    kind = sparse.closer_of(kind)                                           # FIX.496b: a gap is filled with a kind that closes, never reeds
    for attempt in range(FILL_ROUNDS):
        free, bridge, left = census.gaps_of(sys.modules[__name__], g, ps, ground, ways, extra, kind, attempt >= 2, whole)
        small = 0.6 ** attempt                                              # a filler the ground will not carry is tried again in smaller pieces
        wide = [(a, b) for a, b in free if b - a >= chk.GAP_MOST]
        if not wide and not bridge:
            return ps, left
        counts["filler_clusters"] += len(wide) + bool(bridge)
        fk = kind if attempt < 2 or SPEC[kind][5] is False or kind == "ruined_wall" else DEFAULT_KIND
        add = [off_ways(g, ground, ways, make(g, rng, fk if fk not in WALL_BOX_KINDS else DEFAULT_KIND, "filler", u, max(0.5, small), sw.dry_v(g, ground, u, v))) for u, v in bridge]     # FIX.496b: across a break
        for a, b in wide:
            if fk in WALL_BOX_KINDS and attempt == 0:                       # a wall's gap is closed by more wall (a ruin's by heaps of rubble); a second try, where the ground would not carry it, by single pieces
                add.extend(rubble_of(rng, p) if fk == "ruined_wall" else p for p in lay_stone_wall(g, rng, fk, a, b, "filler"))
                continue
            n = max(1, int(math.ceil((b - a) / (1.6 * small))))
            step = (b - a) / n
            for i in range(n):
                uc = a + step * (i + 0.5)
                piece = off_ways(g, ground, ways, inside_gap(g, make(g, rng, fk, "filler", uc, max(0.35, step + 0.6 * small), sw.dry_v(g, ground, uc, line(g, kind, uc))), a, b))
                piece.h = max(piece.h, FILL_H)      # FIX.496: a filler closes the gap it is laid in (a scree's or a bank's own pieces stand knee high)
                add.append(rubble_of(rng, piece) if fk == "ruined_wall" else piece)
        add, _ = clear_ways(add, ways, ground)
        add, _ = stand(ground, sw.over_water(add, ground))     # a hand's river rocks get their height before they stand (side_water.over_water())
        for p in add:       # FIX.496b: a filler the slope shrank (footing) stands FILL_H still: taller only buries its foot the deeper (T1)
            p.h = max(p.h, FILL_H) if p.mesh != "block" else p.h
        add, _ = clear_ways(add, ways, ground)
        add, _ = sw.out_of_water(add, ground)
        counts["filler_pieces"] += len(add)
        ps = ps + add
    return ps, census.gaps_of(sys.modules[__name__], g, ps, ground, ways, extra, kind)[2]


LETTER_OF = {name: letter for letter, name in sr.vocab.names(4).items()}


def opened_keys(edges, opened, letters):
    return census.opened_keys(LETTER_OF, edges, opened, letters)


GEM_HELD = "gem"      # the held reason of a closed side a gem in its socket draws itself (run(), sc_city.gem_keys())
CITY_DRAWN = "city"     # owners_before(): an outside drawer that is the city (its own sides, side_city.own_keys()): a key handed to it is listed in the header's `city`
CITY_LINES = ("closed", "void", "opening")      # the kinds of a city's own side whose line the city draws (a drawn portal into a space is its entrance only: no line)
OUTSIDE_HELD = ("model", st.ICON, GEM_HELD)      # held reasons whose drawer lays no stone in this pass (a way-in or building model, an instance's icon, a gem): side_stretches.plan()'s `outside`, owners of their stretch before any key of the pass


KIT_COURSE = {"natural": "crag", "worked": "building_back"}       # a kit family's course where its modules cannot stand (kit_course())


def kit_course(rec):
    """The course of kit record `rec` whose modules cannot stand clear of a way (side_kits.lay() []): a closed side with no exit keeps a wall
    (the coordinator, 2026-12-03: 11314 N / 11315 S), its family's course laid as any course, the ways cleared from it."""
    return {"blocker": KIT_COURSE.get(rec.get("family"), "building_back"), "by": "kit_course", "seed": rec.get("seed", 0)}


def kit_way_course(rec, door):
    """FIX.907 (Fable's seat: "the seat's side always closes"): the course of kit record `rec` of a way with a leaf whose modules cannot stand
    clear of a way (side_kits.lay() []): its family's course (KIT_COURSE) with the way's gap, the entrance's look refitted to that course
    (side_frame.entrance_look()), so the leaf hangs in a wall, never alone on open ground. kit_course()'s for a way."""
    kind = KIT_COURSE.get(rec.get("family"), "building_back")
    family = "rock" if kind == "crag" else "front"
    ent = dict(rec["entrance"])
    ent.update(fr.entrance_look(door, ent, family, None, kind, bool(rec.get("secret"))))
    return {"enclosure": {"kind": kind, "family": family, "by": "kit_course", "gaps": 1, "joins": [], "run": {"to_corner": True}},
            "entrance": ent, "by": "kit_course", "seed": rec.get("seed", 0)}


def leaf_way(world, e):
    """Whether edge `e` (a pair, or one face of a split way, its row's key in `edge`) is a way whose row has a leaf (leaf_row()): the seat's
    demand (FIX.907): its line is its own in the plan (owners_before()), its kit wall falls back to its course (candidates())."""
    row = (world.get("way_sides") or {}).get((e or {}).get("edge") or (e or {}).get("key"))
    return bool(row) and leaf_row(row)


def off_centres(ps, spans):
    """`ps` less the pieces whose centre lies in one of `spans` (u0, u1) along their side: a kit wall laid round a stretch another key owns
    (owners_before(); the coordinator's one rule, 2026-12-03: a module goes when its centre lies in the ceded span)."""
    return [p for p in ps if not any(a - 1e-6 <= p.u <= b + 1e-6 for a, b in spans)] if spans else ps


def free_line(key, rec, trimmed):
    """Whether record `rec` of `key` lays no course on its line: a free arch's enclosure (side_frame.free_arch(): no run either side, nothing to
    close) whose face no cave mouth trims (a trimmed face lays its course past the mouth's footprint). The one test the layer lays by and
    owners_before() plans by."""
    return fr.free_arch(rec) and key not in trimmed


def off_given(ps, spans):
    """`ps` laid round the stretches `spans` (u0, u1) another key owns (owners_before()): a kit module by its centre (off_centres()), any other
    piece by its reach, as round a plot model (side_small.off_spans())."""
    if not spans:
        return ps
    kit = [p for p in ps if p.role.startswith("kit_")]
    return off_centres(kit, spans) + sm.off_spans([p for p in ps if not p.role.startswith("kit_")], spans)


def built_wall(rec):
    """Whether kit record `rec` is a built room's own wall (a face of a roofed building: its `built`): the room's wall whatever stands outside
    it (a cave mouth's land, a plot's model: side_city.gem_keys()' 93651 south), never held for that outside drawer (B5: a body in the room
    does not see it; FIX.799 E4, 102652 S in a hut on 3032's mouth line)."""
    return rec.get("blocker") == sk.KIT and any((f or {}).get("built") and (f or {}).get("cause", "building") == "building" for f in (rec.get("faces") or {}).values())


def built(rec):
    """Whether side record `rec` lays a built line (side_stretches.plan_rank(): a built line owns a stretch before a heap course): a kit wall,
    or a course whose main kind SPEC lays as a line (a wall, a fence, a dry-stone or town wall, a palisade)."""
    if rec.get("blocker") == sk.KIT:
        return True
    body = sb.body_of(rec)
    kind = sb.MAIN.get(body) if body else rec.get("blocker") or (rec.get("enclosure") or {}).get("kind")
    return bool((SPEC.get(kind) or (False,) * 6)[5])


def prepare(world, edges, doc, ground, flat=(), bridges=()):
    """The records, frames and holds of every key run() lays, decided before any stone (FIX.793 S4b, option (A); ADR 0234): the context
    candidates() reads (a SimpleNamespace of this pass's state: world, by_key, sides, geos, ways, index, trimmed, taken, held, why ...).
    `flat`, `bridges`: run()'s."""
    sides, runs = dict(doc["sides"]), doc.get("runs") or {}
    fallen.load(sys.modules[__name__], world, edges)                      # FEAT.318: fallen fences, ruin courses by the record (never the words)
    edges = side_miniature.unbodied(world, [dict(e, kind="closed") if e.get("kind") == "void" else e for e in edges])      # FEAT.216: a miniature's own side at its rooms' scale
    by_key = {e["key"]: e for e in edges}
    touch = sc.forest_touch(world, edges) if flat else set()
    geos, ways, index, counts = {}, {}, {}, Counter()
    for b in bridges:
        index.setdefault((int(math.floor(b["cx"] / CELL)), int(math.floor(b["cy"] / CELL))), []).append(b)
    walls = wall_index(wall_lines(world, edges, sides))
    wall_extra, bridge_sides = {}, {}
    unproven = {}       # FIX.799 E4: {key: reason} of the holds whose proof fails (counted, not yet laid)
    own = sc_city.own_keys(world, edges) & set(world.get("city_own") or ()) if "city_own" in world else sc_city.own_keys(world, edges)     # the city draws its walls, gates and entrances itself: no piece, no frame, no gate here (S4b B6, S4c C5; a frame's storey: the land's answer too)
    interface = sc_city.interface_keys(world, edges) - {k for k, r in sides.items() if r.get("blocker") in (sk.KIT, cn.CANOPY)}     # beside a city: nothing at all (old builders stand down), never a building's kit wall or its way (S4b B11), nor a tree room's canopy (the city keeps only walls, gates and entrances: FEAT.67 S4c C4)
    gems = sc_city.gem_keys(world, edges) - own - interface
    gem_lines = {k for k in gems if by_key.get(k, {}).get("kind") in ("closed", "void")}       # a gem's closed lines: held by its spans (plots below)
    touching, framed_minis = side_miniature.touching(world, edges), world.get("mini_framed") or set()      # icon_keys() and held_keys() of one reading
    plots = dict({k: st.ICON for k, sid in touching.items() if sid in framed_minis}, **{k: GEM_HELD for k in gem_lines})      # FEAT.271 plot: lines a model on the land takes by spans (bake/side_takers.py)
    takers, taken, plot_spans = world.get("takers") or [], {}, {}      # taken: {key: the spans its taker stands on} of a line laid as a course past them
    city = own | interface | (gems - gem_lines); seated = {k: sid for k, sid in touching.items() if sid not in framed_minis}; deck = sm.deck_sides(bridges, edges) - city      # a bridge's sides along its deck: the bridge's parapet, drawn by its prop (side_small.deck_sides())
    made_fine, landed, held, why, lone, inside, unreached, laid_inside = set(), set(), {}, {}, {}, {}, set(), set()      # unreached: decision 9's model sides laid from their words; held: a side another drawer shows (K2: a twin's pieces, a town wall); inside: a building model's kit walls, seen from inside only
    over = world.get("over") or sm.model_rooms(world, edges)      # the rooms a model stands over (the whole table's: table_rooms()): no wall or course of their own
    buildings = world.get("buildings") or sm.building_of(over, edges)      # each model room's building (the whole table's: side_small.table_buildings()): its kit walls' inside_only rooms
    knobs = world.get("mouth_knobs") or set()      # the ways drawn as the small closed rock (side_small.mouth_knobs_of()): held "mouth" too
    model_boxes = sm.model_boxes(world, over, edges)      # the building models' drawn footprints (decision 9 by spans)
    mouth_laid, trimmed, entered = world.get("mouth_laid") or {}, {}, {}      # the cave mouths' footprints (mouth_seats.json `laid`, read once by the caller): held "mouth"; trimmed: a mouth's own face laid past its footprint only, {key: the spans of its line in it} (E21 rule 2); entered: such a face's planned record, its entrance row's (FIX.597)
    sides.update(sm.untwinned(sides, by_key, over, world.get("rooms"), world.get("mini_storeys")))
    closed_lines = stretches.closed_lines(world["rooms"], [e for e in edges if e.get("kind") in ("closed", "void") and not (e.get("exit_a") or e.get("exit_b"))])
    over_wall = {k: k for k, rec in sides.items() if rec.get("over_wall")}      # FIX.833 call D: a hand-closed face a one-way crosses: the way is the wall's marker        # a room beside it, whose twin side that was, lays its own (3857's wall by 116181 under its cottage)
    for key, rec in list(sides.items()):
        e = by_key.get(key)
        if key in city and e and not rec.get("same_as") and ("blocker" in rec or "entrance" in rec or sb.body_of(rec)):
            counts["city_sides_without_pieces"] += 1; continue
        if key in deck and e and not rec.get("same_as") and ("blocker" in rec or "entrance" in rec or sb.body_of(rec)):
            dg = geo_of(world, e, rec, runs)      # FIX.799 E4: proven by the deck's parapet spans along the line (side_small.deck_spans())
            if dg is None or not chk.holds_cover(sm.deck_spans(bridges, e, dg), dg.L):
                unproven[key] = "bridge"      # measured before any unproven side is laid (the coordinator: counts and views first)
            held[key] = "bridge"; counts["bridge_deck_sides"] += 1; continue
        if key in seated and e and key not in city and not side_miniature.kept(rec):       # FEAT.216 rule 3: the land lays only terrain along or inside a miniature; its own sides close it
            held[key] = side_miniature.HELD; counts["miniature_land_sides"] += 1; continue
        body = sb.body_of(rec)
        if key in flat and e and not rec.get("same_as") and ("blocker" in rec or "entrance" in rec or body):
            rec = sides[key] = sc.on_flat(world, e, rec, touch)      # S4 B1: no face on the final land, no exit either: a kind the flat closes
            counts["flat_recomposed"] += 1
        if e and key not in city and str(rec.get("coarse") or "").startswith("hand:") and not sm.up_tree(world, e):      # K2: the hand layer's raised land closes it, or nothing does
            g = sb.geo_of(sys.modules[__name__], world, e, sb.LAND[0])
            shut = g is not None and sb.land_closes(sys.modules[__name__], g, ground)
            if shut and not sb.face_shown(g, ground):      # P1.8: the hand's slope closes it by steepness alone: a ridge's foot rocks (sb.lay_foot())
                rec = sides[key] = dict(rec, foot=True)
                body = sb.body_of(rec)
            elif not shut and rec.get("fine"):      # S4b B7: the hand's ridge stands back from the side: the side's own fine course, as a ridge's (land_open_made_fine)
                rec = sides[key] = dict(rec, stands_back=True)
                body = sb.body_of(rec)
            else:
                landed.update({key} if shut else ())
                why.update({} if shut else {key: "hand_open"})
                continue
        if e and key not in city and rec.get("reason") == "kit_client" and sk.lone_face(world, e):      # S4 B2: one face's kit wall, its outer face plain (side_kits.lone_face())
            e = sk.lone_face(world, e)
            key, rec = e["key"], sk.record(world, e)
            sides[key], lone[key] = rec, e["edge"]
        elif e and key not in city and rec.get("reason") == "kit_client" and e.get("kind") in ("closed", "void") and sk.decide(world, e) == "lay":      # FIX.799 E4: its own kit wall (a twin's record of a side another drawer holds: 102652 S under 3032's mouth); stretches.plan() owns the line
            rec = sides[key] = sk.record(world, e)
        e = sk.lone_face(world, e, way=True) or e if e and rec.get("lone") and rec.get("blocker") == sk.KIT else e     # S4b B11: one face's wall (side_compose)
        reach, model_taken = None, []
        if e and not rec.get("same_as") and ("blocker" in rec or "enclosure" in rec) and any(r in model_boxes for r in sm.rooms_of(e)):
            g0 = geo_of(world, e, rec, runs)        # decision 9 by spans: the drawn model holds the line only where it closes it (T4's rule)
            if g0 is not None:
                model_taken = sm.model_spans(model_boxes, e, g0)
                covered = chk.holds_cover(model_taken, g0.L)
                reach = {(r, d): covered for r, d in ((e.get("a"), e.get("dir_a")), (e.get("b"), e.get("dir_b"))) if r}
        if e and not rec.get("same_as") and sm.under_model(e, rec, over, inside, key, reach, unreached):    # a way-in model stands over the room: it is its outside
            if not sm.model_unseen(world, e, over, rec):
                held[key] = "model"
                counts["model_room_sides"] += 1
                continue
            rec = sides[key] = sk.inside_record(world, e)      # B5 (side_checks.holder_stands()): the model is taken off with the body inside: its kit wall, seen from inside only
            inside[key] = sorted(r for r in sm.rooms_of(e) if r in over)
            laid_inside.add(key); counts["model_sides_laid_inside"] += 1
        elif key in unreached and model_taken:
            taken[key] = model_taken            # laid from its words past the spans the drawn model stands on
        spans = sm.face_spans(e, rec, mouth_laid, ground, lambda: geo_of(world, e, rec, runs), chk.GAP_MOST) if e and not rec.get("same_as") else None
        if spans is not None:       # E21 rule 2: a mouth's own face held over its footprint only; past it its course (no frame, no doorway)
            entered[key] = rec      # FIX.597: its header row stays (type "model": the model holds the door), or the client read the door's face as a secret's whole wall
            sides[key] = rec = {k: v for k, v in rec.items() if k != "entrance"}; trimmed[key] = spans; counts["mouth_sides_trimmed"] += 1
        if e and (mouth_laid or knobs) and not rec.get("same_as") and key not in trimmed and not built_wall(rec) and sm.under_mouth(e, mouth_laid, sm.mouth_ends(world, e), ground.west, ground.north, knobs):
            hold = sm.mouth_hold(e, mouth_laid, knobs, sm.mouth_ends(world, e), ground, lambda: geo_of(world, e, rec, runs))      # FIX.799: proven by the spans the mouth's land stands on
            if hold is None or chk.holds_cover(*hold):
                held[key] = sm.KNOB if hold is None else "mouth"; counts["mouth_sides"] += 1      # FEAT.224 E12: the mouth's land (its lip on the side line) is that side's rock
                plot_spans.update({} if hold is None else {key: (hold[0], round(hold[1], 3))}); continue
            trimmed[key] = hold[0]; counts["mouth_sides_coursed"] += 1      # FIX.799: the mouth's land closes only part of the line: the side's course past it (E21 rule 2's one path)
        if e and rec.get("plate") and "blocker" in rec and not rec.get("same_as"):      # FIX.799 E4: a plate's course is no "kit builders'" hold the client never honoured: its kit wall where the kit lays, else its course
            rec = sides[key] = sk.record(world, e) if sk.decide(world, e) == "lay" else {k: v for k, v in rec.items() if k != "plate"}
            counts["plate_sides_laid"] += 1
        if not e or rec.get("same_as") or not ("blocker" in rec or "entrance" in rec or body or key in trimmed):
            held.update({key: sh.OPEN} if rec.get("reason") == sh.OPEN else {}); continue      # FEAT.271 1b: a town side the bake leaves open: no old builder's wall there
        g = sb.geo_of(sys.modules[__name__], world, e, body) if body else geo_of(world, e, rec, runs)
        if g is None and body:
            why[key] = "indoor_body"            # K2: a body's side of a room under the ground or indoors: the room's own walls (S4b B2)
        if g is None or ("entrance" in rec and rec.get("frame") == "plate" and portals.laid_apart(world, e)):
            if "entrance" in rec:
                counts["entrances_without_frame"] += 1                      # a plate room's or a local space's: the kit builders' (P1.6, P1.7)
            continue
        if body and not inside_box(ground, *g.xy(g.L / 2.0, 0.0)):
            counts["coarse_outside_box"] += 1
            continue
        if key in plots:        # a model on the land takes the spans it stands on; the line is held whole only where they close it (T4)
            spans = st.spans_on(g, takers)
            plot_spans[key] = (spans, round(g.L, 3))
            if chk.holds_cover(spans, g.L) and rec.get("blocker") != sk.KIT:      # a building's own kit wall stays its own, whatever stands outside it (side_city.gem_keys(): 93651 south)
                held[key] = plots[key]; counts["plot_sides_held"] += 1; continue
            taken[key] = spans; counts["plot_sides_coursed"] += 1
        if "entrance" in rec and e.get("bent") and (wall := stretches.wall_over(world, closed_lines, e)):
            over_wall[key] = wall; held[key] = OVER_WALL; counts["bent_ways_over_walls"] += 1; continue      # FIX.833 call A: the wall stands, the way is its marker
        geos[key] = g
        if "entrance" in rec:
            ways[key] = corridor_of(g, rec, e, sm.scale_of(world, e))          # FEAT.210: a room drawn smaller than its cell has its ways at its scale
    framed_lines = stretches.closed_lines(world["rooms"], [by_key[k] for k in ways if k in by_key])
    for e in world.get("storey_edges") or edges:        # FIX.833 call A widened (hole 2c): a bent way that lays nothing yields to another room's drawn face
        k = e["key"]
        if e.get("bent") and (e.get("exit_a") or e.get("exit_b")) and k not in ways and k not in over_wall and (wall := stretches.wall_over(world, closed_lines, e) or stretches.wall_over(world, framed_lines, e)):
            over_wall[k] = wall; held.setdefault(k, OVER_WALL); counts["bent_ways_over_walls"] += 1
    ways.update(flagged_ways(world, world.get("storey_edges") or edges, ways, set(over_wall)))      # FIX.833 hole 2: every other flagged exit's window
    for w in ways.values():
        index.setdefault((int(math.floor(w["cx"] / CELL)), int(math.floor(w["cy"] / CELL))), []).append(w)
    counts["city_sides"] = sum(1 for k in city if by_key.get(k, {}).get("kind") in ("closed", "void", "opening"))
    # A gem's closed sides are the gem's to show (gem_keys(): its walls, hedge and gates), so held "gem", as a twin's or a model's: listed in the
    # header, the client's one drawer is the bake's. Left out of every list they were no record at all (FIX.775: 117986 north by gem.bree).
    counts["plot_sides_unlaid"] = sum(1 for k in plots if k not in plot_spans)     # a plot line with no record or frame on the land: nothing to lay, no hold
    counts["gem_sides"] = sum(1 for k in held if held[k] == GEM_HELD)
    materials = sb.wall_materials(sys.modules[__name__], world, [e for e in edges if e["key"] not in city])
    pieces, failures = {}, {t: [] for t in FAILURES}
    by_kind, by_role, bodies = Counter(), Counter(), {}
    to_outside, handed, joined = {}, {}, {}       # FIX.793: {key: lattice spans of its line a drawer outside the pass owns}; {key held whole for such a drawer: the drawer's key}; {key: line} the keys whose courses stand on one line together (owners_before(), side_stretches.one_lines())
    towered, tower_gate, gate_yield = {}, frozenset(), frozenset()      # a gate tower's footprint (city_ring.plan_ring(), set by run()): spans the side lays round; the gate side's keys; the sides under a stone ring's gate
    return types.SimpleNamespace(**{k: v for k, v in locals().items() if k not in ("e", "key", "rec", "body", "g", "spans", "dg", "g0", "reach", "model_taken", "covered", "shut", "hold", "wall", "w", "b", "touching", "framed_minis")})


def candidates(c, key, given=()):
    """FIX.793 S4b, option (A) (ADR 0234; the coordinator's condition 1): key `key`'s candidate stones, a pure function of the context `c`
    (prepare()) and the spans `given` (u0, u1) of its line another key owns (side_stretches.plan()): seeded by its key (seed_of(key, "pieces")),
    the same inputs give the same stones. It never writes `c` (no side's pieces, records, frames, counts or holds): it returns {"stones", "rec"
    (the record it laid by: a retry's), "g" (its frame: a fine band's, a vacated cell's), and the side outputs run() commits for the keys
    plan() keeps: "counts", "failures", "wall_extra", "over_ways", "small_gaps", "by_kind", "by_role", "why", "held", "landed", "made_fine",
    "bodies", "bridge"}. Laid round `given`, a plot model's or a mouth's spans (`taken`, `trimmed`) and a gate tower's footprint
    (`c.towered`), its own retries (a foot's rocks, a fine course, a vacated cell, a kit wall's course) inside. side_kits.LOOKS is an interning
    table (side_kits.look_of(): a look row's index, the same row the same index), not a decision."""
    world, by_key, ground, index, trimmed, taken = c.world, c.by_key, c.ground, c.index, c.trimmed, c.taken
    out = {"rec": c.sides[key], "g": c.geos[key], "stones": [], "counts": Counter(), "failures": {t: [] for t in FAILURES}, "wall_extra": [],
           "over_ways": {"over": {}, "twin": {}}, "small_gaps": {}, "by_kind": Counter(), "by_role": Counter(), "why": {}, "held": {}, "landed": set(),
           "made_fine": set(), "bodies": {}, "bridge": {}}
    counts, failures, by_kind, by_role, why, held, landed, made_fine = (out[k] for k in ("counts", "failures", "by_kind", "by_role", "why", "held", "landed", "made_fine"))
    yielded = list(given) + list(c.towered.get(key, ()))      # the stretches another drawer owns: plan()'s owners, a gate tower's footprint
    retried = False
    while True:
        rec, g = out["rec"], out["g"]
        small = None if key in trimmed or key in taken else sm.lay(sys.modules[__name__], world, by_key.get(key) or {"key": key, "a": key.split(":")[0]}, g, rec, ground, corridors_near(index, *box_of(g)), counts, failures, world.get("models") or frozenset(), kit_clear := [], out["small_gaps"], out["over_ways"])
        if small is not None:       # FEAT.210: a room drawn smaller than its cell: its side on its own rectangle, at its scale (bake/side_small.py)
            laid, how = sm.settle(sys.modules[__name__], g, rec, small[0], small[1], ground, counts)     # every piece of a closed side fell: the land, the water, or its reason (K2)
            laid = off_given(laid, yielded); kit_clear += yielded      # FIX.793 S4b: a small room's side laid round a stretch another key owns, as any side
            out["stones"], out["wall_extra"] = laid, sw.wet_spans(g, ground) + kit_clear; by_kind[small[1]] += len(laid); by_role.update(p.role for p in laid)
            landed.update({key} if how == "land" else ()); held.update({key: how} if how == "water" else {}); why.update({key: how} if how == "small_room" else {})
            out["unframed"] = bool(counts["frames_unstood"])      # FIX.833: side_small.lay_at() asked side_frame.frame_stands() on its room-unit side
            break
        if rec.get("blocker") == sk.KIT:       # the cave kit's modules (bake/side_kits.py, S3.3 B1) stand as laid: closed by themselves, on the lowest ground
            out["wall_extra"] = []
            ps = sk.lay(sys.modules[__name__], g, rec, ground, index, out["wall_extra"], out["over_ways"], lambda w, e=by_key.get(key) or {"key": key}: sm.same_place(world, e, w), lambda w, e=by_key.get(key) or {"key": key}: sm.storey_apart(world, e, w)); counts["kit_left_for_ways"] += not ps; by_kind[sk.KIT] += len(ps); by_role.update(p.role for p in ps)
            stood = bool(ps)
            out["stones"] = off_given(ps, yielded); out["wall_extra"].extend(yielded)     # FIX.793 S4b: a module whose centre stands on a stretch another key owns is not this wall's
            if not stood and "entrance" not in rec and key in by_key and not retried:      # FIX.799 E4: a closed kit wall that cannot stand clear of a way is no hold: its course, the way cleared (11314 N / 11315 S)
                retried = True; out["rec"] = kit_course(rec); counts["kit_walls_coursed"] += 1
                continue
            if not stood and "entrance" in rec and key in by_key and not retried and leaf_way(world, by_key[key]):      # FIX.907: a leaf's seat closes: its course with the way's gap
                retried = True; out["rec"] = kit_way_course(rec, by_key[key].get("door")); counts["kit_leaf_ways_coursed"] += 1
                continue
            break
        rng = random.Random(seed_of(key, "pieces"))       # FIX.792: one course on the support surface `ground` (bake/support.py): the drawn land alone
        land_closed = fine_land = land_part = False
        fine = None
        near = [w for w in corridors_near(index, *box_of(g)) if not sm.way_unseen(world, by_key.get(key) or {"key": key}, w)]      # B5 gaps: no way of a room not drawn with it (a house's door over its cellar)
        label = rec.get("blocker")
        if sb.body_of(rec):
            body = sb.body_of(rec)
            material = c.materials[str(by_key[key].get("coarse"))][0] if body == "town_wall" else ""
            land_closed = body in sb.LAND and sb.land_closes(sys.modules[__name__], g, ground)
            land_part = land_closed      # FIX.496: the land closes most of the side; the rest is closed by pieces (T0 on the spans the land leaves walkable)
            fine_land = body in sb.LAND and not land_closed          # the ridge stands back: nothing closes this side, so it is a fine blocker (T0)
            if fine_land:
                made_fine.add(key)
                counts["land_open_made_fine"] += 1
                g = out["g"] = sb.fine_geo(sys.modules[__name__], world, by_key[key], g)     # S4b B9: a fine course's band, not the body's mass
                shape = scree.shape(g, ground) if rec.get("fine") == "scree" else "rise"; fine = rec.get("fine_open") if shape != "rise" and rec.get("fine_open") else rec.get("fine"); ps = lay_course(g, rng, fine or sb.MAIN[body], 0.0, g.L); ps = scree.to_rim(g, ps, ground) if shape == "dip" else ps     # side_scree: the side's own kind where the land beyond is level or dips; on a drop, at the rim
            else:
                footed = land_closed and not sb.face_shown(g, ground)       # P1.8: a slope the land closes by steepness alone shows nothing: rocks at its foot
                ps = sb.lay_foot(sys.modules[__name__], g, rng, body, ground) if footed else [] if land_closed else sb.lay(sys.modules[__name__], g, rng, by_key[key], body, material)     # a cut face shows the land: nothing laid
                counts["land_closed_no_pieces"] += 1 if land_closed and not footed else 0
                counts["foot_sides"] += 1 if footed else 0
            main_kind, label = fine or sb.MAIN[body] if fine_land else sb.MAIN[body], "coarse:" + body
            if material:
                main_kind = sb.WALL_MAIN[material]
                out["bodies"][key] = body + ":" + material
                counts["coarse_town_wall_" + material] += 1
            else:
                out["bodies"][key] = body
            counts["coarse_" + body] += 1
        elif "blocker" in rec:     # a room up a tree's side is its canopy at the platform; the drop closes it (bake/side_canopy.py, S3.1)
            if key in taken and rec["blocker"] != cn.CANOPY and rec.get("by") != "town_edge":
                rec = out["rec"] = st.yard(rec)      # a plot's course: one built line past the model's spans (side_takers.yard())
                counts["plot_yards"] += 1 if rec.get("yard") else 0
            if rec["blocker"] == cn.CANOPY:     # the platform where the game draws it now (heights.json's stand, which the plan's floors only foresaw)
                at = cn.platform_of(world, sc.faces_of(world, by_key[key]))
                rec = dict(rec, platform=round(at[1], 3)) if at else rec
            ps, land_closed = (cn.lay(sys.modules[__name__], g, rng, rec, ground), True) if rec["blocker"] == cn.CANOPY else \
                (sb.lay_hedge(sys.modules[__name__], g, rng, by_key[key]), land_closed) if rec.get("by") == "town_edge" and rec["blocker"] == "hedgerow" else \
                (lay_side(g, rng, rec, bool({by_key[key].get("a"), by_key[key].get("b")} & set(world.get("unframed") or ()))), land_closed)     # a town's stated hedge: the town wall's dense hedge on its bank (S4c C5)
            main_kind = rec["blocker"]
        else:
            main_kind = rec["enclosure"]["kind"] if rec["enclosure"]["kind"] in SPEC else DEFAULT_KIND
            ps = [] if free_line(key, rec, trimmed) or key in c.gate_yield else lay_course(g, rng, main_kind, 0.0, g.L, "enclosure") if key in trimmed else fr.lay_enclosure(sys.modules[__name__], g, rng, rec)      # FIX.765: under a stone ring's gate the side lays no enclosure course (city_ring.plan_ring()'s gate_yield): the gate is its wall
        by = Counter()
        ps = sm.off_spans(ps, list(trimmed.get(key, ())) + list(taken.get(key, ())) + yielded)        # E21 rule 2: nothing over a mouth's footprint (its land and inset are the way in); nor where a plot's model stands; nor on a stretch another drawer owns (FIX.793 S4b)
        segs = walls_near(c.walls, g) if ("blocker" in rec and label == rec["blocker"]) else []     # an opening's own enclosure is the wall's gate, it stays
        ps = sw.nudge_dry(g, ps, ground, counts)                       # T9: a piece the water holds moves to the dry land of its band
        ps, cleared = clear_ways(ps, near, ground, by)
        counts["cleared_for_ways"] += cleared
        ps, dropped = stand_across(g, ground, ps, counts)
        counts["dropped_by_footing"] += dropped
        ps, cleared = clear_ways(ps, near, ground, by)      # a piece grown on a slope may have reached into a way
        counts["cleared_for_ways"] += cleared
        ps, wet = sw.out_of_water(sm.off_rows(ps, sm.own_rows(world.get("building_laid"), by_key.get(key) or {"key": key}, world.get("course_faces")), ground, counts), ground)      # T9: no block, bush or rock in the water; FIX.539: none on a building's footprint
        counts["dropped_in_water"] += wet
        ps, beside = beside_walls(ps, segs)                 # a town or city wall closes beside it: it is the wall, no bushes and rocks next to it
        counts["beside_walls"] += beside; counts["sides_beside_walls"] += 1 if beside else 0
        extra = wall_spans(g, segs) + (sw.wet_spans(g, ground) if main_kind not in sw.HAND_WET_KINDS else []) + list(trimmed.get(key, ())) + list(taken.get(key, ())) + yielded
        out["wall_extra"] = extra
        if by["bridge"]:
            counts["bridge_pieces_cleared"] += by["bridge"]
            counts["bridge_sides"] += 1
            out["bridge"][key] = by["bridge"]
            if (rec.get("by") or (rec.get("enclosure") or {}).get("by")) in ("words", "closure"):
                counts["bridge_readings_ignored"] += 1          # a reading or the words closed here with something the bridge's way cannot have
        ps, left = close_side(g, rng, main_kind, ps, ground, near, counts, extra, rec.get("by") == "hand" or bool(fine_land and fine and fine == rec.get("fine_open"))) if (not land_closed or land_part) and not fr.free_arch(rec) else (ps, 0.0)   # a free arch: nothing to close (MAPEDIT.807)
        ps = stack_walls(g, ps)       # FIX.396: the courses over the wall stones
        ps, wet = sw.out_of_water(ps, ground)              # T9 again: an upper or fallen stone may lean or lie past the base, into the water
        counts["dropped_in_water"] += wet
        if left >= chk.GAP_MOST and fine_land:       # a ridge side the land does not close and the pieces cannot (footing, water): left to the land, as before, with no loose line
            ps, land_closed, left = [], True, 0.0
            made_fine.discard(key)
            counts["land_open_unfillable"] += 1
        if left >= chk.GAP_MOST and (not land_closed or land_part):       # raised land closes a ridge or cliff side where it is unwalkable; the rest is T0's (FIX.496)
            failures["T8" if "entrance" in rec else "T0"].append((key, round(left, 2)))
        framing = "entrance" in rec and rec.get("blocker") != cn.CANOPY and (side_miniature.course_gate(by_key[key]) or not sb.under_model(key, counts, world.get("models") or frozenset()))      # FIX.381: a way-in model (the openings') is the frame; the course runs either side; a course gate's own frame (FIX.569: the hut stands behind)
        if framing and not fr.frame_stands(rec, ps, land_closed):
            out["unframed"] = True; counts["frames_unstood"] += 1      # FIX.833: no course of its own beside the way: no frame, the way is open (commit() writes its record)
        elif framing:
            fp, tags = fr.frame_pieces(sys.modules[__name__], g, rng, fr.as_laid(rec, by_key[key].get("door"), main_kind), main_kind)
            fp, _ = stand(ground, fp)
            fp, _ = clear_ways(fp, [w for w in near if w["key"] != key], ground)       # a frame post never stands in another exit's way
            fp, _ = sw.out_of_water(fp, ground)
            ps = ps + fp
            for t in tags:
                counts["entrance_" + t] += 1
            counts["entrances"] += 1
        for p in ps:
            by_kind[label or "enclosure:" + main_kind] += 1; by_role[p.role] += 1
        if not ps and sm.up_tree(world, by_key[key]):
            why[key], land_closed = "aloft_unlaid", False      # K2: no leaf stood on a tree room's side: its own canopy keeps it (FEAT.210's tree part)
        elif not ps and not land_closed and ("blocker" in rec or sb.body_of(rec) not in sb.LAND + ("",)):       # K2: every piece fell (footing on a steep band, the water, a town wall beside it)
            land_closed = sb.land_closes(sys.modules[__name__], g, ground)
            if land_closed and not beside and not retried and sb.body_of(rec) in ("", "forest", "marsh") and not sb.face_shown(g, ground):
                retried = True      # P1.8: the slope closes it with no face to show it: a ridge's foot rocks on its band (sb.lay_foot()), never a built run's (a town wall, a ruin)
                out["rec"] = dict(rec, foot=True)
                counts["emptied_footed"] += 1
                continue
            if not land_closed and not beside and rec.get("fine") and not retried and sb.body_of(rec) in ("forest", "marsh"):
                retried = True      # S4b B7: a band wholly under water: the side's own fine course (a shore's), laid as a ridge's that stands back
                out["rec"] = dict(rec, stands_back=True)
                counts["emptied_made_fine"] += 1
                continue
            if not land_closed and not beside and not retried and faces_vacated(world, by_key[key], cb.SIDES):   # FIX.442: it faces plain land
                retried = True; counts["vacated_relaid"] += 1; out["g"] = sb.sub(sys.modules[__name__], g, VACATED_IN, VACATED_IN + g.span())
                continue
            if not land_closed:
                held.update({key: "wall"} if beside else {}); why.update({} if beside else {key: "emptied"})
        if land_closed and not ps:          # MAPEDIT.523: the land closes it; it is the land's where a cut face shows it, else no foot rock stood (P1.8)
            landed.update({key} if sb.face_shown(g, ground) else ())
            held.update({key: "wall"} if beside and not sb.face_shown(g, ground) else {})        # the town wall beside it took its foot rocks: the wall shows it
            why.update({} if sb.face_shown(g, ground) or beside else {key: "foot_unlaid"})
        out["stones"] = ps
        break
    if key in c.tower_gate:     # FIX.540: on a gate tower's side the tower is the wall: the side keeps its kit door alone (city_ring.in_tower())
        kept = [p for p in out["stones"] if p.role == "kit_door"]
        counts["ring_tower_cleared"] += len(out["stones"]) - len(kept)
        if out["stones"] and not kept:
            why.setdefault(key, "gate tower")
        out["stones"] = kept
    out["stones"], fell = ss.unrested(out["stones"])      # FIX.792: no upper course over a stone its own passes dropped (a way's, the water's)
    counts["stones_unrested"] += fell
    out["ways_on"] = exempt_spans(out["g"], [w for w in corridors_near(index, *box_of(out["g"])) if w.get("key") != key])      # the ways across its line (an exit's, a bridge's): open floor, never a gap (its gap check's exemption; owners_before()'s proof)
    return out

def behind_instance(c, key):
    """Whether a miniature or an instance (a space or place, with its logo or entrance front) stands behind key `key`'s side (ADR 0234; the
    user, 2026-12-03: "there might be a miniature or instance logo behind. In this case the miniatore or instance should always take ownership
    though"): a miniature's land side (side_miniature.held_keys(), its building's kit wall or canopy laid), a frame miniature's plot round its
    icon or model (side_miniature.icon_keys()), a gem's line (side_city.gem_keys()), a miniature's open front (side_small.is_front()), a way-in
    model (side_bodies.model_of()) or a portal into a space. The first rank of side_stretches.plan(): it owns its stretch whatever else lays there."""
    e = c.by_key.get(key) or {}
    return key in c.seated or key in c.plots or key in c.gems or sm.is_front(e) or bool((e.get("portal") or {}).get("space")) \
        or bool(sb.model_of(key, c.world.get("models") or frozenset()))


def owners_before(c, stones, recs, ringed=frozenset(), quiet=frozenset(), extras=None):
    """FIX.793 S4b, option (A) (Fable's review; the coordinator's call 2026-12-03; ADR 0234): the owner of every stretch two keys would lay,
    decided before anything is laid, on the keys' candidate stones (candidates(), `stones` {key: stones}: their standing cover, after footing,
    water, the ways and the mouth's and plots' spans) and records (`recs`, the records they laid by): side_stretches.plan(), a miniature or
    instance behind first (behind_instance()), then the ring where it is a line's closure (`ringed`, city_ring.place_rings()), then
    plan_rank(). A key owns nothing where its candidates stand nothing (side_stretches.bare()). Returns (ceded {key: plan()'s rows (lo, hi, owner)}, given
    {key: side spans (u0, u1) it lays round: candidates(c, key, given)}, whole {keys ceded their whole stretch: not laid, held `stretch`}).
    `quiet`: the keys whose candidates stand nothing and name no drawer (every stone fell: emptied, no foot rock, no leaf): where the other
    keys' candidates close the line (covered() at COVER_MOST) such a key is held `stretch` too, never left on a reason no drawer proves.
    `extras` {key: the side spans (u0, u1) its candidate's gap check counted closed with no stone of its own (water, a town wall beside it, a
    mouth's or plot's span) or open floor (a way across it: an exit's, a bridge's)}: part of its proof (covered()'s `extra`), kept in its wall_extra for unproven_holds().
    Nothing laid is ever taken away (verify()'s T10 asserts one course a stretch)."""
    rooms = c.world["rooms"]
    together = stretches.drawn_together(c.world, sm.seen_inside(c.world, sm.whole_buildings(c.inside, c.buildings), c.laid_inside))
    outside = {k: why for k, why in c.held.items() if why in OUTSIDE_HELD and k in c.by_key and k not in stones}      # FIX.793: drawers outside the pass own their stretch first (the owner rule)
    outside.update({k: CITY_DRAWN for k in c.own if k in c.by_key and k not in stones and c.by_key[k].get("kind") in CITY_LINES})      # the city draws its own walls and gates (S4b B6)
    eo = stretches.edges_of(c.by_key, {k: () for k in list(stones) + sorted(outside)})
    spared = {k: stretches.bare(rooms, eo[k], stones[k]) for k in stones if k in eo}
    planned = dict({k: c.sides.get(k) or {} for k in outside if k in eo}, **{k: recs[k] for k in stones if k in eo})
    c.joined = joined = stretches.one_lines(rooms, eo, stones)      # FIX.934 slice 1d: two lines one course stands on (a room thinner than its course) are one line
    lines = stretches.Lines(rooms, eo, joined)      # every key's line read once (others(), covered())
    counts = c.counts; counts["thin_lines_joined"] += len(joined)
    rows = stretches.plan(rooms, eo, planned, built, spared, together, lambda k: (behind_instance(c, k), k in ringed, leaf_way(c.world, eo[k])), outside, joined)      # FIX.907: a leaf way's line is its seat's, after a miniature or instance and the ring
    given, whole, extras = {}, set(), extras or {}

    def own(key):       # the spans its own record leaves closed by no stone, on its line (lattice units)
        return stretches.to_line(c.geos[key], rooms, eo[key], extras.get(key) or ())
    for key in sorted(rows):
        rec, e = c.sides[key], eo[key]
        spans = stretches.spans_of(rows[key])
        ln = stretches.line_of(rooms, e, joined)
        left = stretches.minus(stretches.minus([(ln[1], ln[2])], spared.get(key, [])), stretches.merged(spans)) if ln else [(0.0, 1.0)]      # what it would lay of its own past its owners'
        drawer, share = stretches.outside_of(rows[key], outside)
        if share and ("entrance" in rec or leaf_way(c.world, e)):       # a way is its door's (its frame, its leaf's seat: FIX.907), whoever draws the line round it
            rows[key] = [r for r in rows[key] if r[2] not in outside]
            spans = stretches.spans_of(rows[key])
            drawer, share = None, []
            if not spans:
                del rows[key]
                continue
            left = stretches.minus(stretches.minus([(ln[1], ln[2])], spared.get(key, [])), stretches.merged(spans)) if ln else [(0.0, 1.0)]
        if share:
            c.to_outside[key] = share       # spans an outside drawer closes: never the pass's T0 (unclosed())
        if drawer and sum(b - a for a, b in left) <= stretches.LEAST and sum(b - a for a, b in stretches.minus(spans, share)) <= stretches.LEAST \
                and "entrance" not in rec and key not in ringed:
            whole.add(key); c.handed[key] = drawer; c.counts["outside_sides_held"] += 1      # held for its owner's drawer: the reason is the plan's owner's
            if outside[drawer] != CITY_DRAWN:
                c.held[key] = outside[drawer]       # else listed with the city's own sides (run()'s `city`)
            c.wall_extra[key] = sorted(stretches.on_side(c.geos[key], rooms, e, spans) + list(extras.get(key) or ()))
            c.counts["stretch_sides_ceded"] += 1
            continue
        all_of = sum(b - a for a, b in left) <= stretches.LEAST and stretches.covered(rooms, eo, stones, key, chk.COVER_MOST, c.ways, own(key), joined, lines)      # nothing of its own, and the others' cover closes its line (the bar unproven_holds() proves it by)
        if all_of and "entrance" not in rec and key not in ringed:
            whole.add(key); c.held[key] = stretches.HELD; c.counts["stretch_sides_held"] += 1
            c.wall_extra[key] = sorted(stretches.on_side(c.geos[key], rooms, e, spans) + list(extras.get(key) or ()))
        else:
            given[key] = stretches.on_side(c.geos[key], rooms, e, spans)
        c.counts["stretch_sides_ceded"] += 1
    for key in sorted(quiet - set(rows)):
        e = eo.get(key)
        ln = stretches.line_of(rooms, e, joined) if e else None
        theirs = stretches.others(rooms, eo, stones, key, joined, lines) if ln else []
        if sum(b - a for a, b in stretches.spans_of(theirs)) > stretches.LEAST and "entrance" not in c.sides[key] and key not in ringed and stretches.covered(rooms, eo, stones, key, chk.COVER_MOST, c.ways, own(key), joined, lines):
            whole.add(key); c.held[key] = stretches.HELD; c.counts["stretch_sides_held_bare"] += 1      # another key's course stands on its line: a hold names its drawer
            rows[key] = theirs; c.wall_extra[key] = sorted(stretches.on_side(c.geos[key], rooms, e, stretches.spans_of(theirs)) + list(extras.get(key) or ()))
    return {k: v for k, v in rows.items() if k in whole or k in given}, given, whole


def commit(c, key, out):
    """Writes key `key`'s candidate `out` (candidates()) as laid: its stones, record, frame and side outputs into the pass's state `c`. The
    one writer of a key's pieces in run()."""
    c.pieces[key], c.sides[key], c.geos[key] = out["stones"], fr.unframed(out["rec"]) if out.get("unframed") else out["rec"], out["g"]      # FIX.833: a way whose side does not close stands no frame (side_frame.frame_stands())
    c.counts.update(out["counts"]); c.by_kind.update(out["by_kind"]); c.by_role.update(out["by_role"])
    for t, fs in out["failures"].items():
        c.failures[t] += fs
    c.wall_extra[key] = out["wall_extra"]
    for part in ("over", "twin"):
        c.over_ways[part].update(out["over_ways"].get(part) or {})
    c.small_gaps.update(out["small_gaps"]); c.why.update(out["why"]); c.held.update(out["held"]); c.landed.update(out["landed"])
    c.made_fine.update(out["made_fine"]); c.bodies.update(out["bodies"]); c.bridge_sides.update(out["bridge"])


def run(world, edges, doc, ground, flat=(), bridges=(), lips=(), steps=(), memo=None):
    """The whole pass. Returns a result dict: pieces (list of Piece with .edge), counts, failures (T0/T1/T3/T7/T8), and `sides`, the records laid.
    `flat`: edge keys closed_sides opened after the composition (opened_keys(): the final land shows no face there, and still no exit crosses):
    each is re-composed on the flat (side_compose.on_flat(): no face kind) and laid like any other, counted in counts["flat_recomposed"] (S4 B1).
    `bridges`: bridges_of(): their ways stay clear of any piece taller than 0.2, whatever side or reading asked for one (T9).
    `lips`: surface.json's `lips` (bake/ridge_lips.py): tall crags along the step under a ridge's or cliff's crest, each lip a pseudo side "lip:<id>".
    FIX.793 S4b, option (A) (ADR 0234): candidates, then owners. Every key's candidate stones first (candidates(): pure, seeded by its key, no
    stone written), the rings' too (city_ring.plan_ring(): its gate towers' footprints known before, tower_spans()); then where each ring
    stands (city_ring.place_rings()) and the owner of every stretch (owners_before(): side_stretches.plan() on the candidates' cover); then each
    owner's stones are written (commit()), a key that cedes part of its line laid by candidates() round that part. Nothing laid is taken away.
    `memo`: a bake.side_keys.Memo: each key's candidates from the piece store where nothing it reads changed (the same stones, computed once)."""
    c = prepare(world, edges, doc, ground, flat, bridges)
    P = sys.modules[__name__]
    edges, by_key, sides, geos, pieces, held, why, counts = c.edges, c.by_key, c.sides, c.geos, c.pieces, c.held, c.why, c.counts
    c.over_ways, c.small_gaps = {"over": {}, "twin": {}}, {}      # over_ways (FIX.532, side_kits.lay()): "over" {a wall with no exit: the ways the layout draws across it; T3 skips those pairs}, "twin" {one opened for a twin's way}; small_gaps: each small room's side's widest gap in its own units (side_small.lay())
    R = city_ring.plan_ring(P, world, edges, by_key, geos, ground, c.index, held, counts)      # the rings' candidates, before the queue
    c.towered = city_ring.tower_spans(R, geos); c.tower_gate = frozenset(R["gate_side"]); c.gate_yield = frozenset(R["gate_yield"])
    if memo is not None:
        memo.view(c, P)
    first = memo.first(c, P, sorted(geos)) if memo is not None else {k: candidates(c, k) for k in sorted(geos)}
    placed = city_ring.place_rings(P, R, lambda k: first[k]["stones"] if k in first else (), world, c.city, held, why, counts, c.wall_extra)
    own_ways = city_ring.own_ways(P, world, c.own, by_key, sides, R["rows"], ground, c.index, counts)      # FIX.933: the city lays its own leaf ways' seat course (no leaf in nothing)
    placed["pieces"].update(own_ways["pieces"]); placed["geos"].update(own_ways["geos"]); R["result"]["apart"].update(own_ways["apart"])
    ringed = placed["owned"] & set(first)
    stones = {k: placed["pieces"][k] if k in ringed else first[k]["stones"] for k in first}
    quiet = {k for k, o in first.items() if not o["stones"] and not o["landed"] and not o["held"]}
    extras = {k: list(o["wall_extra"]) + list(o["ways_on"]) + ([(0.0, o["g"].L)] if o["rec"].get("blocker") == cn.CANOPY else []) for k, o in first.items()}      # what its gap check counts closed or open floor; a canopy's line past its leaves: the drop closes it (cn.lay(), no gap check)
    rows, given, whole = owners_before(c, stones, {k: first[k]["rec"] for k in first}, ringed, quiet, extras)      # FIX.793 S4b: one owner a stretch, decided before laying; a key lays only what it owns
    ceded = {k: stretches.spans_of(v) for k, v in rows.items()}
    laid = memo.laid(c, P, {k: given[k] for k in sorted(first) if k in given and k not in whole and k not in ringed}) if memo is not None else None
    for key in sorted(first):
        if key in whole or key in ringed:
            continue
        commit(c, key, (laid[key] if laid is not None else candidates(c, key, given[key])) if key in given else first[key])
    for key in sorted(first):       # a way that lays nothing (its line ceded, or no stone stood): open ground, its proof the way (side_checks WAY), as a frame's way is (side_frames)
        if key not in whole and key not in ringed and not pieces.get(key) and key not in held and chk.is_way(by_key.get(key)):
            held[key] = chk.OPEN_HELD; why.pop(key, None); counts["ways_open_unlaid"] += 1
    for key, ps in placed["pieces"].items():       # the rings (a line's closure, or beside its side under a pseudo key), round what they cede
        pieces[key], geos[key] = off_given(ps, given.get(key)), placed["geos"][key]
    c.ceded_to = {k: stretches.owner_of(rows[k]) for k in sorted(rows) if not pieces.get(k)}      # FIX.907: a face that ceded its line and laid nothing stands in its owner's wall (the plan's owner, FIX.793 r8b)
    ring = R["result"]
    ring["tower_sides"] = set(ring.get("tower_sides") or ()) | set(c.towered)
    for key in sorted(c.tower_gate | set(c.towered)):      # a side of the gate's rooms the tower took whole: its ring is the tower (header())
        if key in first and first[key]["stones"] and not pieces.get(key) and key not in whole:
            why.setdefault(key, "gate tower")
    sb.lay_lips(P, lips, ground, c.index, counts, pieces, geos, c.by_kind, c.by_role); sb.lay_steps(P, steps, ground, counts, pieces, geos, c.by_kind, c.by_role, c.index); sk.lay_posts(P, sides, geos, ground, c.index, pieces, c.by_kind, c.by_role, counts, {k: sm.scale_of(world, by_key.get(k) or {"key": k}) for k in pieces}, given); cd.lay(P, world, edges, ground, c.index, counts, pieces, geos, c.by_kind, c.by_role)       # the lips of ridges and cliffs (bake/ridge_lips.py); the high banks' treads (P1.8)
    counts["kit_drawn_to_support"] += sk.seat(pieces, ground)     # FIX.792: the one seat of every kit piece, on the support under its own length
    plan_edges = stretches.edges_of(by_key, dict(pieces, **{k: () for k in ceded}))
    inside_pass = {k: stretches.minus(v, c.to_outside.get(k) or []) for k, v in ceded.items()}      # an outside drawer's spans are closed by it, not by the pass
    c.failures["T0"] += [(key, "ceded %.2f-%.2f, its owner laid nothing" % span) for key, span in stretches.unclosed(world["rooms"], plan_edges, pieces, inside_pass, c.ways, c.joined)]      # the owner lays what it owns; nothing is laid again for it
    held.update({k: "model" for k, rec in sides.items() if held.get(rec.get("same_as")) == "model"})     # a twin of a model's side: the model shows its line
    why.update({k: "aloft_unlaid" for k, rec in sides.items() if rec.get("same_as") and k in by_key and k not in c.city and sm.up_tree(world, by_key[k])})
    census.mark(P, world, by_key, sides, pieces)
    own, interface, city, made_fine, landed = c.own, c.interface, c.city, c.made_fine, c.landed
    gate_cuts = {k: r["cut"] for k, r in (R.get("rows") or {}).items() if r.get("gate") and r.get("cut") and (k in ringed or k in (R["result"].get("apart") or {}))}      # FIX.922 slice 5: each laid ring gate's gap (city_ring.gate_cut())
    gate_cuts.update(own_ways["cuts"])      # FIX.933: a city's own leaf way's gap in the course the city laid (city_ring.own_ways())
    return {"gate_cuts": gate_cuts, "past_stretch": past_stretch(pieces, geos, {k: sm.scale_of(world, by_key.get(k) or {"key": k}) for k in pieces}), "open_gaps": open_gaps(c, ground, memo), "pieces": pieces, "ring": ring, "over_ways": c.over_ways["over"], "twin_ways": c.over_ways["twin"], "sides": sides, "geos": geos, "ways": c.ways, "index": c.index, "counts": counts, "failures": c.failures, "by_kind": c.by_kind, "by_role": c.by_role,
            "bodies": c.bodies, "materials": c.materials, "land": sorted({k for k, e in by_key.items() if k not in city and e.get("kind") in ("closed", "void") and str(e.get("coarse") or "").split(":")[0] in sb.LAND and k not in made_fine and why.get(k) != "foot_unlaid"} | landed), "held": {**held, **stretches.twin_holds(world, sides, by_key, city, pieces, c.lone, held, ceded)}, "ceded": ceded, "over_wall": c.over_wall, "ceded_to": c.ceded_to, "why": why, "city": sorted(own | sc_city.city_twins(sides, by_key, own) | {k for k, d in c.handed.items() if d in own}), "interface": sorted(k for k in interface if by_key.get(k, {}).get("kind") in ("closed", "void", "opening", "drawn")), "bridges": list(bridges), "wall_extra": c.wall_extra, "bridge_sides": c.bridge_sides, "entrances": sm.room_units(world, sb.entrances_of(dict(sides, **c.entered), pieces, world.get("models") or frozenset(), {k for k, e in by_key.items() if side_miniature.course_gate(e)})), "lone": c.lone, "inside": sm.seen_inside(world, sm.whole_buildings(c.inside, c.buildings), c.laid_inside), "model_unreached": sorted(c.unreached), "plot_spans": c.plot_spans, "unproven": c.unproven, "handed": c.handed, "joined": c.joined}


def open_gaps(c, ground, memo=None):
    """side_census.open_gaps() of the pass `c` (run()): with `memo`, each side's measure from the piece store where what it reads is the same
    (census_view(): its frame, scale, pieces, ways near, extra spans and the land tiles under its band), else every side measured."""
    P = sys.modules[__name__]
    args = (P, c.world, c.by_key, c.sides)
    rest = (c.pieces, ground, c.index, c.wall_extra, c.held, c.small_gaps)
    if memo is None:
        return census.open_gaps(*args, c.geos, *rest)
    views = {k: census_view(c, k, g, ground, memo.land_sign) for k, g in c.geos.items()}

    def measure(keys):      # None: a side open_gaps() does not measure (a way, a held side, a canopy)
        out = census.open_gaps(*args, {k: c.geos[k] for k in keys}, *rest)
        return {k: out.get(k) for k in keys}
    got = memo.by_view("side_census", views, compute_many=measure, common=memo.box_view(ground))
    return {k: got[k] for k in c.geos if got[k] is not None}


def census_view(c, key, g, ground, land_sign):
    """What side_census.open_gaps() reads of side `key` (bytes): its edge's kind, its record's entrance and canopy, its hold and small gap, its
    scale, frame, pieces (every field), the ways near its line, its extra spans and the digests of the land tiles under its band."""
    from bake import side_keys
    e, rec = c.by_key.get(key) or {}, c.sides.get(key) or {}
    box = box_of(g)
    reach = max(abs(g.lo), abs(g.hi)) + 1.0
    tiles = sorted("%d,%d" % t for t in side_keys.land_tile_range(ground, box[0] - reach, box[1] - reach, box[2] + reach, box[3] + reach))
    head = side_keys.canon({"kind": e.get("kind"), "entrance": "entrance" in rec, "canopy": rec.get("blocker") == cn.CANOPY, "held": key in c.held,
                            "small": (c.small_gaps or {}).get(key), "k": sm.scale_of(c.world, e), "geo": vars(g),
                            "ways": corridors_near(c.index, *box), "extra": c.wall_extra.get(key), "land": [[t, land_sign.get(t, b"").hex()] for t in tiles]})
    return head + b"|" + pickle.dumps([tuple(getattr(p, f, None) for f in Piece.__slots__) for p in c.pieces.get(key) or ()], protocol=4)


PAST_REACH = 2.0        # FIX.666: a piece may stand this far past its side's end, in its room's units, beyond its own half size (a kit's corner module, a tower)


def past_stretch(pieces, geos, scales):
    """{edge key: the farthest its pieces stand past its own stretch, in world units} of the sides with a piece whose middle lies farther along
    than the stretch's ends (geo_of(): the stretch the edge's rooms share) by more than its own half size and PAST_REACH at the side's scale
    (FIX.666: a small room's course laid along a run five cells long, across other rooms' sides and Fornost 3952's north exit). The map-wide
    check: the header's `past_stretch`, held at none (tests/test_side_small.py)."""
    out = {}
    for key, ps in pieces.items():
        g = geos.get(key)
        if g is None or not ps:
            continue
        reach = PAST_REACH * scales.get(key, 1.0)
        worst = max(max(-u, u - g.L) - max(p.ar, p.wr) for p in ps for u in (g.uv(p.x, p.y)[0],))
        if worst > reach:
            out[key] = round(worst, 2)
    return out


def box_of(g):
    """The box (x0, y0, x1, y1) of side `g`'s line."""
    return min(g.px, g.xy(g.L, 0)[0]), min(g.py, g.xy(g.L, 0)[1]), max(g.px, g.xy(g.L, 0)[0]), max(g.py, g.xy(g.L, 0)[1])


# =================================================================================================================================
# the checks on the placed pieces: T1, T3, T7, T8 (T0 was held while placing: close_side)
# =================================================================================================================================
def flat(result):
    """Every piece as columns, with its edge key index: the edges with a piece (a side the land closes, left with none, is the land's: encode())."""
    keys = sorted(k for k, ps in result["pieces"].items() if ps)
    ps, ek = [], []
    for i, k in enumerate(keys):
        ps.extend(result["pieces"][k])
        ek.extend([i] * len(result["pieces"][k]))
    cols = {"x": np.array([p.x for p in ps]), "y": np.array([p.y for p in ps]), "z": np.array([p.z for p in ps]), "r": np.array([p.r for p in ps]), "wr": np.array([p.wr for p in ps]),
            "h": np.array([p.h for p in ps]), "bhi": np.array([p.bhi for p in ps]), "lift": np.array([p.lift for p in ps]),
            "hero": np.array([p.role == "hero" for p in ps], bool), "edge": np.array(ek, np.int64), "yaw": np.array([p.yaw for p in ps]),
            "mesh": sk.mesh_index(ps, MESHES), "role": np.array([ROLES.index(p.role) for p in ps], np.uint8), "closes": np.array([census.far(sys.modules[__name__], p) for p in ps], bool),
            "tint": np.array([p.tint for p in ps], np.int64)}
    return keys, ps, cols


def way_row(w, lets):
    """The row of a way T3 held (side_frames.ways_doc()'s `ways`, FIX.833 hole 2c): [cx, cy, ax, ay, hw, hl, h, [the keys T3 lets stand in it]],
    exactly the corridor exit_way() gave and the pass cleared; the census of the drawn file (tools/place_walls_census.py across_ways()) runs
    side_checks.corridor_hits() on these and nothing else, so the census and T3 give one answer on one file."""
    return [round(float(w["cx"]), 4), round(float(w["cy"]), 4), round(float(w["ax"]), 6), round(float(w["ay"]), 6), round(float(w["hw"]), 4),
            round(float(w["hl"]), 4), round(float(w.get("h", chk.CLEAR_H)), 4), sorted(lets)]


def own_treads(piece_key, way_key):
    """Whether a piece is a tread of way `way_key`'s own flight (side_bodies.lay_steps(), the pseudo side "steps:<edge key>"): the way is walked on
    them, so T3 lets them stand in its window. Their height is the steps' own rule (side_bodies.STEP_TOP), not the clear height of a small room's
    way (exit_way() scales that down: FIX.833 hole 2c, bake1204's 8466:west|8467:east, wild treads of 0.33 in a way cleared to 0.32)."""
    return piece_key == "steps:" + way_key


def verify(result, world, edges, doc, ground):
    """T1, T3, T7, T8 over the placed pieces; appends to result["failures"] and result["warnings"]."""
    fails, warn = result["failures"], result.setdefault("warnings", Counter())
    keys, ps, c = flat(result); edge_of = {e["key"]: e for e in edges}
    for key, spans in sorted(stretches.owners(world["rooms"], stretches.edges_of(edge_of, result["pieces"]), result["pieces"], stretches.drawn_together(world, result.get("inside")), result.get("joined")).items()):
        fails.setdefault("T10", []).append((key, "doubled:" + ",".join("%.2f-%.2f" % s for s in spans)))     # FIX.793 S4a: a stretch laid by two keys, on the pieces the game draws
    if len(ps):
        off, hero, hang = chk.check_footing(ground, c["x"], c["y"], c["z"], c["r"], c["h"], c["bhi"], c["hero"], c["lift"], c["yaw"],
                                            np.array([p.role.startswith("kit_") for p in ps], bool))      # FIX.792: on the support surface (bake/support.py), never a level the laying chose
        for name, idx in (("band", off), ("hero_bury", hero), ("overhang", hang)):
            for i in idx:
                fails["T1"].append((keys[c["edge"][i]], name))
    cell = np.floor(c["x"] / CELL).astype(np.int64) * 100003 + np.floor(c["y"] / CELL).astype(np.int64)
    order = np.argsort(cell, kind="stable")
    sc_ = cell[order]
    checked = result["way_checks"] = {}
    land_bad = ways_land_bad(ground, result["ways"])
    codes = [(i * 100003 + j) for w in result["ways"].values() for i in range(int(math.floor(w["cx"] / CELL)) - 1, int(math.floor(w["cx"] / CELL)) + 2)
             for j in range(int(math.floor(w["cy"] / CELL)) - 1, int(math.floor(w["cy"] / CELL)) + 2)]      # each way's 3 x 3 cells, in one search
    los, his = (np.searchsorted(sc_, np.array(codes, np.int64), side).tolist() for side in ("left", "right")) if codes else ([], [])
    for n_way, (key, w) in enumerate(result["ways"].items()):
        idx = []
        for c9 in range(n_way * 9, n_way * 9 + 9):
            if his[c9] > los[c9]:
                idx.extend(order[los[c9]:his[c9]])
        lets = set()
        if idx:
            idx = np.array(idx)
            seen = chk.corridor_hits(c["x"][idx], c["y"][idx], c["wr"][idx], c["h"][idx], c["z"][idx], chk.ANY_GROUND, w["cx"], w["cy"], w["ax"], w["ay"],
                                     w["hw"], w["hl"], w.get("h", chk.CLEAR_H))      # every piece in the corridor over its clear height, at any base (the file's view)
            low = set(idx[chk.corridor_hits(c["x"][idx], c["y"][idx], c["wr"][idx], c["h"][idx], c["z"][idx], ground.at, w["cx"], w["cy"], w["ax"], w["ay"], w["hw"],
                                            w["hl"], w.get("h", chk.CLEAR_H))].tolist())      # FEAT.210: a small room's way as low as its scale (exit_way())
            hits = []
            for i in idx[seen].tolist():
                if ps[i].role in NONBLOCK_ROLES:
                    continue
                pk = keys[c["edge"][i]]
                pe = edge_of.get(pk) or {"key": pk}
                if i in low and ps[i].lift <= 0 and not own_treads(pk, key) and key not in (result.get("over_ways") or {}).get(pk, ()) and not sm.storey_apart(world, pe, w) and sm.in_way(world, pe, w, result["geos"].get(pk)):
                    hits.append(i)
                else:
                    lets.add(pk)        # T3 lets it stand: a lintel's or a raised floor's (over the ground), another storey's, a way the layout draws over a wall, a small room's beside the way
            lets -= {keys[c["edge"][i]] for i in hits}
            if hits:
                fails["T3"].append((key, "piece:" + ps[hits[0]].mesh))
        checked[key] = way_row(w, lets)
        if land_bad[key]:
            why = side_land.class_reason(edge_of.get(key) or {})          # P1.8: a swum join or a way into a plate is not the land's to walk
            warn["T3_land_steep" + ("_exempt_" + why if why else "")] += 1
    for b in result.get("bridges", ()):                                     # T9: nothing taller than 0.2 on a bridge's deck or in its way at either end
        near_i = np.nonzero((np.abs(c["x"] - b["cx"]) < b["hl"] + 4.0) & (np.abs(c["y"] - b["cy"]) < b["hl"] + 4.0))[0].tolist() if len(ps) else []      # the pieces near the bridge (one array test, not a loop over every piece)
        if near_i:
            idx = np.array(near_i)
            hits = chk.corridor_hits(c["x"][idx], c["y"][idx], c["wr"][idx], c["h"][idx], c["z"][idx], ground.at, b["cx"], b["cy"], b["ax"], b["ay"], b["hw"],
                                     b["hl"], b["h"])
            hits = [idx[i] for i in hits if ps[idx[i]].role not in NONBLOCK_ROLES and ps[idx[i]].lift <= 0 and sm.in_way(world, edge_of.get(keys[c["edge"][idx[i]]]) or {"key": keys[c["edge"][idx[i]]]}, b, result["geos"].get(keys[c["edge"][idx[i]]]))]
            if hits:
                fails["T9"].append((b["key"], "piece:" + ps[hits[0]].mesh))
    if len(ps):
        wet = sw.in_water(ground, c["x"], c["y"]) & np.array(sw.wets(ps), bool)
        for i in np.nonzero(wet)[0]:
            fails["T9"].append((keys[c["edge"][i]], "in water:" + ps[i].mesh))
    sides = doc["sides"]
    rooms = world["rooms"]
    for e in edges:
        if e.get("kind") not in ("opening", "drawn") and not (e.get("kind") == "open" and "entrance" in (sides.get(e["key"]) or {})):
            continue        # an open way the bake frames (side_compose.open_framed(), S4c C2) is held to T7/T8 as any way
        rec = sides.get(e["key"])
        if rec is None:
            fails["T7"].append((e["key"], "no record"))
            continue
        if rec.get("over_wall") or e["key"] in (result.get("over_wall") or {}):
            continue        # FIX.833 (Fable's calls A, D): the wall stands whole, the way is its marker: no entrance by design
        if side_miniature.held(result, e["key"]):       # FEAT.216: a land way inside a miniature lays nothing (the stage's own decision)
            warn["T7_held_miniature"] += 1
            continue
        if "reason" in rec:
            warn["T7_reason_" + rec["reason"]] += 1
            continue
        ent = rec.get("entrance")
        if not ent:
            fails["T7"].append((e["key"], "no entrance"))
            continue
        for f in ("a", "b"):
            face = (ent.get("faces") or {}).get(f)
            room = rooms.get(face["room"]) if face else None
            if room:
                bx, by = (room["x"] + 0.5) * CELL + face["local"][0], (room["y"] + 0.5) * CELL + face["local"][1]
                if abs(bx - ent["at"][0]) > 0.01 or abs(by - ent["at"][1]) > 0.01:
                    fails["T7"].append((e["key"], "faces differ"))
        g = result["geos"].get(e["key"])
        if g is None:
            continue
        uc, w = entrance_gap(g, rec); w *= sm.scale_of(world, e)      # FEAT.210: the gap at the room's scale
        fails["T7"] += [(e["key"], why) for why in chk.entrance_off(uc, w, g.L, ent, rooms, CELL)]      # on the edge's stretch (FIX.417)
        if rec.get("secret") or ent.get("state") == "secret" or rec.get("blocker") == cn.CANOPY:
            continue        # (a tree room's canopy: its gap is cn.lay()'s, nothing stands on the ground to run)
        if e["key"] in ((result.get("ring") or {}).get("tower_sides") or ()) or fr.free_arch(rec): continue      # FIX.540: a gate tower over the way is its enclosure; a free way has none (a model front, a free arch)
        ps_e = result["pieces"].get(e["key"], []) + result["pieces"].get(((result.get("ring") or {}).get("apart") or {}).get(e["key"], ""), [])      # FIX.765: a ring's gate on the side: its flanks are the way's run
        spans = blocking_spans([p for p in ps_e if p.role != "frame"], sm.scale_of(world, e))
        land = sm.land_closed(sys.modules[__name__], world, e, g, ground)      # FEAT.210: a small room's on its room-unit side, as laid
        u0, u1 = uc - w / 2, uc + w / 2
        other = [wy for wy in corridors_near(result["index"], g.px, g.py, g.xy(g.L, 0)[0], g.xy(g.L, 0)[1]) if wy["key"] != e["key"]]
        k = sm.scale_of(world, e)       # FEAT.210: a room drawn smaller than its cell has its run and its gaps at its scale
        for lo, hi in ((max(0.0, u0 - sc.ENTRANCE_RUN_LEAST * k), u0), (u1, min(g.L, u1 + sc.ENTRANCE_RUN_LEAST * k))):
            if hi > lo and chk.widest(chk.gaps(spans, lo, hi, land, exempt_spans(g, other) + list(result.get("wall_extra", {}).get(e["key"], ())))) >= chk.GAP_MOST * k:
                fails["T8"].append((e["key"], "enclosure does not run %.0f units" % sc.ENTRANCE_RUN_LEAST))
    fails["T0"].extend(unproven_holds(result, world, edges))
    return result


def ways_land_bad(ground, ways):
    """{key: side_checks.way_land_bad()} of every way of `ways` in one reading of the land (the same points and the same arithmetic, point by
    point: a step is only counted between two points of one way)."""
    keys = list(ways)
    if not keys:
        return {}
    Xs, Ys, last = [], [], []
    for key in keys:
        w = ways[key]
        t = np.arange(-w["hl"], w["hl"] + 0.01, 0.5)
        Xs.append(w["cx"] + w["ax"] * t)
        Ys.append(w["cy"] + w["ay"] * t)
    X, Y = np.concatenate(Xs), np.concatenate(Ys)
    H = ground.at(X, Y)
    if getattr(ground, "sheet", None) is not None:
        H = np.fmax(H, side_land.Fine(ground.fine, ground.west, ground.north, ground.per, sheet=ground.sheet).level(X, Y))
    step = np.abs(np.diff(H)) > chk.WALK_STEP
    out, at = {}, 0
    for key, xs in zip(keys, Xs):
        n = len(xs)
        out[key] = bool(step[at:at + n - 1].any()) if n > 1 else False
        at += n
    return out


def unproven_holds(result, world, edges):
    """T0 of the holds (B5, side_checks.holder_stands(), the stage's own rule): [(key, why)] of every side `result` holds "model" or "twin" with
    no body in its rooms to see that drawer: a model taken off inside a built room (side_small.model_unseen()), a twin with no pieces or its
    pieces shown only in other rooms (`inside`) or its rooms on another storey of the room's miniature (side_small.twin_unseen()). The stage lays such a side (run()): one left held is a side drawn as nothing."""
    by_key, over, inside = {e["key"]: e for e in edges}, world.get("over") or {}, result.get("inside") or {}
    sides, pieces, out = result.get("sides") or {}, result.get("pieces") or {}, []
    plot_spans = result.get("plot_spans") or {}
    edges_of = stretches.edges_of(by_key, dict(pieces, **{k: () for k in (result.get("held") or {})}))
    lines = stretches.Lines(world.get("rooms") or {}, edges_of, result.get("joined"))      # every key's line read once (covered())
    handed = result.get("handed") or {}
    for key, why in sorted((result.get("held") or {}).items()):
        e = by_key.get(key)
        if key in handed:       # held for a drawer outside the pass that owns its stretch (owners_before()): proven by that drawer's own row
            continue
        if why == stretches.HELD:       # T4: a line another key lays is held only where the other keys' pieces close it
            g, ek = (result.get("geos") or {}).get(key), edges_of.get(key)
            own = stretches.to_line(g, world.get("rooms") or {}, ek, (result.get("wall_extra") or {}).get(key) or ()) if g is not None and ek is not None else ()
            if not stretches.covered(world.get("rooms") or {}, edges_of, pieces, key, chk.COVER_MOST, result.get("ways"), own, result.get("joined"), lines):      # the bar plan() cedes a whole line by
                out.append((key, "held stretch, its line open"))
            continue
        if e is not None and why in chk.SPAN_HOLDERS:      # T4: a line a model on the land takes is held only where its spans close it
            spans, length = plot_spans.get(key, ((), None))
            if length is None or not chk.holder_stands(why, None, spans=spans, length=length):
                out.append((key, "held %s, open past its model's spans" % why))
            continue
        if e is None or why not in chk.HOLDERS or pieces.get(key):      # a side with pieces of its own is drawn by them (the file drops its hold)
            continue
        if why == "model":
            unseen = sm.model_unseen(world, e, over, sides.get(key))
            out += [(key, "held model, unseen in " + ",".join(unseen))] if unseen else []
            continue
        twin = (sides.get(key) or {}).get("same_as")
        rooms = world.get("rooms") or {}
        apart = twin in by_key and sm.below(rooms, e, by_key[twin]) and not stands_at_room(pieces.get(twin), rooms, e)      # the twin's rooms stand under the room's floor and no course of the twin reaches it
        hidden = set(sm.twin_unseen(world.get("mini_storeys"), e, by_key[twin])) if twin in by_key else set()      # another storey of one miniature
        unseen = [r for r in sm.rooms_of(e) if not chk.holder_stands("twin", r, twin_laid=bool(pieces.get(twin)) and not apart, shown_to=inside.get(twin),
                                                                 air=chk.open_air((rooms.get(r) or {}).get("terrain", "")), drawn=r not in hidden)]
        out += [(key, "held twin, unseen in " + ",".join(sorted(unseen)))] if unseen else []
    return out


def stands_at_room(ps, rooms, e):
    """Whether any of pieces `ps` (a twin's) closes edge `e`'s first room at its floor (side_checks.stands_at(), `rooms` {id: {floor}}): a wall
    shared by two floors lays a course at each (side_kits.tiers(): 96168 A Watchtower's west at 9.45 and the Road to Isengard's at 11.38), and
    the upper course stands for the tower's top 96169 at 11.75 over the same line, as the census reads it (side_checks.on_line())."""
    floor = (rooms.get(e["a"]) or {}).get("floor")
    return floor is not None and any(hasattr(p, "z") and bool(chk.stands_at(float(p.z), float(p.h), float(floor), float(getattr(p, "k", 1.0) or 1.0)))
                                     for p in ps or ())


# =================================================================================================================================
# the file and the report
# =================================================================================================================================
from bake.side_pieces_file import RECORD  # noqa: E402  (the file's one format home, beside its one reader)


def encode(result, framed=()):
    """The file's bytes: 'Z' + zstd (or 'D' + deflate) of  'SIDP' u32 header length, header JSON, records sorted by frame, storey and tile (x, y within a
    tile as u16 of TILE units; z int16 / 100; yaw u16 / 65536 turns; w the footprint diameter and h the height, u16 / 100; rgb). `framed`: the local
    frames' storeys (bake/side_frames.py lay(), which writes the file)."""
    from bake import side_frames as sf
    return sf.encode(result, framed)


def report_text(result):
    c, f = result["counts"], result["failures"]
    lines = ["side pieces (borders design §4-§5, P1.5)", "", "pieces %d on %d sides; entrances %d; sides closed_sides opened re-composed on the flat %d" % (sum(result["by_role"].values()), len(result["pieces"]), c["entrances"], c["flat_recomposed"]),
             "pieces by role: " + ", ".join("%s %d" % kv for kv in result["by_role"].most_common()), "pieces by kind:"]
    for k, v in sorted(result["by_kind"].items(), key=lambda kv: (-kv[1], kv[0])):
        lines.append("  %-26s %8d" % (k, v))
    lines += ["", "ridge and escarpment sides: the land closes %d (no foot line), not closed by the land %d (a fine blocker, T0), of those left to the land as no piece could close them %d"
              % (c["land_closed_no_pieces"], c["land_open_made_fine"], c["land_open_unfillable"])]
    lines += ["", "T0 filler clusters added: %d (%d pieces)" % (c["filler_clusters"], c["filler_pieces"]),
              "dropped by footing %d, cleared for ways %d, entrances without a frame on the land (plate rooms, local spaces: kit builders) %d" % (c["dropped_by_footing"], c["cleared_for_ways"], c["entrances_without_frame"]),
              "entrances: " + ", ".join("%s %d" % (k[9:], v) for k, v in sorted(c.items()) if k.startswith("entrance_")),
              "warnings (not stopping): " + (", ".join("%s %d" % kv for kv in sorted(result.get("warnings", {}).items())) or "none")]
    lines.append("bridge ways: %d sides lost %d pieces to a bridge's clear way; readings or words ignored there: %d; pieces beside town walls dropped: %d (%d sides)"
                 % (c["bridge_sides"], c["bridge_pieces_cleared"], c["bridge_readings_ignored"], c["beside_walls"], c["sides_beside_walls"]))
    lines.append("water: %d pieces moved to the dry land of their band, %d dropped (a band wholly under water)" % (c["moved_out_of_water"], c["dropped_in_water"]))
    lines.append("sides a city draws itself (no pieces, listed as city): %d; of them with a recipe left out here: %d; town wall chains outside cities: %s"
                 % (c["city_sides"], c["city_sides_without_pieces"], ", ".join("%s %d" % (m, c["coarse_town_wall_" + m]) for m in sb.WALL_MATERIALS) or "none"))
    lines.append(census.report_line(result))
    past = result.get("past_stretch") or {}
    lines.append("sides with pieces past their own stretch (FIX.666, held at none): %d%s" % (len(past), "  e.g. " + ", ".join("%s %.2f" % kv for kv in sorted(past.items(), key=lambda kv: -kv[1])[:6]) if past else ""))
    if result.get("listing"):
        lines.append("T0 listing (S4 K2; reported, not failing): closed sides by why they have no piece: " + ", ".join("%s %d" % kv for kv in sorted(result["listing"].items(), key=lambda kv: -kv[1])))
    if "unseated" in result:
        lines.append("leaf ways whose seat stands no wall (FIX.907, tests/leaf_seat_ratchet.json): %d%s; of them a seat course unlaid: %d%s" % (
            len(result["unseated"]), "  e.g. " + ", ".join("%s %s" % kv for kv in result["unseated"][:6]) if result["unseated"] else "",
            len(result.get("seat_unlaid") or ()), "  " + ", ".join(k for k, _ in result["seat_unlaid"]) if result.get("seat_unlaid") else ""))
    for t in FAILURES:
        lines.append("%s failures: %d%s" % (t, len(f.get(t, ())), "  e.g. " + ", ".join(str(x) for x in f[t][:6]) if f.get(t) else ""))
    return "\n".join(lines) + "\n"


def failed(result):
    return sum(len(v) for v in result["failures"].values())


def flat_of(out_dir, edges):
    """The edge keys closed_sides opened after composing (design §7; run()'s `flat`): planes_faces.json's opened_sides against heights.json's final letters."""
    faces = os.path.join(out_dir, "planes_faces.json")
    if not os.path.exists(faces):
        return set()
    with open(faces, encoding="utf-8") as handle:
        opened = set((json.load(handle).get("opened_sides") or ()))
    if not opened:
        return set()
    with open(os.path.join(out_dir, "heights.json"), encoding="utf-8") as handle:
        letters = {rid: r.get("sides") for rid, r in json.load(handle)["rooms"].items()}
    return opened_keys(edges, opened, letters)


MODEL_HELD = ("model", side_miniature.HELD, st.ICON, GEM_HELD)       # face_walls(): a held reason whose drawer is a model (a way-in model, a miniature, an icon, a gem)
LAND_HELD = ("mouth", sm.KNOB, "water")                               # ... whose drawer is the land (a cave mouth's rock, the small closed rock, the water)
CLOSING_OFF = frozenset(stretches.WAY_ROLES) | frozenset(fr.FRAME_ROLES)     # a way's own furniture: never its side's wall


def leaf_row(row):
    """Whether way row `row` (ways.json.gz "sides") is a way with a leaf the game draws (WayObject): drawer way_object, a leaf of a kind."""
    return row.get("drawer") == "way_object" and (row.get("leaf") or {}).get("kind", "none") not in ("none", "")


def course_kind(rec):
    """The kind a side record lays as its course (face.wall's "course:<kind>"): its body's main kind, its blocker, its enclosure's kind."""
    body = sb.body_of(rec)
    return sb.MAIN.get(body, body) if body else rec.get("blocker") or (rec.get("enclosure") or {}).get("kind") or DEFAULT_KIND


def face_walls(result, framed, rows, edges_by_key, through=None, model_faces=None):
    """FIX.907 (Fable, 2026-12-04): the owner of fact face.wall. What stands on each face of every way row (`rows`, the edge step's "sides" rows),
    read from what the side stage laid in the land's pass (`result`) and every frame's storey (`framed`): a face's keys are the pair key (a way
    whose two faces stand on one line: one course serves both) and its own face key ("room:dir|", side_portals.split(): a way between two frames,
    each face laid in its own). Per face, first that applies: `model:<space>` where a model holds it (a way walked through the far face's house,
    `through`; a way-in model, a miniature, an icon or a gem: MODEL_HELD); `kit` where kit modules stand; `course:<kind>` where its closing pieces
    stand; `land` where the land closes it (a cave mouth, the small closed rock, the water: LAND_HELD, the land's list); `course:city` for a
    city's way (the city draws its walls; for a way with a leaf only where the city laid its seat: a gap the city's course or ring cut,
    `gate_cuts`, or a doorway piece, FIX.933); else `none`. Its depth is way_records.depth_of() of that wall and the face's family. For a row with a
    leaf (leaf_row()) the seat is side_stretches.seat() (the door's word from `edges_by_key`). A "model:" face carries `model` (FIX.934,
    `model_faces`, bake/model_doors.Faces: the model's file, the face of it the way meets, whether its own leaf is the way's door). Returns (answers {key: {"faces", "hinge"}} for
    way_records.set_walls(), unseated [(key, seat face)]: leaf ways whose seat stands no wall, unlaid [(stage key, why)]: the seats among those
    whose own record lays a closing side and laid nothing (T8))."""
    passes = [result] + [f["result"] for f in framed or () if f.get("result")]
    through = through or {}
    pieces, recs, held, land, city, over, entrances, gate_cuts, by_city = {}, {}, {}, set(), set(), {}, {}, {}, {}
    for r in passes:
        over.update(r.get("over_wall") or {})
        over.update(r.get("ceded_to") or {})      # a face that ceded its line to another key's course: that course is its wall (side_stretches.owner_of() of the plan)
        for k, ps in (r.get("pieces") or {}).items():
            pieces.setdefault(k, []).extend(ps)
        for k, rec in list((r.get("composed") or {}).items()) + list((r.get("sides") or {}).items()):
            if k not in recs or (r.get("pieces") or {}).get(k):
                recs[k] = rec       # the record of the pass that laid it
        for k, v in (r.get("held") or {}).items():
            held.setdefault(k, v)
        for k, v in (r.get("entrances") or {}).items():
            entrances.setdefault(k, v)
        for k, v in (r.get("gate_cuts") or {}).items():
            gate_cuts.setdefault(k, v)
        by_city.update(gate_cuts, **((r.get("ring") or {}).get("apart") or {}))      # FIX.933: the keys the city laid something on (a cut, a ring's or its own course apart)
        land.update(r.get("land") or ())
        city.update(list(r.get("city") or ()) + list(r.get("interface") or ()))

    def wall_of(row, f, other):
        face = (row.get("faces") or {}).get(f) or {}
        fk = "%s:%s|" % (face.get("room", ""), face.get("dir", ""))
        keys = [row["key"], fk] if not row["key"].endswith("|") else [row["key"]]
        if fk in through:
            far = ((row.get("faces") or {}).get(other) or {}).get("frame") or face.get("frame") or "world"
            return "model:" + str(far), "worked", None
        for k in keys:
            if held.get(k) in MODEL_HELD:
                portal = str(((edges_by_key.get(row["key"]) or {}).get("portal") or {}).get("space") or "")
                return "model:" + (portal or str(face.get("frame") or "world")), "worked", None
        for k in [over.get(k) for k in keys if over.get(k) and over.get(k) != k] + keys:     # a way that is another room's wall's marker (FIX.833 call A): that wall
            stood = [p for p in pieces.get(k, ()) if p.role not in CLOSING_OFF]
            if stood:
                rec = recs.get(k) or {}
                fam = str(((rec.get("faces") or {}).get(f) or {}).get("family") or rec.get("family") or "")
                if any(p.role in stretches.KIT_ROLES for p in stood):
                    return "kit", fam, k
                return "course:" + str(course_kind(rec)), "worked" if built(rec) else "natural", k
        for k in keys:
            if held.get(k) in LAND_HELD or k in land:
                return "land", "natural", k
            if k in city and (not leaf_row(row) or any(j in by_city for j in keys) or ((edges_by_key.get(row["key"]) or {}).get("doorway") or {}).get("opening")):
                return "course:city", "worked", k      # FIX.933: a leaf's seat is the city's only where the city laid it (city_ring.own_ways(), a ring's gate) or a doorway piece stands
        mine = next((k for k in keys if k in recs), None)
        return "none", "", mine

    answers, unseated, unlaid = {}, [], []
    for key, row in sorted(rows.items()):
        faces = row.get("faces") or {}
        if not faces:
            continue
        walls, fams, own = {}, {}, {}
        for f in faces:
            walls[f], fams[f], own[f] = wall_of(row, f, "b" if f == "a" else "a")
        hinge = None
        if leaf_row(row):
            word = ((edges_by_key.get(key) or {}).get("door") or {}).get("face")
            hinge = stretches.seat(walls, word)
            if walls[hinge] == "none":
                unseated.append((key, hinge))
                rec = recs.get(own[hinge] or "") or {}
                if own[hinge] and not any(over.get(k) for k in (key, own[hinge])) and ("blocker" in rec or "enclosure" in rec or sb.body_of(rec)) and not rec.get("same_as"):
                    unlaid.append((own[hinge], "seat unlaid"))
        answers[key] = {"faces": {f: {"wall": walls[f], "depth": way_records.depth_of(walls[f], fams[f])} for f in faces}, "hinge": hinge}
        for f in faces:     # FIX.934: the model a "model:" face stands in, its face and whether its own leaf is the way's door (bake/model_doors.py)
            got = model_faces.of(key, faces[f]) if model_faces is not None and walls[f].startswith("model:") else None
            if got:
                answers[key]["faces"][f]["model"] = got
        if not (((edges_by_key.get(key) or {}).get("doorway") or {}).get("opening")):
            cut = cut_of(row, entrances, pieces, max(a["depth"] for a in answers[key]["faces"].values()), gate_cuts)
            if cut:
                answers[key]["opening"] = cut
    return answers, unseated, unlaid


OPEN_TOP, SQUARE = "open", "square"         # WayOpening's shapes: a cut with no lintel over it, one with
TOPPED = ("posts_lintel", "recess", "flush", "kit_doorway")      # the frames that set a top over the cut (side_frame.opening_of(), side_frames.plank_look())


def cut_of(row, entrances, pieces, depth, gate_cuts=None):
    """FIX.922 slice 2: the opening the side stage cut for way row `row` where no doorway piece stands (the edge's doorway names no `opening`):
    {width, height, shape, depth}, or None where no cut was made (no entrance row: the folk's door stays the window). Read off the entrance row
    the stage wrote (`entrances` {key: [along, width, type, mesh, look]}, side_bodies.entrances_of(), side_frames' plank doors): the gap's
    width, and its height where the frame sets one (the look's `opening`: posts, a lintel, a mouth, a flush plank wall), else the tallest piece
    laid beside the gap on the key (a hedge, a kit wall's half walls round a bare gap): open to the top. `depth` the window's (face.wall).
    Slice 5: a key the stage handed to a town's ring (no entrance row of its own) has the gap the ring's gate cuts (`gate_cuts` {key: cut},
    city_ring.gate_cut(), the ring's one writer of it)."""
    faces = (row.get("faces") or {}).values()
    keys = [row["key"]] + ["%s:%s|" % (f.get("room", ""), f.get("dir", "")) for f in faces]
    for k in keys:
        got = (gate_cuts or {}).get(k)
        if got:
            return dict(got, depth=round(depth, 3))
    for k in keys:
        ent = entrances.get(k)
        if not ent or len(ent) < 2 or (len(ent) > 2 and ent[2] == "model"):
            continue
        look = ent[4] if len(ent) > 4 and isinstance(ent[4], dict) else {}
        said = look.get("opening")
        if said and len(said) == 2 and float(said[0]) > 0.0 and float(said[1]) > 0.0:
            shape = SQUARE if look.get("frame") in TOPPED else OPEN_TOP
            return {"width": round(float(said[0]), 2), "height": round(float(said[1]), 2), "shape": shape, "depth": round(depth, 3)}
        stood = [p.h for p in pieces.get(k, ()) if p.role not in CLOSING_OFF and p.h > 0.0]
        if stood and float(ent[1]) > 0.0:
            return {"width": round(float(ent[1]), 2), "height": round(max(stood), 2), "shape": OPEN_TOP, "depth": round(depth, 3)}
    return None


def stage(map_path, out_dir, overlays_dir, frames_to=None, book=None, memo=None):
    """The side stage over a world folder `out_dir` (sides.json, edges.json.gz, the final height_fine.bin): (result, framed, report). The ONE
    path: the bake's extras() and the command line (main(), every trial) both run it, so a trial measures what the bake lays (exits3's release
    bake, 2026-12-03: main() built its own world, no plates, way windows, miniatures or canyon dress, and 18 trials passed T10 that the bake
    failed 90 times). `frames_to`: where the frames' land goes (frame_land.bin; `out_dir` unless given). `book`: the bake's hand receipt book
    (bake/hand_receipts.py, world_bake's story `receipts`), where the hand lines' sides are answered (hand_lines()); a fresh one unless given.
    `memo`: a bake.side_keys.Memo over a piece store (run()): the land pass's keys computed again only where what they read changed."""
    with open(os.path.join(out_dir, "heights.json"), encoding="utf-8") as handle:
        heights = json.load(handle)
    floors = drawn_floors(heights["rooms"], fixed=heights.get("fixed"))          # each room at the floor the game draws it (FIX.411)
    fixed = heights.get("fixed") or {}
    table = cb.read_edges(os.path.join(out_dir, "edges.json.gz"))
    from bake import gem_fronts
    gem_fronts.after_fit(table["edges"], gem_fronts.read_surface(out_dir))      # a gem the fit check failed keeps its ways' old doorway and portal pieces (FAILED_KEEPS_OLD)
    world = cb.load_world(map_path, floors, overlays_dir, table.get("world"), out_dir)      # every room where the game draws it in the world (FIX.411)
    world["plates"] = sc.load_plates(map_path, world)
    world["vacated"] = {(int(c[0]), int(c[1])) for c in heights.get("vacated") or ()}      # FIX.860: the cells the spaces' rooms left (FIX.442): a course facing one is laid on its land (faces_vacated())
    world["way_sides"] = way_records.sides(table)      # FIX.793 S3: every way's window (the edge step's rows): the storeys' and frames' plans open them
    side_miniature.load(world, table, overlays_dir); sc_city.footprints(world, out_dir)      # the town miniatures' cells, the gems that draw their own sides (FEAT.287)
    edges = side_miniature.unbodied(world, portals.split(world, table, table["edges"], world.setdefault("off", portals.land_off(heights["rooms"])), dropped := {}, through := {}))      # S4c C1: a way between two frames is two ways of one face, each laid in its frame; off: laid_apart()'s; FEAT.216: the stage and its verify read a miniature's own sides alike
    edges = [sc.void_way(e) for e in edges]      # FIX.833 hole 2c: a void face with an exit is a way of its face, as compose() composed it
    with open(os.path.join(out_dir, "sides.json"), encoding="utf-8") as handle:
        doc = json.load(handle)
    ground = support.of_folder(out_dir)      # FIX.792: what every piece stands on, the drawn land alone
    world["landforms"] = {rid: r["landform"] for rid, r in heights["rooms"].items() if r.get("landform")}; world["canyon_walls"] = {rid: r["canyon_walls"] for rid, r in heights["rooms"].items() if r.get("canyon_walls")}      # on_flat()'s candidates (S4 B1)
    world["mouth_laid"], world["building_laid"] = sm.mouth_laid_of(out_dir), sm.building_laid_of(out_dir)
    world["takers"] = st.boxes_of(out_dir, world["rooms"])      # FEAT.271 plot: the models standing on the land (side_takers.py)
    world["course_faces"], world["mouth_knobs"] = sm.course_faces_of(out_dir), sm.mouth_knobs_of(out_dir)
    flat = flat_of(out_dir, edges)
    from bake import side_frames as sf
    sf.table_rooms(world, table, map_path, overlays_dir)
    world["open_world"] = True      # FEAT.271 step 5: the world's land and storeys keep no kit wall but a model's inside (side_kits.model_inside())
    result = verify(run(world, edges, doc, ground, flat, bridges_of(world, edges, fixed), sb.lips_of(out_dir), sb.steps_of(out_dir), memo), world, edges, doc, ground)
    framed = sf.lay_all(map_path, table, overlays_dir, result, world, heights["rooms"], edges, (out_dir, frames_to or out_dir), memo)     # the frames' land (frame_land.bin, FEAT.231) and sides in their own coordinates (S3.4 B, C1), the world's storeys off 0 (S4 B2)
    result["way_through"] = through      # FIX.833: a yard's face onto a house drawn inside its cell is walked through the house's side: its corridor (ways_doc())
    result["face_walls"], result["unseated"], unlaid = face_walls(result, framed, world["way_sides"], {e["key"]: e for e in table["edges"]}, through,
                                                                    model_doors.Faces(table))      # FIX.907: face.wall and the seat, from what was laid
    result["seat_unlaid"] = unlaid
    result["failures"]["T8"] += unlaid      # Fable: an unlaid seat course is a T8 failure naming the key (the seat's pass lays it: side_frames.seat_way(); side_kits.decide() leaves no leaf way to a kit nobody lays)
    result["held"].update(sf.held_rows(result, framed, edges, dropped, sf.ringed_sides(table)))      # every side and way the bake decided has a header row
    result["listing"] = sf.listing_of(result, framed, edges, doc, sf.ringed_sides(table))          # T0's listing (S4 K2): reported, not failing yet
    result["receipts"] = hand_lines(result, framed, overlays_dir, hand_receipts.new_book() if book is None else book)
    if memo is not None:
        memo.finish()       # the model files this run read: the next run's view of their sizes (bake/side_keys.py)
    return result, framed, whole_report(result, framed, table)


def extras(map_path, out_dir, overlays_dir, book=None, memo=None):
    """The bake's call (world_bake.planes_stage, after the last land write): stage() over `out_dir`; writes side_pieces.bin there and returns
    the report; the hand lines' sides are noted in `book` (stage()). Stops the bake (SystemExit) on a failure of T0, T1, T3, T7, T8, T9 or T10.
    `memo`: a bake.side_keys.Memo (stage()); after_planes() makes it under the piece store."""
    from bake import side_frames as sf
    result, framed, text = stage(map_path, out_dir, overlays_dir, book=book, memo=memo)
    if failed(result) or sf.failures(framed):
        sys.stderr.write(text)
        raise SystemExit("side pieces: %d rule failures (%s), %d in frames; see the report above" % (failed(result), "/".join(FAILURES), len(sf.failures(framed))))
    most = seat_ceiling()
    if len(result["unseated"]) > most:
        sys.stderr.write(text)
        raise SystemExit("side pieces: %d leaf ways whose seat stands no wall, over the ceiling %d (%s: it only falls)" % (len(result["unseated"]), most, SEAT_RATCHET))
    sf.write(os.path.join(out_dir, "side_pieces.bin"), result, framed)      # and the corridors beside it (side_frames.WAYS_FILE)
    way_records.stamp_walls(out_dir, result["face_walls"], say=lambda _m: None)      # FIX.907: face.wall's one writer into the rows, after ring_gates() (take_in()), before the cave shell's set_shell()
    return text


SEAT_RATCHET = os.path.join("tests", "leaf_seat_ratchet.json")


def seat_ceiling():
    """FIX.907's drawn check: the most leaf ways whose seat stands no wall (face_walls()'s `unseated`), tests/leaf_seat_ratchet.json `most.unseated`:
    it only falls, and rises only by the user's word."""
    with open(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), SEAT_RATCHET), encoding="utf-8") as handle:
        return int(json.load(handle)["most"]["unseated"])


def hand_lines(result, framed, overlays_dir, book):
    """side_hand.note_fates() over the land's pass and every frame's storey: each hand line's side answered in the receipt book `book`
    (bake/hand_receipts.py, the one record; FIX.832 slice c). Returns the book."""
    from bake import side_hand
    rs = [result] + [f["result"] for f in framed]
    sides = dict(result.get("sides") or {})
    for r in rs[1:]:
        sides.update(r.get("composed") or {})
    pieces = {k: ps for r in rs for k, ps in (r.get("pieces") or {}).items() if ps}
    held = {k: v for r in rs for k, v in (r.get("held") or {}).items()}
    city = {k for r in rs for k in list(r.get("city") or ()) + list(r.get("interface") or ())}
    side_hand.note_fates(book, side_hand.hand_sides(overlays_dir), sides, pieces, held, city)
    return book


def whole_report(result, framed, table):
    """The stage's report, the one assembly (extras() and main()): the land's pass, the frames', the holds with no proof (FIX.799 E4), the hand lines."""
    from bake import side_frames as sf
    return report_text(result) + sf.report_text(framed, table) + sf.holds_report(result, framed, table["edges"]) + hand_report(result["receipts"])


def hand_report(book):
    """The report's line of the hand lines, read from the receipt book (hand_lines()): how many sides are taken, moved and waiting, and each
    one moved or waiting with its why."""
    from bake import side_hand
    rows = side_hand.side_receipts(book)
    by = {v: sum(1 for _, verdict, _ in rows if verdict == v) for v in hand_receipts.VERDICTS}
    return "hand lines: %d sides, %s%s\n" % (len(rows), ", ".join("%d %s" % (by[v], v) for v in hand_receipts.VERDICTS),
                                            "".join("\n  %s: %s %s" % row for row in sorted(rows) if row[1] != side_hand.TAKEN))


def after_planes(map_path, out_dir, overlays_dir, log, book=None, pieces=False):
    """world_bake.planes_stage's call, after the last write of the land: the pieces when the folder has a plan (sides.json), else nothing.
    `book`: the bake's hand receipt book, which world_bake writes after (hand_receipts.write()). `pieces` (FEAT.517, world_bake
    --tile-pieces, release.sh under BAKE_STORE_WRAP): each key from the piece store (bake/store.py store_path()) where nothing it reads changed."""
    if not os.path.exists(os.path.join(out_dir, "sides.json")):
        return
    memo = None
    if pieces:
        from bake import side_keys
        from bake.store import Store, store_path
        memo = side_keys.Memo(Store(store_path()))
    try:
        text = extras(map_path, out_dir, overlays_dir, book, memo)
    finally:
        if memo is not None:
            memo.store.close()
    log("  side pieces: " + text.splitlines()[2] + ("" if memo is None else "\n  side pieces (pieces): " + memo.report_line()))


def main(argv=None):
    """The side stage from the command line, for trials: stage() over a world folder, the bake's own path (no second way to build its inputs).
    Prints the report; writes side_pieces.bin to --out (the frames' land beside it) when given; exit 1 on a rule failure, as the bake stops."""
    import argparse
    import time
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    parser = argparse.ArgumentParser(description="the side pieces over a world folder (data/world, or a copy): the report (and, with --out, side_pieces.bin)")
    parser.add_argument("--map", required=True)
    parser.add_argument("--world", default=os.path.join(here, "data", "world"))
    parser.add_argument("--overlays", default=os.path.join(here, "data", "overlays"))
    parser.add_argument("--out", default=None, help="write side_pieces.bin here, and the frames' land beside it (else the world folder keeps both)")
    parser.add_argument("--store", default=None, help="a piece store (SQLite file): the land pass's keys from it where nothing they read "
                        "changed, and put back (bake/side_keys.py); without it every key is computed")
    parser.add_argument("--stamp", action="store_true", help="and stamp the world folder's way rows as the bake does (way_records.stamp_walls(): "
                        "face walls, seats, cuts), on a clean run; never data/world")
    args = parser.parse_args(argv)
    if args.stamp and os.path.abspath(args.world) == os.path.join(here, "data", "world"):
        parser.error("--stamp writes the world folder's ways.json.gz: a copy only, never data/world")
    t0 = time.time()
    from bake import side_frames as sf
    memo = None
    if args.store:
        from bake import side_keys
        from bake.store import Store
        memo = side_keys.Memo(Store(args.store))
    result, framed, text = stage(args.map, args.world, args.overlays, os.path.dirname(os.path.abspath(args.out)) if args.out else None, memo=memo)
    print(text)
    if memo is not None:
        print(memo.report_line())
        memo.store.close()
    if args.out:
        data = sf.write(args.out, result, framed)
        print("wrote %s: %d bytes (and %s beside it)" % (args.out, len(data), sf.WAYS_FILE))
    if args.stamp and not (failed(result) or sf.failures(framed)):
        way_records.stamp_walls(args.world, result["face_walls"])      # extras()'s step: the rows a trial measures are the rows the bake ships
    print("%.0f s" % (time.time() - t0))
    return 1 if failed(result) or sf.failures(framed) else 0


if __name__ == "__main__":
    from bake import side_pieces as _module      # one module, never a second copy as __main__: its Piece and Geo are the ones side_frames
    raise SystemExit(_module.main())             # reads and the piece store pickles (bake/side_keys.py)
