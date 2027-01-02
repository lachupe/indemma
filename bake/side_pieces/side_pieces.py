"""Pieces on the final land for every composed side (borders design §4, §5, §7, §9, slice P1.5, FEAT.67).

Input: the plan (data/world/sides.json from bake/side_pieces/side_compose.py), the edge table, and the FINAL land (height_fine.bin after the planes stage,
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
Coarse sides under a town wall, ruin, forest or marsh body get theirs from bake/side_pieces/side_bodies.py (ridge, escarpment and hand sides are land: no
pieces); cave kit walls theirs from bake/side_pieces/side_kits.py. Plate sides and sides with a reason carry no pieces. The checks stop the bake on a failure.
World frame: east x, north y, units (cell (X, Y)'s middle at (16 X, 16 Y)); the plan frame of sides.json has its lattice corner (cx, cy) at
(16 cx, 16 cy) so the plan is shifted by half a cell (PLAN_SHIFT).

    python3 -m bake.side_pieces.side_pieces --map MAP [--sides FILE]     the report over data/world (composes in memory without --sides)
    python3 -m bake.side_pieces.side_pieces --map MAP --in IN --out OUT  release step 7s (release())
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
from collections import Counter, defaultdict

import numpy as np

from bake.shared import course_heights
from bake.inputs import hand_receipts, ring_course
from bake.land import landform_field
from bake.ways import wall_pieces, way_records
from bake.room_rules import aloft_tree, model_doors
from bake.planes import front_rules as bf
from bake.coarse_plan import plan_world as pw
from bake.shared.grid import CELL_UNITS as CELL
from bake.shared.common import Clock, PROJECT
from bake.shared import edge_way, gate_tower, side_key, walk_opening
from bake.side_plan import side_hand
from bake.side_pieces import closer_band
from bake.side_pieces import crown_cells
from bake.side_pieces import side_open
from bake.side_pieces import entrance_stretch
from bake.side_pieces import hold_proofs
from bake.side_pieces import mouth_opening
from bake.side_pieces import piece_footing
from bake.side_pieces import gap_rule
from bake.side_pieces import walk_step
from bake.side_pieces import way_clear
from bake.side_pieces.way_clear import NONBLOCK_ROLES
from bake.side_pieces import support
from bake.side_pieces import tree_heights
from bake.side_pieces import side_census as census
from bake.side_pieces.side_census import exempt_spans
from bake.side_pieces import city_fillers
from bake.side_pieces import home_clear
from bake.side_pieces import side_bodies as sb
from bake.side_pieces import side_city as sc_city, city_ring
from bake.side_pieces import side_compose as sc
from bake.side_plan import side_record as sr
from bake.side_pieces.side_kits import leaf_row, leaf_way
from bake.side_pieces import side_land, side_canopy as cn, side_frame as fr, side_kits as sk, side_houses as sh
from bake.side_pieces import canyon_dress as cd
from bake.side_pieces import side_fallen as fallen, side_water as sw, side_stones as ss, side_portals as portals, side_small as sm, side_sparse as sparse, side_scree as scree, side_rim as rim
from bake.side_pieces import side_miniature
from bake.side_pieces import side_takers as st
from bake.side_pieces import side_stretches as stretches
from bake.side_pieces import foot_course
from bake.side_pieces import rock_sides
from bake.side_pieces import side_one_wall as one_wall
from bake.side_pieces import side_rise as rise
from bake.side_pieces import side_strewn as strewn
from bake.inputs.spaces import VACATED_IN, drawn_floors, faces_vacated

PLAN_SHIFT = CELL / 2.0
OVER_WALL = "over_wall"
FAILURES = ("T0", "T1", "T3", "T7", "T8", "T9", "T10", "T11", "T12")
TILE = 64.0
ENCLOSURE_BAND = 3.2
FILL_H = gap_rule.CLOSE_H + 0.15
WAY_HALF_LEN, FILL_ROUNDS = 4.0, 5
MESHES = ["rock", "stone", "log", "wall", "fence", "post", "mound", "reed", "snow", "ice", "tree", "tuft", "lintel", "mouth", "step", "cobble",
          "rubble", "scree", "thicket", "lip_crag", "crown", "limb", "field_wall",
          "wall_broken", "fence_fallen", "ruin_run", "ruin_breach", "ruin_run_numenorean", "field_wall_short"]
ROUND_MESHES = ("rock", "mound", "scree", "thicket", "lip_crag")
ROCK_MESHES = ("rock", "stone", "rubble", "scree", "mound")
ROLES = ["core", "hero", "cover", "small", "enclosure", "join", "filler", "frame", "lintel", "ford", "mouth", "kit_wall", "kit_seam", "kit_post", "kit_door", "kit_mouth",
         "kit_plain", "kit_lining"]
CLOSES_BIT = 0x80

REED_GREEN, SEDGE = 0x6f9450, 0x9a9642

SPEC = {
    "cliff_face": ("rock", 1.8, 1.8, 0.2, 0.5, False, 0x8a8478, "stone", 0.6, 0.35, 0.8),
    "earth_bank": ("mound", 2.0, 0.7, 0.1, 0.5, False, 0x6b5a45, "tuft", 0.7, 0.3, 0.8),
    "crag": ("rock", 2.2, 2.6, 0.2, 0.5, False, 0x857f74, "stone", 0.6, 0.35, 0.6),
    "lip_crag": ("lip_crag", 2.2, 2.6, 0.2, 0.5, False, 0x857f74, "stone", 0.6, 0.35, 0.6),
    "scree": ("scree", 0.9, 0.7, 0.1, 0.5, False, 0x908a80, "stone", 0.4, 0.25, 1.0),
    "boulder_field": ("rock", 1.5, 1.3, 0.2, 0.5, False, 0x8c8679, "tuft", 0.7, 0.3, 0.5),
    "crevice": ("rock", 1.4, 1.0, 0.2, 0.5, False, 0x7d776c, "stone", 0.5, 0.3, 0.8),
    "ledge": ("rock", 1.3, 0.9, 0.2, 0.5, False, 0x8a8478, "tuft", 0.7, 0.3, 0.5),
    "rockfall": ("rock", 1.3, 1.0, 0.2, 0.5, False, 0x908a80, "stone", 0.5, 0.3, 0.8),
    "ice": ("ice", 1.4, 1.4, 0.2, 0.5, False, 0xd2d8d6, "ice", 0.5, 0.3, 0.6),
    "snow": ("rock", 1.8, 0.9, 0.2, 0.6, False, 0xa9adb0, "stone", 0.5, 0.3, 0.4),
    "ridge": ("rock", 1.5, 1.0, 0.2, 0.5, False, 0x857f74, "tuft", 0.8, 0.3, 0.8),
    "steep_hillside": ("thicket", 1.6, 1.2, 0.1, 0.5, False, 0x4d6a3a, "tree", 0.8, tree_heights.usual("side_piece_hillside"), 0.35),
    "bank": ("mound", 2.0, 0.7, 0.1, 0.5, False, 0x6b5a45, "tuft", 0.7, 0.3, 0.8),
    "gully": ("mound", 1.8, 0.7, 0.1, 0.5, False, 0x6b5a45, "stone", 0.5, 0.3, 0.7),
    "ditch": ("mound", 1.8, 0.65, 0.1, 0.5, False, 0x6b5a45, "reed", 0.6, 0.35, 0.8),
    "stream_bed": ("stone", 0.9, 0.6, 0.1, 0.5, False, 0x8c8679, "reed", 0.6, 0.4, 0.8),
    "forest_edge": ("thicket", 1.8, 1.4, 0.1, 0.5, False, 0x3f6232, "tree", 0.8, tree_heights.usual("side_piece_wood_edge"), 0.4),
    "deadfall": ("log", 2.8, 0.9, 0.1, 0.3, True, 0x6a5238, "mound", 1.2, 0.4, 0.5),
    "bramble": ("thicket", 1.8, 1.6, 0.1, 0.5, False, 0x4a5a2c, "tuft", 0.7, 0.3, 0.6),
    "lone_tree": ("tree", 1.0, tree_heights.usual("side_piece_lone"), 0.05, 0.3, False, 0x5a4a30, "mound", 1.4, 0.8, 1.2),
    "reed_bed": ("reed", 1.3, 1.9, 0.1, 0.5, False, REED_GREEN, "tuft", 0.6, 0.3, 0.6),
    "marsh_pool": ("reed", 1.3, 1.9, 0.1, 0.5, False, REED_GREEN, "tuft", 0.6, 0.3, 0.6),
    "tussock": ("tuft", 1.1, 0.4, 0.1, 0.5, False, SEDGE, "tuft", 0.5, 0.25, 0.3),
    "shore": ("stone", 1.0, 0.7, 0.1, 0.5, False, 0x8c8679, "reed", 0.6, 0.4, 0.6),
    "hedgerow": ("thicket", 1.8, 1.5, 0.1, 0.5, False, 0x3f6232, "tuft", 0.6, 0.3, 0.5),
    "garden_hedge": ("thicket", 1.8, course_heights.height_of("hedge"), 0.05, 0.1, False, 0x3f6232, "tuft", 0.6, 0.3, 0.0),
    "drystone_wall": ("field_wall", 0.6, 1.2, 0.1, 0.6, True, 0x9a9486, "stone", 0.4, 0.25, 0.0),
    "broken_wall": ("wall_broken", 3.6, 1.3, 0.1, 0.3, True, 0x9a9486, "stone", 0.4, 0.25, 0.6),
    "ruined_wall": ("field_wall", 0.6, 0.9, 0.1, 0.3, True, 0x8c8679, "rubble", 0.9, 0.5, 0.0),
    "town_wall": ("wall", 2.0, 3.2, 0.1, 0.3, True, 0xa8a294, "stone", 0.5, 0.3, 0.1),
    "palisade": ("post", 0.8, course_heights.height_of("palisade"), 0.1, 0.3, True, 0x7a6244, "tuft", 0.5, 0.3, 0.0),
    "fence": ("fence", 2.0, course_heights.height_of("fence"), 0.2, 0.4, True, 0x8b6b45, "tuft", 0.6, 0.3, 0.4),
    "field_fence": ("fence", 2.0, course_heights.height_of("fence"), 0.2, 0.4, True, 0x8b6b45, "tuft", 0.6, 0.3, 0.4),
    "building_back": ("wall", 2.5, 3.0, 0.1, 0.3, True, 0xa09a8c, "stone", 0.5, 0.3, 0.3),
    "dune": ("mound", 2.5, 1.0, 0.1, 0.5, False, 0xc8b88a, "tuft", 0.7, 0.3, 0.8),
    "rapids": ("rock", 1.6, 1.4, 0.2, 0.5, False, 0x7f7a70, "stone", 0.6, 0.35, 0.0), "marsh_scrub": ("thicket", 1.8, 1.3, 0.1, 0.5, False, 0x56603f, "reed", 0.6, 0.35, 0.5),
}
DEFAULT_KIND = "bramble"
FOOT_ROUND = 0.5
GROW = {"wall": 1.4, "fence": 1.4, "log": 1.5, "tree": 1.0, "post": 1.4, "field_wall": 1.4, "field_wall_short": 1.4, "lintel": 1.0, "step": 1.0, "cobble": 1.0,
        "wall_broken": 1.4, "fence_fallen": 1.0, "ruin_run": 1.4, "ruin_breach": 1.4, "ruin_run_numenorean": 1.4}
MIN_H = 0.6
STRAIGHT_KINDS = ("fence", "field_fence", "drystone_wall", "broken_wall", "ruined_wall", "building_back", "town_wall", "palisade", "rapids")
WALL_BESIDE = 2.0
WALL_RUBBLE = (1.5, 1.9)
NAMED_RUBBLE = (gap_rule.CLOSE_H + 0.05, gap_rule.CLOSE_H + 0.4)
WALL_BOX_KINDS = ("drystone_wall", "ruined_wall")
SINK_MOST = {"field_wall": 1.0 / 3.0}
ALONG_MESHES = ("field_wall", "field_wall_short", "wall_broken")
LONG_MESHES = ("wall", "field_wall", "field_wall_short", "fence", "wall_broken", "fence_fallen", "ruin_run", "ruin_breach", "ruin_run_numenorean")
DESOLATION: dict = {}
RUIN_MAKE: dict = {}
PLACES: dict = {}
WALL_BOX = 0.6
WALL_TALL = (1.5, 1.8)
NAMED_TALL = (gap_rule.CLOSE_H + 0.05, gap_rule.CLOSE_H + 0.3)
RUIN_TALL = (1.8, 2.3)
RUIN_STUB = (0.25, 0.45)
RUIN_SECTION = (1.8, 5.0)
RUIN_BREAKS = (0.3, 0.45)


def line(g, kind, u):
    """Where a piece of `kind` stands across the side at u: a built line on the side's own line, a natural course on the wandering centreline."""
    if kind in STRAIGHT_KINDS:
        return max(g.lo + 0.4, min(g.hi - 0.4, 0.0))
    return g.centre(u)


def rubble_of(g, rng, p):
    """A wall piece turned into a heap of rubble that closes (a ruin wall's break)."""
    p.mesh, p.yaw = "rubble", rng.uniform(0, 2 * math.pi)
    p.h = rng.uniform(*(NAMED_RUBBLE if rise.named(g, p.kind) else WALL_RUBBLE))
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


class Ground:
    """height_fine read as GroundHeight.land_at_point() does: `per` points a cell, the grid's triangles cut by parity. `fine` is [rows, cols] (north
    to south); the cuts of cuts.bin (cliff faces) are not read: the ground between a cut's two sides is the triangles'. Outside the box it is 0."""

    def __init__(self, fine, west, north, wide, deep, per=8, cuts=None, sheet=None):
        self.fine, self.west, self.north, self.wide, self.deep, self.per = np.asarray(fine, np.float32), west, north, wide, deep, per
        self.cuts = cuts
        self.sheet = sheet
        self.closed = None
        self.by_key = None
        self.doorways = ()

    def of(self, key):
        """The ground the pieces of side `key` stand on (side_frames.side_grounds(): `by_key`; this one where no layer says otherwise)."""
        return self if self.by_key is None else self.by_key(key)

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

    def cut_span(self, X, Y):
        """(low, high) corner of the quad of the grid's points under (X, Y) where a cut of cuts.bin splits it, NaN where none does: the drawn step
        lies anywhere in the quad, so what stands on it reads both."""
        X = np.asarray(X, float)
        if self.cuts is None:
            return np.full(X.shape, np.nan), np.full(X.shape, np.nan)
        px = (X / CELL - (self.west - 0.5)) * self.per - 0.5
        py = ((self.north + 0.5) - np.asarray(Y, float) / CELL) * self.per - 0.5
        ix, iy = np.floor(px).astype(np.int64), np.floor(py).astype(np.int64)
        w, d = self.wide * self.per - 1, self.deep * self.per - 1
        x0, x1, y0, y1 = np.clip(ix, 0, w), np.clip(ix + 1, 0, w), np.clip(iy, 0, d), np.clip(iy + 1, 0, d)
        c = self.cuts
        split = ((c[y0, x0] & 3) != 0) | ((c[y0, x1] & 2) != 0) | ((c[y1, x0] & 1) != 0)
        if not split.any():
            return np.full(X.shape, np.nan), np.full(X.shape, np.nan)
        corners = [self.fine[y, x].astype(float) for y in (y0, y1) for x in (x0, x1)]
        return np.where(split, np.minimum.reduce(corners), np.nan), np.where(split, np.maximum.reduce(corners), np.nan)

    def cut_at(self, X, Y):
        """Whether the quad under (X, Y) is split by a cut of cuts.bin."""
        return np.isfinite(self.cut_span(X, Y)[0])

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


def ground_of(world):
    """The Ground of a bake folder (a path or a WorldFolder): world.json's height_fine block and box, height_fine.bin, the cuts and the water
    sheet it names (a bake folder without them is broken: raises)."""
    from bake.shared import fineio, world_io
    folder = world_io.as_folder(world)
    w = folder.meta
    hf = w["height_fine"]
    flat = fineio.read_fine(folder.path("height_fine.bin"), hf.get("codec", "zstd"), hf["width"] * hf["height"])
    per = hf["points_per_cell"]
    box = w["box"]
    shape = (hf["height"], hf["width"])
    spec = w["surface"]["cuts"]
    if (int(spec["height"]), int(spec["width"])) != shape:
        raise ValueError("%s: cuts %dx%d, height_fine %dx%d" % (folder.path(world_io.META), spec["width"], spec["height"], hf["width"], hf["height"]))
    cuts = world_io.read_raster(folder, spec)
    sheet = sw.sheet_of(folder, w, shape)
    return Ground(flat.reshape(shape).astype(np.float32), box["west"], box["north"], hf["width"] // per, hf["height"] // per, per, cuts, sheet)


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

    def seen(self, look):
        self.look = look
        return self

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

    floor = None
    look = None


def plan_to_world(pt):
    return pt[0] * CELL - PLAN_SHIFT, pt[1] * CELL - PLAN_SHIFT


def geo_of(world, e, rec, runs):
    """The Geo of an edge record, or None where the edge has no frame on the land."""
    rooms = world["rooms"]
    a = rooms.get(e["a"])
    if a is None or e.get("dir_a") not in pw.SIDES:
        return None
    p, q = pw.stretch_of(rooms, e)
    n = pw.SIDES[e["dir_a"]]
    key = e["key"]
    if "blocker" in rec:
        d = rec["depth"]
        lo, hi = -d["a"], d["b"] + d["beyond"]
        run = runs.get(rec["run"], {})
        course = run.get("course") or sc.run_course(key, 1, d["total"])
        return Geo(key, plan_to_world(p), plan_to_world(q), n, lo, hi, course, rec["at"][0], rec["at"][1], rec["forward"])
    half = ENCLOSURE_BAND / 2.0
    return Geo(key, plan_to_world(p), plan_to_world(q), n, -half, half, sc.run_course(key, 1, ENCLOSURE_BAND))


class Piece:
    """r is the footing radius (the hull T1 tests: the contact patch, half the visible radius of a round stand-in), wr the visible radius (corridor
    tests, the file), ar the half length along the side's line (the gap tests)."""
    __slots__ = ("mesh", "role", "u", "v", "r", "wr", "ar", "h", "yaw", "tint", "blo", "bhi", "lift", "x", "y", "z", "kind", "k", "shut", "most", "deep", "held_up", "moved", "floor", "joins", "under")

    def __init__(self, g, mesh, role, u, v, r, ar, h, yaw, col, blo, bhi, kind, lift=0.0, wr=None):
        self.mesh, self.role, self.u, self.v, self.r, self.ar, self.h, self.yaw, self.tint = mesh, role, u, v, r, ar, h, yaw, col
        self.wr = r if wr is None else wr
        self.blo, self.bhi, self.lift, self.kind = blo, bhi, lift, kind
        self.x, self.y = g.xy(u, v)
        self.z = 0.0
        self.k, self.shut = 1.0, False
        self.most = rise.most_of(g, kind, mesh, role)
        self.deep = 1.0
        self.held_up = False
        self.moved = 0.0
        self.floor = None
        self.joins = None
        self.under = None


def piece_height(kind, w, scale=1.0):
    wm, hm = SPEC.get(kind, SPEC[DEFAULT_KIND])[1:3]
    return hm if kind in WALL_BOX_KINDS else sparse.scrub_h(kind, max(MIN_H, hm * (w / wm) ** 0.6) * scale, scale)


def make(g, rng, kind, role, u, w, v, scale=1.0):
    """One piece of `kind`'s core mesh, width w, at (u, v) on the side."""
    mesh, wm, hm, blo, bhi, linear, col, *_ = SPEC.get(kind, SPEC[DEFAULT_KIND])
    boxed = kind in WALL_BOX_KINDS
    h = piece_height(kind, w, scale)
    if boxed:
        w = min(w, 1.0)
        yaw = g.dir
    elif kind == sb.GARDEN_HEDGE or (kind in STRAIGHT_KINDS and mesh in LONG_MESHES):
        yaw = g.dir
    else:
        yaw = g.dir + rng.uniform(-0.1, 0.1) if mesh in LONG_MESHES else (g.dir + rng.uniform(-1.2, 1.2) if mesh == "log" else g.dir + rng.uniform(-0.3, 0.3) + math.pi * rng.randint(0, 1) if mesh == "thicket" else rng.uniform(0, 2 * math.pi))
    if mesh in LONG_MESHES + ("log",) or boxed:
        dy = yaw - g.dir
        ar = w / 2.0 * abs(math.cos(dy)) + 0.15 * abs(math.sin(dy))
    else:
        ar = (w / 2.0 if mesh != "tree" else min(w, 1.0) / 2.0) * gap_rule.HEAP_CREST.get(kind, gap_rule.HEAP_CREST.get(mesh, 1.0))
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


def lay_stone_wall(g, rng, kind, u0, u1, role="core", tall=None, short=False, beside=(False, False)):
    """A dry-stone or ruin wall's base course over [u0, u1] (FIX.396: bake/side_pieces/side_stones.py); `tall` its top where it must meet one; `short`:
    in short pieces where the family has them (FIX.1632: a stretch whose modules failed their footing); `beside`: wall on its left and right."""
    return ss.lay_stone_wall(sys.modules[__name__], g, rng, kind, u0, u1, role, tall, short, beside)


def lay_course(g, rng, kind, u0, u1, role="core", raw=False, beside=(False, False)):
    """Clusters along [u0, u1] of the side, then a cover row behind every gap. Returns the pieces (core, cover, dressing). A see-through or low kind is
    closed by its closer with its own look as dressing (bake/side_pieces/side_sparse.py, FIX.496b, FIX.375) unless `raw` (a marsh's pools behind its closing line).
    `beside`: whether wall stands on the left and the right of the stretch (a stone wall's sliver reaches into it, lay_stone_wall())."""
    if not raw and (kind in sparse.KINDS or (kind in sparse.LOW and role != "small")):
        return sparse.lay(sys.modules[__name__], g, rng, kind, u0, u1, role)
    if not raw and role != "small" and rise.screened(g, kind):
        return rise.lay_screened(sys.modules[__name__], g, rng, kind, u0, u1, role)
    if kind in WALL_BOX_KINDS:
        return lay_stone_wall(g, rng, kind, u0, u1, role, beside=beside) if u1 - u0 >= 0.3 else []
    if kind == "palisade":
        return sb.lay_palisade(sys.modules[__name__], g, rng, None, u0, u1, role) if u1 - u0 >= 0.3 else []
    mesh, wm, hm, blo, bhi, linear, *_ = SPEC.get(kind, SPEC[DEFAULT_KIND])
    out, spans = [], []
    if u1 - u0 < 0.3:
        return out
    if kind == "lone_tree":
        uc = (u0 + u1) / 2.0
        tree = make(g, rng, kind, "hero", uc, 1.0, g.centre(uc))
        tree.h = tree_heights.draw("side_piece_lone", rng)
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
        else:
            n = rng.randint(3, 12)
            n_hero = 2 if n >= 8 and rng.random() < 0.4 else 1
            n_mid = rng.randint(2, 4)
            n_small = min(max(0, n - n_hero - n_mid), int(0.4 * n))
            classes = ["hero"] * n_hero + ["mid"] * n_mid
            rng.shuffle(classes)
        coff = 0.0 if straight or linear else rng.uniform(-0.25, 0.25) * g.span()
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
                    rubble_of(g, rng, p)
                elif roll < RUIN_BREAKS[0] + RUIN_BREAKS[1]:
                    p.h = rng.uniform(0.25, 0.4)
            out.append(p)
            bigs.append(p)
            if p.h >= way_clear.WALL_H and rise.stout(sys.modules[__name__], p):
                spans.append((uc - p.ar, uc + p.ar))
            out.extend(dress(g, rng, kind, p))
            u += w * (0.75 if linear else rng.uniform(0.35, 1.0))
        for _ in range(n_small if bigs else 0):
            a_ = rng.choice(bigs)
            w = wm * rng.uniform(0.35, 0.6)
            uc = max(w / 2, min(g.L - w / 2, a_.u + rng.uniform(-0.9, 0.9) * a_.wr))
            side = 1.0 if rng.random() < 0.5 else -1.0
            v = a_.v + side * (a_.wr + w / 2) * rng.uniform(0.3, 0.8)
            v = max(g.lo + 0.3, min(g.hi - 0.3, v))
            p = make(g, rng, kind, role, uc, w, v)
            out.append(p)
            if rise.stout(sys.modules[__name__], p):
                spans.append((uc - p.ar, uc + p.ar))
        u += rng.random() ** 1.5 * 3.0
    out.extend(cover(g, rng, kind, u0, u1, spans))
    return fallen.fallen_fences(sys.modules[__name__], g, rng, kind, out) if kind in fallen.FENCE_KINDS else out


def cover(g, rng, kind, u0, u1, spans, role="cover"):
    """Pieces in the layer behind, over every free span (> 0.3) of [u0, u1] the spans leave."""
    wm = SPEC.get(kind, SPEC[DEFAULT_KIND])[1]
    out = []
    for a, b in gap_rule.gaps(spans, u0, u1):
        if b - a < 0.3:
            continue
        n = max(1, int(math.ceil((b - a) / (wm * 1.3))))
        step = (b - a) / n
        for i in range(n):
            uc = a + step * (i + 0.5)
            side = 1.0 if rng.random() < 0.5 else -1.0
            v = max(g.lo + 0.3, min(g.hi - 0.3, line(g, kind, uc) + (0.0 if kind in STRAIGHT_KINDS else side * 0.25 * g.span())))
            w = step + 0.5 if SPEC[kind][0] in rise.LONG_ENOUGH + LONG_MESHES else max(step + 0.5, rise.STOUT)
            p = make(g, rng, kind, role, max(w / 2, min(g.L - w / 2, uc)), w, v)
            out.append(rubble_of(g, rng, p) if kind == "ruined_wall" else p)
    return out


def lay_side(g, rng, rec, plain_joins=False):
    """All pieces of a composed closed side: its main kind with the secondaries' stretches, the joins of an enclosure beside it. `plain_joins`: the
    side touches a room drawn smaller than its cell or elsewhere than its plan cell (world["unframed"]), whose gate is on the room's own side, not where this enclosure was framed: the
    joins are laid as the course's own role, so the client does not hand the whole edge back to its old builders (S4b B10: a "join" role marks an
    edge SidePieces.of() leaves out unless framed_here())."""
    main = rec["blocker"]
    sec = [dict(s, **{"from": max(0.0, s["from"]), "to": min(g.L, s["to"])}) for s in rec.get("secondary") or ()]
    sec = sorted((s for s in sec if s["to"] > s["from"]), key=lambda s: s["from"])
    out, at, last = [], 0.0, None
    for s in sec:
        if s["from"] > at:
            out.extend(lay_course(g, rng, main, at, s["from"], beside=(last in WALL_BOX_KINDS, s["kind"] in WALL_BOX_KINDS)))
        out.extend(sparse.stretch(sys.modules[__name__], g, rng, main, s))
        at, last = s["to"], s["kind"]
    if at < g.L:
        out.extend(lay_course(g, rng, main, at, g.L, beside=(last in WALL_BOX_KINDS, False)))
    for j in rec.get("joins") or ():
        c = plan_to_world(j["corner"])
        near_p = math.hypot(c[0] - g.px, c[1] - g.py) < math.hypot(c[0] - g.xy(g.L, 0)[0], c[1] - g.xy(g.L, 0)[1])
        span = (0.0, min(g.L, j["units"])) if near_p else (max(0.0, g.L - j["units"]), g.L)
        kind = j["kind"] if j["kind"] in SPEC else DEFAULT_KIND; out.extend(lay_course(g, rng, kind, span[0], span[1], "core" if kind == main or plain_joins else "join"))
    return out


def entrance_gap(g, rec):
    """(u centre, width) of the entrance on the side."""
    ent = rec["entrance"]
    return g.uv(ent["at"][0] - PLAN_SHIFT, ent["at"][1] - PLAN_SHIFT)[0], ent["width"]


def exit_way(g, uc, width, e=None, scale=1.0, leaf=False):
    if e:
        walk_opening.require_width(e, width)
    cx, cy = g.xy(uc, 0.0)
    w = {"key": g.key, "cx": cx, "cy": cy, "ax": g.nx, "ay": g.ny, "hw": min(width, way_clear.CLEAR_WAY) / 2.0, "hl": WAY_HALF_LEN, "u": uc, "w": width,
         "to": str((e or {}).get("across") or (e or {}).get("b") or ""), "h": way_clear.LEAF_CLEAR_H if leaf else way_clear.CLEAR_H}
    if scale < 1.0:
        w.update(hw=w["hw"] * scale, w=w["w"] * scale, hl=w["hl"] * scale, h=w["h"] * scale)
    return w


def corridor_of(g, rec, e=None, scale=1.0, leaf=False):
    """The exit's way as a record ({"to": the room it leads into, from edge `e`}): every way, a secret's too (FIX.793 S3: no wall runs whole
    over a way; the game draws its cover). A plate's entrance the bake lays (a frame's room, a way out of a frame laid on its face alone,
    side_portals) and a secret whose doorway or leaf shows (FIX.512: `whole` false) are ways like any (batch D4, FIX.597, decision 2): with no
    corridor a frame's ring ran across the door (Fornost 3893 north: ring:town modules over its doorway) and T0 filled the gap; the land pass
    leaves a plate's way laid apart before it asks (run()). exit_way() at the entrance's gap."""
    uc, w = entrance_gap(g, rec)
    return exit_way(g, uc, w, e, scale, leaf)


def window_width(way_sides, e, rid=None):
    """The width of edge `e`'s window (WaySides, the edge step's side rows: bake/ways/way_records.py window_of()) at room `rid`'s face, else at its
    first face with a flagged exit; CLEAR_WAY where the row has none."""
    row = way_sides.get(e.get("edge") or e["key"]) or {}
    for r in [rid] if rid else [r for r, f in ((e.get("a"), "exit_a"), (e.get("b"), "exit_b")) if r and e.get(f)]:
        win = way_records.window_of(row, r) if row else None
        if win and win.get("width"):
            return float(win["width"])
    return way_clear.CLEAR_WAY


def way_on(rooms, e, width, scale=1.0, leaf=False):
    """exit_way() at the middle of edge `e`'s stretch (coarse_bodies.stretch_of() on `rooms`: where side_compose stands every entrance), None
    where the edge has no line in `rooms`."""
    g = geo_of({"rooms": rooms}, e, {}, {})
    return exit_way(g, g.L / 2.0, width, e, scale, leaf) if g is not None else None


def flagged_ways(world, edges, ways, skip=()):
    """{key: corridor} of every side with a flagged exit (`exit_a` or `exit_b`, FIX.833: every exit of the map is one record's flag) that has no
    corridor in `ways` yet: an open way, a way to no room of the map (unmapped), a twin's, a knob's or a city's way. Nothing the pass lays, and
    nothing T3 lets stand, is in such a window but under the exceptions in `skip`: Fable's calls A and D (a way drawn as the marker of the wall
    over it, `over_wall`)."""
    out = {}
    for e in edges:
        key = e["key"]
        if key in ways or key in skip or key in out or e.get("dir_a") not in pw.SIDES or not (e.get("exit_a") or e.get("exit_b")):
            continue
        w = way_on(world["rooms"], e, window_width(world.get("way_sides") or {}, e), sm.scale_of(world, e), leaf_way(world, e))
        if w is not None:
            out[key] = w
    return out


def corridors_near(index, x0, y0, x1, y1):
    out = []
    for i in range(int(math.floor(x0 / CELL)) - 1, int(math.floor(x1 / CELL)) + 2):
        for j in range(int(math.floor(y0 / CELL)) - 1, int(math.floor(y1 / CELL)) + 2):
            out.extend(index.get((i, j), ()))
    return out


def columns(ps):
    return {"x": np.array([p.x for p in ps]), "y": np.array([p.y for p in ps]), "r": np.array([p.r for p in ps]), "h": np.array([p.h for p in ps]),
            "blo": np.array([p.blo for p in ps]), "bhi": np.array([min(p.bhi, SINK_MOST.get(p.mesh, p.bhi)) for p in ps]), "lift": np.array([p.lift for p in ps]),
            "grow": np.array([GROW.get(p.mesh, 3.0) for p in ps]), "most": np.array([p.most for p in ps]),
            "yaw": np.array([p.yaw for p in ps]), "along": np.array([p.mesh in ALONG_MESHES for p in ps], bool),
            "seen": np.array([p.wr / p.r if p.mesh in ROCK_MESHES and p.r > 0 else 1.0 for p in ps])}


def stand(ground, ps, on_cut=False, fell=None, steep=False, side=None):
    """T1 placement of a list of pieces: sets z (and the shrunk r, h), returns the pieces that stand and the count dropped. `on_cut`: the lip crags of a
    ridge (lay_lip) stand beside their cut's face by design, so the sheer-cut test is made on the middle only (the footing T1 is the same).
    A cut lower than CLOSE_H closes no side (gap_rule.land_closed()), so it carries what does (FIX.375). `side`: the Geo the pieces were laid on; a wall
    module of it that fails its footing is laid again in short pieces at their own heights (FIX.1632), whichever course or room laid it, and is not in `fell`."""
    if not ps:
        return [], 0
    c = columns(ps)
    z, r, h, ok = piece_footing.footing(ground, c["x"], c["y"], c["r"], c["h"], c["blo"], c["bhi"], c["lift"], c["grow"], c["most"], steep=steep, YAW=c["yaw"], ALONG=c["along"],
                                    SEEN=c["seen"])
    if ground.cuts is not None or ground.closed is not None:
        ring_x = c["x"][:, None] + (0.0 if on_cut else c["r"][:, None]) * piece_footing.RING_X[None, :]
        ring_y = c["y"][:, None] + (0.0 if on_cut else c["r"][:, None]) * piece_footing.RING_Y[None, :]
        if not on_cut and c["along"].any():
            t = c["r"][c["along"], None] * piece_footing.RING_X[None, :]
            ring_x[c["along"]] = c["x"][c["along"], None] + t * np.cos(c["yaw"][c["along"]])[:, None]
            ring_y[c["along"]] = c["y"][c["along"], None] + t * np.sin(c["yaw"][c["along"]])[:, None]
        ok &= ~(gap_rule.sheer(ground, ring_x, ring_y) | sw.over_pit(ground, ring_x, ring_y)).any(axis=1) | np.array([p.kind == "canopy" for p in ps], bool)
    keep, lost = [], []
    under = ground.at(c["x"], c["y"])
    for i, p in enumerate(ps):
        if ok[i]:
            p.under = float(under[i])
            if r[i] != p.r:
                k = r[i] / p.r
                p.ar *= k
                p.wr *= k
            p.z, p.r, p.h = float(z[i]), float(r[i]), float(h[i])
            top = rise.fence_top(ground, p)
            p.h = p.h if top is None else top - p.z
            keep.append(p)
        elif side is not None and relayable(p):
            lost.append(p)
        elif fell is not None:
            fell.append(p)
    again = relay(side, ground, keep, lost, steep) if lost else []
    return keep + again, len(ps) - len(keep) - len(lost)


def relayable(p):
    return p.mesh in ss.LONG_MODULES and p.role not in ("frame", "lintel", "mouth") and p.lift <= 0


def relay(g, ground, keep, lost, steep):
    """The stretches of the wall modules `lost` to their footing laid again in short pieces of the same height, each stood at its own height, the
    wall already standing beside a stretch reaching into a sliver of it (side_stones.short_run()). The one place the rule lives (FIX.1632)."""
    out = []
    for p in sorted(lost, key=lambda q: q.u):
        a, b = max(0.0, p.u - p.ar), min(g.L, p.u + p.ar)
        rng = random.Random(seed_of(g.key, "relay", round(p.u, 2)))
        laid = ss.model_run(sys.modules[__name__], g, rng, p.kind, p.role, p.mesh, a, b, p.h, True, wall_beside(keep + out, a, b))
        out.extend(stand(ground, laid, steep=steep)[0])
    return out


SHIFTS = (0.75, -0.75, 1.5, -1.5, 2.5, -2.5, 3.5, -3.5)
STEP_MOVERS = ROUND_MESHES + ("stone", "tuft", "reed")


def stand_across(g, ground, ps, counts=None, steep=False):
    """stand(), and a piece the ground cannot carry where it was laid (a step in the land under it: a cliff on the line) moved across its side's
    band, nearest first, to where the ground carries it, before it is dropped (as sw.nudge_dry() moves one out of the water). Laid on a floor
    level, such pieces stood half in the step's face; on the support they fell and opened the side (FIX.792: 21902|21915, 112027|112028)."""
    fell = []
    keep, _ = stand(ground, ps, fell=fell, steep=steep, side=g)
    for p in fell:
        if p.mesh not in STEP_MOVERS or p.role in ("frame", "lintel", "mouth") or p.lift > 0:
            continue
        v0 = p.v
        for dv in SHIFTS:
            if not g.lo <= v0 + dv <= g.hi:
                continue
            p.v = v0 + dv
            p.x, p.y = g.xy(p.u, p.v)
            moved, _ = stand(ground, [p], steep=steep)
            if moved:
                keep.append(p)
                if counts is not None:
                    counts["moved_off_steps"] += 1
                break
        else:
            p.v = v0
            p.x, p.y = g.xy(p.u, p.v)
    return keep, max(0, len(ps) - len(keep))


def clear_ways(ps, ways, ground, by=None):
    """Drop the pieces taller than CLEAR_H (a bridge's way: BRIDGE_CLEAR_H) that stand in a way of `ways` (T3, T9). Returns (kept, dropped); `by`, a
    Counter, gets the pieces dropped for a bridge's way under "bridge". A piece that reaches in at all goes: what a course rises to or gains (FIX.375)
    never takes from a doorway's width."""
    if not ps or not ways:
        return ps, 0
    X, Y = np.array([p.x for p in ps]), np.array([p.y for p in ps])
    R, H = np.array([p.wr for p in ps]), np.array([p.h for p in ps])
    bad = np.zeros(len(ps), bool)
    for w in ways:
        dx, dy = X - w["cx"], Y - w["cy"]
        along, across = dx * w["ax"] + dy * w["ay"], dx * -w["ay"] + dy * w["ax"]
        near = (np.abs(along) < w["hl"] + R) & (np.abs(across) < w["hw"] + R - way_clear.TOUCH) & (H > w.get("h", way_clear.CLEAR_H))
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
                    "hw": hw, "hl": hl, "h": way_clear.BRIDGE_CLEAR_H, "bridge": True, "u": 0.0, "w": 2 * hw})
        for side in sorted(ds & ({"north", "south"} if along_x else {"east", "west"})):
            ax, ay, ahw, ahl = sm.bridge_box(allr[rid], not along_x)
            sign = 1.0 if side in ("east", "north") else -1.0
            ax, ay = (ax + sign * ahl / 2.0, ay) if not along_x else (ax, ay + sign * ahl / 2.0)
            out.append({"key": "bridge:" + str(rid), "cx": ax, "cy": ay, "ax": 0.0 if along_x else 1.0, "ay": 1.0 if along_x else 0.0,
                        "hw": ahw, "hl": ahl / 2.0, "h": way_clear.BRIDGE_CLEAR_H, "bridge": True, "u": 0.0, "w": 2 * ahw, "approach": side})
    return out


def wall_lines(world, edges, sides):
    """The world segments of the sides a town or city wall already closes (a coarse town_wall body, a kit building wall): [(P, Q)]; never of a
    plate a frame draws elsewhere (`frame_of`: its map cell here is empty; MAPEDIT.411, 11432 south held "wall" with nothing drawn)."""
    allr = dict(world.get("plates") or {})
    allr.update(world["rooms"])
    out = []
    for e in edges:
        rec = sides.get(e["key"]) or {}
        if e.get("a") not in world["rooms"] and (world.get("frame_of") or {}).get(e.get("a")): continue  # noqa: E701
        room = allr.get(e.get("a"))
        city = rec.get("kit") == "building_wall" and any((allr.get(e.get(k)) or {}).get("terrain") == "CITY" for k in ("a", "b"))
        if not (str(e.get("coarse") or "").startswith("town_wall") or city):
            continue
        if room is None or e.get("dir_a") not in pw.SIDES:
            continue
        p, q = pw.corners_of(room, e["dir_a"])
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


def closes(p, k=None, floor=None):
    k = p.k if k is None else k
    over = p.h if floor is None else p.z + p.h - floor
    return over >= gap_rule.CLOSE_H * k and (p.lift <= 0 or p.role == "kit_wall") and p.role not in NONBLOCK_ROLES \
        and p.mesh not in sparse.MESHES


def blocking_spans(ps, k=1.0, floor=None):
    return [(p.u - p.ar, p.u + p.ar) for p in ps if closes(p, k, floor)]


def side_gaps(g, ps, ground, ways, extra=(), kind=None):
    """The free spans of the side as T0 fills it (census.gaps_of(): the pieces' shadow; with `kind`, where they make no barrier, FIX.496b)."""
    return census.gaps_of(sys.modules[__name__], g, ps, ground, ways, extra, kind)[0]


def off_ways(g, ground, ways, p):
    """A filler a way keeps out of its place (its reach in a bridge's approach beside the side, which the gap rule does not exempt: FIX.411, the
    course of the North Bruinen's bank by 7014 A Natural Bridge) moved across the band, nearest its place first, to where no way holds it and,
    unless water may hold it, the land is dry; where none is, in finer steps to where the piece itself ends with the band; as it was where no
    place is free."""
    if not ways or not clear_ways([p], ways, ground)[1]:
        return p
    u, v0, wet = p.u, p.v, sw.wets([p])[0]
    for edge, step in ((0.4, 0.25), (min(0.4, p.wr), 0.05)):
        for v in sorted(np.arange(g.lo + edge, g.hi - edge + 0.01, step), key=lambda v: (abs(v - v0), v)):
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


def wall_beside(ps, a, b):
    """(wall ends at `a`, wall begins at `b`): whether a standing wall piece reaches the left end and the right end of the gap [a, b]."""
    stone = [p for p in ps if p.mesh in ALONG_MESHES]
    return (any(abs(p.u + p.ar - a) < 0.3 or p.u - p.ar < a < p.u + p.ar for p in stone),
            any(abs(p.u - p.ar - b) < 0.3 or p.u - p.ar < b < p.u + p.ar for p in stone))


def wall_slot(kind, ps, a, b, attempt):
    if b - a >= gap_rule.GAP_MOST:
        return True
    return kind == "drystone_wall" and attempt < 2 and b - a >= gap_rule.WALL_SLOT_MIN and any(wall_beside(ps, a, b))


SHOW_MOST, SHOW_ROUNDS, SHOW_PLACES, SHOW_TALL, SHOW_H, SHOW_GROWN, SHOW_PAST = 1.2, 3, 4, 3.5, 7.0, 4.5, 1.0
SHOW_KINDS = {"town": ("palisade",), "field": ("fence", "palisade"), "wild": ("cliff_face",)}
SHOW_WIDE = {"palisade": 0.7, "fence": 1.8}
BROAD_LAST = {"drystone_wall"}


def over_seen(p, ground, floor):
    """How far piece `p` tops out over the higher of the ground at its foot and the room's `floor`."""
    here = float(ground.at(p.x, p.y))
    return p.z + p.h - (here if floor is None else max(here, floor))


def sunk_closer(p, g, ground, floor):
    return p.lift <= 0 and closes(p, floor=g.floor) and over_seen(p, ground, floor) < SHOW_MOST


def places_across(g, kind, ground, u, ps, band, most=SHOW_PLACES):
    """The places v across side `g`'s band at `u`: on the line of its course, then there and where pieces stand, the highest land first."""
    vs = np.array([*np.arange(g.lo + 0.4, g.hi - 0.39, 0.4), *(p.v for p in ps if abs(p.u - u) <= max(1.0, p.ar))])
    X, Y = g.xy(np.full(len(vs), u), vs)
    high = vs[np.argsort(-np.round(np.asarray(ground.at(X, Y), float), 2), kind="stable")] if len(vs) else vs
    return [float(v) for v in (line(band, kind, u), *high[:most])]


def within_band(g, p):
    """Moves `p` across side `g` until it reaches at most SHOW_PAST out of the band; whether it had to move. One too broad for that stays (out_of_band())."""
    lo, hi = g.lo - SHOW_PAST + p.wr, g.hi + SHOW_PAST - p.wr
    if p.mesh in LONG_MESHES or lo > hi or lo <= p.v <= hi:
        return False
    p.v = min(max(p.v, lo), hi)
    p.x, p.y = g.xy(p.u, p.v)
    return True


def out_of_band(g, p):
    return p.mesh not in LONG_MESHES and (p.v - p.wr < g.lo - SHOW_PAST - 0.01 or p.v + p.wr > g.hi + SHOW_PAST + 0.01)


def shown_filler(g, rng, kind, u, v, w, ground, support, ways, clear, floor, over, gap):
    """One filler at (u, v) that closes side `g`, shows and keeps to its band, else None: laid as tall as that takes, and as broad as such a height wants."""
    p = off_ways(g, ground, clear, inside_gap(g, make(g, rng, kind, "filler", u, w, v), *gap))
    p = rubble_of(g, rng, p) if kind in WALL_BOX_KINDS else p
    if floor is not None and p.mesh in LONG_MESHES and p.mesh not in ss.LONG_MODULES and floor + SHOW_MOST - float(support.at(p.x, p.y)) - 0.04 > SHOW_GROWN:
        return None
    p.h, ps = max(p.h, FILL_H), []
    for _ in range(SHOW_ROUNDS if p.mesh in ROCK_MESHES else 1):
        ps, way = clear_ways(rim.grown(sys.modules[__name__], g, [p], support), ways, ground)
        ps, _ = stand(support, sw.over_water(ps, ground), steep=True, side=g)
        if ps or way:
            break
        p.h *= 1.5
        if p.h > 2.0 * piece_footing.SLENDER * p.wr:
            rise.broaden(p, p.h / (2.0 * piece_footing.SLENDER))
    ps = rise.raised(sys.modules[__name__], g, ps, support, over)
    for _ in range(SHOW_ROUNDS):
        low = [p for p in ps if p.lift <= 0 and over_seen(p, support, floor) < SHOW_MOST]
        for p in low:
            p.h += FILL_H - over_seen(p, support, floor)
            slim = 2.0 * piece_footing.SLENDER if p.mesh in ROCK_MESHES else SHOW_TALL
            if p.h > slim * p.wr and (p.mesh in ROCK_MESHES or kind not in STRAIGHT_KINDS):
                rise.broaden(p, p.h / slim)
        moved = [p for p in ps if within_band(g, p)]
        if not low and not moved:
            break
        ps, _ = stand(support, ps, steep=True, side=g)
    ps, _ = clear_ways(ps, ways, ground)
    ps, _ = sw.out_of_water(ps, ground)
    return next((p for p in ps if closes(p, floor=g.floor) and over_seen(p, support, floor) >= SHOW_MOST and not out_of_band(g, p)
                 and p.h <= (SHOW_H if p.mesh in ROCK_MESHES else SHOW_GROWN)), None)


def show_kinds(g, kind, left, staked=False):
    """What show_side() fills side `g` with, a kind a round: the side's own, then what blocks a way in such a place; growth only where the side is growth.
    Stakes too where a wall stood; where T0 itself is open or stakes stand already, rock and stakes at the last."""
    own, last = sparse.closer_of(kind), ("cliff_face", "palisade") if left >= gap_rule.GAP_MOST or staked else ("palisade",) if kind in STRAIGHT_KINDS else ()
    return tuple(dict.fromkeys((own, *SHOW_KINDS.get(rise.seen(g).get("place", "wild"), ()), *last)))


def show_side(g, rng, kind, ps, ground, ways, counts, extra, support, over, clear, band, left):
    """FIX.2509: where loose fillers fell, or sit so deep that they top out under SHOW_MOST and close nothing one sees: fillers that show go into the
    gaps, on the highest land across the band, of the kinds of show_kinds(), a second time in narrower ones. Where none fits the side stays as it is."""
    floor = over if over is not None else g.floor
    kinds = show_kinds(g, kind, left, any(p.mesh == "post" and p.role == "filler" for p in ps))
    failed = set()
    for at, fk in enumerate(kinds[:1] + kinds + kinds):
        seen = [p for p in ps if closes(p, floor=g.floor) and (p.lift > 0 or over_seen(p, support, floor) >= SHOW_MOST)]
        wide = [(a, b) for a, b in census.gaps_of(sys.modules[__name__], g, seen, ground, ways, extra, sparse.closer_of(kind), band=band)[0] if b - a >= gap_rule.GAP_MOST]
        if not wide:
            break
        for a, b in wide:
            n = max(1, int(math.ceil((b - a) / (SHOW_WIDE.get(fk, 1.2) * (1.0 if at <= len(kinds) else 0.6)))))
            step = (b - a) / n
            for i in range(n):
                u = a + step * (i + 0.5)
                for v in places_across(g, fk, support, u, ps, band, SHOW_PLACES if at <= len(kinds) else None):
                    w = 0.8 if fk == "palisade" else step + 0.4
                    spot = (fk, u, v, w, a, b)
                    if spot in failed:
                        make(g, rng, fk, "filler", u, w, v)
                        continue
                    p = shown_filler(g, rng, fk, u, v, w, ground, support, ways, clear, floor, over, (a, b))
                    if p is not None:
                        counts["filler_shown"] += 1
                        ps = ps + [p]
                        break
                    if fk not in WALL_BOX_KINDS:
                        failed.add(spot)
    return ps


def close_side(g, rng, kind, ps, ground, ways, counts, extra=(), whole=False, support=None, over=None, beside=()):
    """T0 on one side: fillers into every gap of 0.9 or more (and every slot of gap_rule.WALL_SLOT_MIN or more beside wall pieces in an unscreened
    drystone_wall during the wall-module rounds), up to FILL_ROUNDS times, stood on `support` (else `ground`), eye high over the room's floor `over`
    (side_rise.raised()). `beside`: other rooms' ways this side's course does not clear (side_small.in_way()): no filler goes into one while there is
    room across the band. Returns (pieces, widest gap left)."""
    clear = list(ways) + list(beside)
    band = rise.behind(sys.modules[__name__], g) if rise.screened(g, kind) else g
    said, kind = kind, sparse.closer_of(kind) if band is g else rise.SCREEN
    moria = rise.seen(g).get("place") == "moria"
    spare = "cliff_face" if kind == "ruined_wall" and not moria else DEFAULT_KIND
    for attempt in range(FILL_ROUNDS):
        free, bridge, left = census.gaps_of(sys.modules[__name__], g, ps, ground, ways, extra, kind, attempt >= 2, whole, band)
        small = 0.6 ** (1 if attempt == 3 and kind in BROAD_LAST else attempt)
        wide = [(a, b) for a, b in free if wall_slot(kind, ps, a, b, attempt)]
        if not wide and not bridge:
            break
        counts["filler_clusters"] += len(wide) + bool(bridge)
        fk = kind if attempt < 2 or SPEC[kind][5] is False or kind == "drystone_wall" or (kind == "ruined_wall" and attempt < FILL_ROUNDS - 2) else spare
        add = [off_ways(g, ground, clear, make(g, rng, fk if fk not in WALL_BOX_KINDS else spare, "filler", u, max(0.5, small), sw.dry_v(g, ground, u, v))) for u, v in bridge]
        for piece in add:
            piece.h = max(piece.h, FILL_H)
        for a, b in wide:
            if fk in WALL_BOX_KINDS and attempt < 2:
                add.extend(rubble_of(g, rng, p) if fk == "ruined_wall" else p for p in lay_stone_wall(g, rng, fk, a, b, "filler", short=attempt == 1, beside=wall_beside(ps, a, b)))
                continue
            n = max(1, int(math.ceil((b - a) / (1.6 * small))))
            step = (b - a) / n
            for i in range(n):
                uc = a + step * (i + 0.5)
                piece = off_ways(g, ground, clear, inside_gap(g, make(g, rng, fk, "filler", uc, max(0.35, step + 0.6 * small), sw.dry_v(g, ground, uc, line(band, kind, uc))), a, b))
                piece.h = max(piece.h, FILL_H)
                add.append(rubble_of(g, rng, piece) if fk in WALL_BOX_KINDS else piece)
        add, _ = clear_ways(rim.grown(sys.modules[__name__], g, add, ground if support is None else support), ways, ground)
        add, _ = stand_across(g, ground if support is None else support, sw.over_water(add, ground), steep=attempt >= FILL_ROUNDS - 3)
        for p in add:
            p.h = max(p.h, FILL_H)
        add = rise.raised(sys.modules[__name__], g, add, ground if support is None else support, over)
        add, _ = clear_ways(add, ways, ground)
        add, _ = sw.out_of_water(add, ground)
        add = add if g.floor is None else [p for p in add if closes(p, floor=g.floor)]
        counts["filler_pieces"] += len(add)
        ps = ps + add
    else:
        left = census.gaps_of(sys.modules[__name__], g, ps, ground, ways, extra, kind, band=band)[2]
    floor, support = over if over is not None else g.floor, ground if support is None else support
    if moria or (left < gap_rule.GAP_MOST and not any(sunk_closer(p, g, support, floor) for p in ps)):
        return ps, left
    ps = show_side(g, rng, said, ps, ground, ways, counts, extra, support, over, clear, band, left)
    return ps, left if left < gap_rule.GAP_MOST else census.gaps_of(sys.modules[__name__], g, ps, ground, ways, extra, kind, band=band)[2]


LETTER_OF = {name: letter for letter, name in sr.vocab.names(4).items()}


def opened_keys(edges, opened, letters):
    return census.opened_keys(LETTER_OF, edges, opened, letters)


GEM_HELD = "gem"
HOUSE_HELD = "house"
OUTSIDE_HELD = ("model", st.ICON, GEM_HELD, HOUSE_HELD)


KIT_COURSE = {"natural": "crag", "worked": "building_back"}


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


def off_centres(ps, spans):
    """`ps` less the pieces whose centre lies in one of `spans` (u0, u1) along their side: a kit wall laid round a stretch another key owns
    (owners_before(); the coordinator's one rule, 2026-12-03: a module goes when its centre lies in the ceded span)."""
    return [p for p in ps if not any(a - 1e-6 <= p.u <= b + 1e-6 for a, b in spans)] if spans else ps


def coursed(rec):
    """Whether side record `rec` lays a course candidates() can trim: a blocker, an enclosure or a body, the three it lays by. A cave mouth trims
    only such a side (prepare()'s `trimmed`: its course laid past the mouth's footprint); an open side under a mouth lays nothing, as anywhere."""
    return "blocker" in rec or "enclosure" in rec or bool(sb.body_of(rec))


def free_line(key, rec, trimmed):
    """Whether record `rec` of `key` lays no course on its line: a free arch's enclosure (side_frame.free_arch(): no run either side, nothing to
    close) whose face no cave mouth trims (a trimmed face lays its course past the mouth's footprint). The one test the layer lays by and
    owners_before() plans by."""
    return fr.free_arch(rec) and key not in trimmed


def off_given(ps, spans, tiled=()):
    """`ps` laid round the stretches `spans` (u0, u1) another key owns (owners_before()). The pieces of the roles `tiled` stand as laid: the layer
    that laid them tiled them up to the spans (side_kits.TILED: a kit wall's modules, ADR 0403, a house row's; a ring's, city_ring.laid_round()).
    Any other kit piece (a doorway's piece, a post) goes by its centre (off_centres()), any other piece by its reach, as round a plot model
    (side_small.off_spans())."""
    if not spans:
        return ps
    kit = [p for p in ps if p.role.startswith("kit_") and p.role not in tiled]
    rest = [p for p in ps if not p.role.startswith("kit_")]
    return [p for p in ps if p.role in tiled] + off_centres(kit, spans) + sm.off_spans(rest, spans)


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


def prepare(world, edges, doc, ground, flat=(), bridges=(), support=None, beside=()):
    sides, runs = dict(doc["sides"]), doc.get("runs") or {}
    fallen.load(sys.modules[__name__], world, edges)
    edges = side_miniature.unbodied(world, [dict(e, kind="closed") if e.get("kind") == "void" else e for e in edges])
    by_key = {e["key"]: e for e in edges}
    touch = sc.forest_touch(world, edges) if flat else set()
    geos, ways, index, counts = {}, {}, {}, Counter()
    for b in list(bridges) + list(beside):
        index.setdefault((int(math.floor(b["cx"] / CELL)), int(math.floor(b["cy"] / CELL))), []).append(b)
    walls = wall_index(wall_lines(world, edges, sides))
    wall_extra, bridge_sides = {}, {}
    unproven = {}
    interface = sc_city.interface_keys(world, edges) - {k for k, r in sides.items() if r.get("blocker") in (sk.KIT, cn.CANOPY)}
    interface |= sc_city.laid_keys(edges, aloft_tree.laid_rooms(), aloft_tree.walled_rooms())
    gems = sc_city.gem_keys(world, edges) - interface
    gem_lines = {k for k in gems if by_key.get(k, {}).get("kind") in ("closed", "void")}
    touching, framed_minis = side_miniature.touching(world, edges), world.get("mini_framed") or set()
    crowned = crown_cells.faced(world, edges)
    plots = dict({k: st.ICON for k, sid in touching.items() if sid in framed_minis}, **{k: GEM_HELD for k in gem_lines})
    takers, taken, plot_spans = world.get("takers") or [], {}, {}
    city = interface | (gems - gem_lines); seated = {k: sid for k, sid in touching.items() if sid not in framed_minis}; deck = sm.deck_sides(bridges, edges) - city; bridge_open = sm.bridge_open_sides(edges) - city - deck
    made_fine, landed, held, why, lone, inside, unreached, laid_inside = set(), set(), {}, {}, {}, {}, set(), set()
    over = world.get("over") or sm.model_rooms(world, edges)
    buildings = world.get("buildings") or {}
    knobs = world.get("mouth_knobs") or {}
    model_boxes = sm.model_boxes(world, over, edges)
    mouth_laid, trimmed, entered = world.get("mouth_laid") or {}, {}, {}
    sides.update(sm.untwinned(sides, by_key, over, world.get("rooms"), world.get("mini_storeys")))
    closed_lines = stretches.closed_lines(world["rooms"], [e for e in edges if e.get("kind") in ("closed", "void") and not (e.get("exit_a") or e.get("exit_b"))])
    over_wall = {k: k for k, rec in sides.items() if rec.get("over_wall")}
    courses = sm.course_lines(world["rooms"], [by_key[k] for k, r in sides.items()
                                               if k in by_key and not r.get("same_as") and ("blocker" in r or "enclosure" in r or sb.body_of(r))])
    together = stretches.drawn_together(world)
    housed = (world.get("places") or {}).get("housed") or {}
    face_key = {face: k for k in by_key for face in side_key.sides_of(k)}
    side_hand.check_housed_ways(housed, by_key, face_key)
    for key, rec in list(sides.items()):
        e = by_key.get(key)
        if rec.get("reason") == edge_way.UNSEEN_LOOK:
            held[key] = edge_way.UNSEEN_LOOK; counts["unseen_way_faces"] += 1; continue
        if housed and e and not rec.get("same_as") and (faces := side_key.sides_of(key)) and all(f in housed for f in faces):
            held[key] = HOUSE_HELD; counts["house_sides_held"] += 1; continue
        if key in city and e and not rec.get("same_as") and ("blocker" in rec or "entrance" in rec or sb.body_of(rec)):
            counts["city_sides_without_pieces"] += 1; continue
        if key in deck and e and not rec.get("same_as") and ("blocker" in rec or "entrance" in rec or sb.body_of(rec)):
            dg = geo_of(world, e, rec, runs)
            if dg is None or not hold_proofs.holds_cover(sm.deck_spans(bridges, e, dg), dg.L):
                unproven[key] = "bridge"
            held[key] = "bridge"; counts["bridge_deck_sides"] += 1; continue
        if key in bridge_open and not rec.get("same_as") and ("blocker" in rec or "entrance" in rec or sb.body_of(rec)) \
                and rec.get("blocker") != sk.KIT and rec.get("reason") != "kit_client":
            held[key] = sc.UNSTATED; counts["bridge_open_sides"] += 1; continue
        if key in seated and e and key not in city and not side_miniature.kept(rec):
            held[key] = side_miniature.HELD; counts["miniature_land_sides"] += 1; continue
        if key in crowned and e and key not in city and not rec.get("same_as"):
            held[key] = crown_cells.HELD; counts["crown_faced_sides"] += 1; continue
        body = sb.body_of(rec)
        if key in flat and e and not rec.get("same_as") and ("blocker" in rec or "entrance" in rec or body):
            rec = sides[key] = sc.on_flat(world, e, rec, touch)
            counts["flat_recomposed"] += 1
        if e and key not in city and str(rec.get("coarse") or "").startswith("hand:") and not sm.up_tree(world, e):
            g = sb.geo_of(sys.modules[__name__], world, e, sb.LAND[0])
            shut = g is not None and sb.land_closes(sys.modules[__name__], g, ground)
            if shut and not sb.face_shown(g, ground):
                rec = sides[key] = dict(rec, foot=True)
                body = sb.body_of(rec)
            elif not shut and rec.get("fine"):
                rec = sides[key] = dict(rec, stands_back=True)
                body = sb.body_of(rec)
            else:
                landed.update({key} if shut else ())
                why.update({} if shut else {key: "hand_open"})
                continue
        if e and key not in city and rec.get("reason") == "kit_client" and sk.lone_face(world, e):
            e = sk.lone_face(world, e)
            key, rec = e["key"], sk.record(world, e)
            sides[key], lone[key] = rec, e["edge"]
        elif e and key not in city and rec.get("reason") == "kit_client" and e.get("kind") in ("closed", "void") and sk.decide(world, e) == "lay":
            rec = sides[key] = sk.record(world, e)
        e = sk.lone_face(world, e, way=True) or e if e and rec.get("lone") and rec.get("blocker") == sk.KIT else e
        reach, model_taken = None, []
        if e and not rec.get("same_as") and ("blocker" in rec or "enclosure" in rec) and any(r in model_boxes for r in sm.rooms_of(e)):
            g0 = geo_of(world, e, rec, runs)
            if g0 is not None:
                model_taken = sm.model_spans(model_boxes, e, g0)
                covered = hold_proofs.holds_cover(model_taken, g0.L)
                reach = {(r, d): covered for r, d in ((e.get("a"), e.get("dir_a")), (e.get("b"), e.get("dir_b"))) if r}
        if e and not rec.get("same_as") and sm.under_model(e, rec, over, inside, key, reach, unreached, open_world=bool(world.get("open_world"))):
            unseen = sm.model_unseen(world, e, over, rec)
            if not unseen or not sk.kitted(e, unseen):
                held[key] = "model"
                counts["model_room_sides" if not unseen else "model_sides_unkitted"] += 1
                continue
            rec = sides[key] = sk.inside_record(world, e, rec)
            inside[key] = sorted(r for r in sm.rooms_of(e) if r in over)
            laid_inside.add(key); counts["model_sides_laid_inside"] += 1
        elif key in unreached and model_taken and not sm.inside_kit(rec):
            taken[key] = model_taken
        spans = sm.face_spans(e, rec, mouth_laid, ground.of(key), lambda: geo_of(world, e, rec, runs), gap_rule.GAP_MOST, knobs,
                              lambda e: sm.line_kept(world["rooms"], courses, e, together)) if e and not rec.get("same_as") else None
        if spans is not None:
            entered[key] = rec
            sides[key] = rec = {k: v for k, v in rec.items() if k != "entrance"}; trimmed[key] = spans; counts["mouth_sides_trimmed"] += 1
        under = (mouth_laid or knobs) and e and not e.get("rim_only")
        if under and not rec.get("same_as") and key not in trimmed and not built_wall(rec) and sm.under_mouth(e, mouth_laid, sm.mouth_ends(world, e), ground.west, ground.north, knobs):
            hold = sm.mouth_hold(e, mouth_laid, knobs, sm.mouth_ends(world, e), ground, lambda: geo_of(world, e, rec, runs))
            if hold is None or hold_proofs.holds_cover(*hold):
                held[key] = sm.KNOB if hold is None else "mouth"; counts["mouth_sides"] += 1
                plot_spans.update({} if hold is None else {key: (hold[0], round(hold[1], 3))}); continue
            if coursed(rec):
                trimmed[key] = hold[0]; counts["mouth_sides_coursed"] += 1
        if e and rec.get("plate") and "blocker" in rec and not rec.get("same_as"):
            rec = sides[key] = sk.record(world, e) if sk.decide(world, e) == "lay" else {k: v for k, v in rec.items() if k != "plate"}
            counts["plate_sides_laid"] += 1
        if not e or rec.get("same_as") or not ("blocker" in rec or "entrance" in rec or body or key in trimmed):
            held.update({key: sh.OPEN} if rec.get("reason") == sh.OPEN else {}); continue
        g = sb.geo_of(sys.modules[__name__], world, e, body) if body else geo_of(world, e, rec, runs)
        if g is None and body:
            why[key] = "indoor_body"
        if e and "entrance" in rec and (wall := sc.hand_marked(world, e)):
            over_wall[key] = wall; held[key] = OVER_WALL; counts["ways_over_hand_walls"] += 1; continue
        if g is None or ("entrance" in rec and rec.get("frame") == "plate" and portals.laid_apart(world, e)):
            if "entrance" in rec:
                counts["entrances_without_frame"] += 1
            continue
        if body and not inside_box(ground, *g.xy(g.L / 2.0, 0.0)):
            counts["coarse_outside_box"] += 1
            continue
        if key in plots:
            spans = st.spans_on(g, takers)
            plot_spans[key] = (spans, round(g.L, 3))
            if hold_proofs.holds_cover(spans, g.L) and rec.get("blocker") != sk.KIT:
                held[key] = plots[key]; counts["plot_sides_held"] += 1; continue
            taken[key] = spans; counts["plot_sides_coursed"] += 1
        if "entrance" in rec and e.get("bent") and (wall := stretches.wall_over(world, closed_lines, e)):
            over_wall[key] = wall; held[key] = OVER_WALL; counts["bent_ways_over_walls"] += 1; continue
        geos[key] = g
        g.seen(rise.look_of(world, e, rec, sb.fine_geo(sys.modules[__name__], world, e, g) if body in sb.LAND else g, (ground if support is None else support).of(key), sc.terrain_pair(world, e), sm.scale_of(world, e)))
        if "entrance" in rec:
            ways[key] = corridor_of(g, rec, e, sm.scale_of(world, e), leaf_way(world, e))
    framed_lines = stretches.closed_lines(world["rooms"], [by_key[k] for k in ways if k in by_key])
    for e in world.get("storey_edges") or edges:
        k = e["key"]
        if e.get("bent") and (e.get("exit_a") or e.get("exit_b")) and k not in ways and k not in over_wall and (wall := stretches.wall_over(world, closed_lines, e) or stretches.wall_over(world, framed_lines, e)):
            over_wall[k] = wall; held.setdefault(k, OVER_WALL); counts["bent_ways_over_walls"] += 1
    ways.update(flagged_ways(world, world.get("storey_edges") or edges, ways, set(over_wall)))
    for w in ways.values():
        index.setdefault((int(math.floor(w["cx"] / CELL)), int(math.floor(w["cy"] / CELL))), []).append(w)
    counts["city_sides"] = sum(1 for k in city if by_key.get(k, {}).get("kind") in ("closed", "void", "opening"))
    counts["plot_sides_unlaid"] = sum(1 for k in plots if k not in plot_spans)
    counts["gem_sides"] = sum(1 for k in held if held[k] == GEM_HELD)
    materials = sb.wall_materials(sys.modules[__name__], world, [e for e in edges if e["key"] not in city])
    pieces, failures = {}, {t: [] for t in FAILURES}
    by_kind, by_role, bodies = Counter(), Counter(), {}
    to_outside, handed, joined = {}, {}, {}
    towered, tower_gate, gate_yield = {}, frozenset(), frozenset()
    sk.stand_on_slabs(world, sides, by_key, lone)
    rims = rim.rims(sys.modules[__name__], world, edges, by_key, sides, geos, ground)
    for key, edge in rims.items():
        geos[key].seen(rise.on_rim(geos[key].look, edge["kind"]))
    openings = mouth_opening.near(mouth_opening.boxes(world, edges, world.get("mouth_openings") or {}), by_key, geos)
    homes = home_clear.near(home_clear.boxes(world, edges), by_key, geos)
    return types.SimpleNamespace(
        bodies=bodies, bridge_sides=bridge_sides, bridges=bridges, buildings=buildings, by_key=by_key, by_kind=by_kind, by_role=by_role,
        city=city, closed_lines=closed_lines, counts=counts, deck=deck, doc=doc, edges=edges, entered=entered, failures=failures,
        flat=flat, framed_lines=framed_lines, gate_yield=gate_yield, village_ways=city_ring.village_ways(world, edges, sides), gem_lines=gem_lines, gems=gems, geos=geos, ground=ground, support=ground if support is None else support,
        handed=handed, held=held, homes=homes, index=index, inside=inside, interface=interface, joined=joined, knobs=knobs, laid_inside=laid_inside,
        landed=landed, lone=lone, made_fine=made_fine, materials=materials, model_boxes=model_boxes, mouth_laid=mouth_laid, openings=openings, over=over,
        over_wall=over_wall, pieces=pieces, plot_spans=plot_spans, plots=plots, rims=rims, runs=runs, seated=seated, sides=sides, taken=taken,
        takers=takers, to_outside=to_outside, touch=touch, tower_gate=tower_gate, towered=towered, trimmed=trimmed, unproven=unproven,
        unreached=unreached, wall_extra=wall_extra, walls=walls, ways=ways, why=why, world=world)


def candidates(c, key, given=()):
    """FIX.793 S4b, option (A) (ADR 0234; the coordinator's condition 1): key `key`'s candidate stones, a pure function of the context `c`
    (prepare()) and the spans `given` (u0, u1) of its line another key owns (side_stretches.plan()): seeded by its key (seed_of(key, "pieces")),
    the same inputs give the same stones. It never writes `c` (no side's pieces, records, frames, counts or holds): it returns {"stones", "rec"
    (the record it laid by: a retry's), "g" (its frame: a fine band's, a vacated cell's), and the side outputs run() commits for the keys
    plan() keeps: "counts", "failures", "wall_extra", "over_ways", "small_gaps", "by_kind", "by_role", "why", "held", "landed", "made_fine",
    "bodies", "bridge"}. Laid round `given`, a plot model's or a mouth's spans (`taken`, `trimmed`) and a gate tower's footprint
    (`c.towered`), its own retries (a foot's rocks, a fine course, a vacated cell, a kit wall's course) inside. side_kits.LOOKS is an interning
    table (side_kits.look_of(): a look row's index, the same row the same index), not a decision."""
    world, by_key, ground, support, index, trimmed, taken = c.world, c.by_key, c.ground.of(key), c.support.of(key), c.index, c.trimmed, c.taken
    out = {"rec": c.sides[key], "g": c.geos[key], "stones": [], "counts": Counter(), "failures": {t: [] for t in FAILURES}, "wall_extra": [],
           "over_ways": {"over": {}, "twin": {}}, "small_gaps": {}, "by_kind": Counter(), "by_role": Counter(), "why": {}, "held": {}, "landed": set(),
           "made_fine": set(), "bodies": {}, "bridge": {}}
    counts, failures, by_kind, by_role, why, held, landed, made_fine = (out[k] for k in ("counts", "failures", "by_kind", "by_role", "why", "held", "landed", "made_fine"))
    yielded = list(given) + list(c.towered.get(key, ()))
    retried = False
    way_kind = c.village_ways.get(key)
    while key not in c.tower_gate and way_kind is None:
        rec, g = out["rec"], out["g"]
        edge = c.rims.get(key)
        small = None if key in trimmed or key in taken or edge else sm.lay(sys.modules[__name__], world, by_key.get(key) or {"key": key, "a": key.split(":")[0]}, g, rec, support, corridors_near(index, *box_of(g)), counts, failures, world.get("models") or frozenset(), kit_clear := [], out["small_gaps"], out["over_ways"], yielded)
        if small is not None:
            laid, how = sm.settle(sys.modules[__name__], g, rec, small[0], small[1], support, counts, rise.floor_of(world, by_key.get(key)), sm.scale_of(world, by_key[key]) if key in by_key else 1.0)
            laid = off_given(laid, yielded, sk.TILED if small[1] == sk.KIT else ()); kit_clear += yielded
            out["stones"], out["wall_extra"] = laid, sw.wet_spans(g, ground) + kit_clear; by_kind[small[1]] += len(laid); by_role.update(p.role for p in laid)
            landed.update({key} if how == "land" else ()); held.update({key: how} if how == "water" else {}); why.update({key: how} if how == "small_room" else {})
            if small[1] == sk.KIT and (rec.get("entrance") or {}).get("frame") == "kit_doorway" and not any(p.role in ("kit_door", "kit_mouth") for p in laid):
                counts["frames_unstood"] += 1
            out["unframed"] = bool(counts["frames_unstood"])
            break
        if rec.get("blocker") == sk.KIT:
            out["wall_extra"] = []
            ps = sk.lay(sys.modules[__name__], g, rec, ground, index, out["wall_extra"], out["over_ways"], lambda w, e=by_key.get(key) or {"key": key}: sm.same_place(world, e, w), lambda w, e=by_key.get(key) or {"key": key}: sm.storey_apart(world, e, w), yielded); counts["kit_left_for_ways"] += not ps; by_kind[sk.KIT] += len(ps); by_role.update(p.role for p in ps)
            stood = bool(ps)
            out["stones"] = off_given(ps, yielded, sk.TILED); out["wall_extra"].extend(yielded)
            if not stood and "entrance" not in rec and key in by_key and not retried:
                retried = True; out["rec"] = kit_course(rec); counts["kit_walls_coursed"] += 1
                continue
            if not stood and "entrance" in rec and key in by_key and not retried and leaf_way(world, by_key[key]):
                retried = True; out["rec"] = kit_way_course(rec, by_key[key].get("door")); counts["kit_leaf_ways_coursed"] += 1
                continue
            if (rec.get("entrance") or {}).get("frame") == "kit_doorway" and not any(p.role in ("kit_door", "kit_mouth") for p in out["stones"]):
                out["unframed"] = True; counts["frames_unstood"] += 1
            break
        if edge:
            rec = out["rec"] = rim.record(rec, edge)
            g = rim.bent(sys.modules[__name__], g, ground, edge, edge["kind"] in STRAIGHT_KINDS)
        rng = random.Random(seed_of(key, "pieces"))
        land_closed = fine_land = land_part = False
        fine = None
        near = [w for w in corridors_near(index, *box_of(g)) if not sm.way_unseen(world, by_key.get(key) or {"key": key}, w) and not (edge and sm.storey_apart(world, by_key[key], w))]
        label = rec.get("blocker")
        housed = sm.row_spans(g, world.get("house_rows"), ground)
        if sb.body_of(rec):
            body = sb.body_of(rec)
            material = c.materials[str(by_key[key].get("coarse"))][0] if body == "town_wall" else ""
            land_closed = body in sb.LAND and sb.land_closes(sys.modules[__name__], g, ground)
            land_part = land_closed
            fine_land = body in sb.LAND and not land_closed
            if fine_land:
                made_fine.add(key)
                counts["land_open_made_fine"] += 1
                g = out["g"] = sb.fine_geo(sys.modules[__name__], world, by_key[key], g)
                shape = scree.shape(g, ground) if rec.get("fine") == "scree" else "rise"; fine = rec.get("fine_open") if shape != "rise" and rec.get("fine_open") else rec.get("fine"); ps = lay_course(g, rng, fine or sb.MAIN[body], 0.0, g.L); ps = scree.to_rim(g, ps, ground) if shape == "dip" else ps
            else:
                footed = land_closed and not sb.face_shown(g, ground)
                ps = sb.lay_foot(sys.modules[__name__], g, rng, body, ground) if footed else [] if land_closed else sb.lay(sys.modules[__name__], g, rng, by_key[key], body, material)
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
        elif "blocker" in rec:
            if key in taken and rec["blocker"] != cn.CANOPY and rec.get("by") != "town_edge":
                rec = out["rec"] = st.yard(rec)
                counts["plot_yards"] += 1 if rec.get("yard") else 0
            if rec["blocker"] == cn.CANOPY:
                faces = sc.faces_of(world, by_key[key])
                at = cn.platform_of(world, faces)
                rec = dict(rec, platform=round(at[1], 3), tree=cn.tree_of(world, faces), mallorn=cn.mallorn(world, faces)) if at else rec
            main_kind = sb.hedge_kind(sys.modules[__name__], world, by_key.get(key), rec["blocker"], rec.get("by"))
            ps, land_closed = (cn.lay(sys.modules[__name__], g, rng, rec, ground), True) if rec["blocker"] == cn.CANOPY else \
                (sb.lay_solid(sys.modules[__name__], g, rng, by_key[key], main_kind, rec.get("by") == "town_edge" and not world.get("diked")), land_closed) if sb.solid_hedge(sys.modules[__name__], world, by_key.get(key), rec["blocker"], rec.get("by")) else \
                (lay_side(g, rng, rec, bool({by_key[key].get("a"), by_key[key].get("b")} & set(world.get("unframed") or ()))), land_closed)
        else:
            main_kind = rec["enclosure"]["kind"] if rec["enclosure"]["kind"] in SPEC else DEFAULT_KIND
            ps = [] if free_line(key, rec, trimmed) or key in c.gate_yield else lay_course(g, rng, main_kind, 0.0, g.L, "enclosure") if key in trimmed else fr.lay_enclosure(sys.modules[__name__], g, rng, rec)
        by = Counter()
        ps = sm.off_spans(ps, list(trimmed.get(key, ())) + list(taken.get(key, ())) + yielded)
        segs = walls_near(c.walls, g) if ("blocker" in rec and label == rec["blocker"]) else []
        ps = rim.grown(sys.modules[__name__], g, sw.nudge_dry(g, ps, ground, counts), support)
        ps = rim.walled(sys.modules[__name__], g, rng, ps, support, edge, near) if edge else ps
        ps, cleared = clear_ways(ps, near, ground, by)
        counts["cleared_for_ways"] += cleared
        ps, dropped = stand_across(g, support, ps, counts)
        counts["dropped_by_footing"] += dropped
        ps, cleared = clear_ways(ps, near, ground, by)
        counts["cleared_for_ways"] += cleared
        ps, wet = sw.out_of_water(sm.off_rows(ps, sm.own_rows(world.get("building_laid"), by_key.get(key) or {"key": key}, world.get("course_faces")), ground, counts), ground)
        counts["dropped_in_water"] += wet
        ps, beside = beside_walls(ps, segs)
        over = rise.floor_of(world, by_key.get(key))
        ps = ps if rec.get("blocker") == cn.CANOPY else rise.raised(sys.modules[__name__], g, ps, support, over)
        if sb.great_hedge(sys.modules[__name__], world, by_key.get(key), rec.get("blocker"), rec.get("by")):
            ps = rise.towering(sys.modules[__name__], g, ps, support, over, sb.GREAT_HEDGE_H)
        ps, cleared = clear_ways(ps, near, ground, by)
        counts["cleared_for_ways"] += cleared
        counts["beside_walls"] += beside; counts["sides_beside_walls"] += 1 if beside else 0
        extra = wall_spans(g, segs) + (sw.wet_spans(g, ground) if main_kind not in sw.HAND_WET_KINDS else []) + list(trimmed.get(key, ())) + list(taken.get(key, ())) + yielded + housed
        out["wall_extra"] = extra
        if edge:
            ps, left = close_side(g, rng, main_kind, ps, ground, near, counts, extra, support=support)
            counts["rim_sides_closed"] += int(left < gap_rule.GAP_MOST)
            g, ps = out["g"], rim.settled(out["g"], ps)
        if by["bridge"]:
            counts["bridge_pieces_cleared"] += by["bridge"]
            counts["bridge_sides"] += 1
            out["bridge"][key] = by["bridge"]
            if (rec.get("by") or (rec.get("enclosure") or {}).get("by")) in ("words", "closure"):
                counts["bridge_readings_ignored"] += 1
        ps, left = close_side(g, rng, main_kind, ps, ground, near, counts, extra, rec.get("by") == "hand" or bool(fine_land and fine and fine == rec.get("fine_open")), support, over) if (not land_closed or land_part) and not fr.free_arch(rec) else (ps, 0.0)
        ps, wet = sw.out_of_water(ps, ground)
        counts["dropped_in_water"] += wet
        if left >= gap_rule.GAP_MOST and fine_land:
            ps, land_closed, left = [], True, 0.0
            made_fine.discard(key)
            counts["land_open_unfillable"] += 1
        if left >= gap_rule.GAP_MOST and (not land_closed or land_part):
            failures["T8" if "entrance" in rec else "T0"].append((key, round(left, 2)))
        framing = "entrance" in rec and rec.get("blocker") != cn.CANOPY and (side_miniature.course_gate(by_key[key]) or not sb.under_model(key, counts, world.get("models") or frozenset()))
        if framing and not fr.frame_stands(rec, ps, entrance_gap(g, rec)[0], land_closed):
            out["unframed"] = True; counts["frames_unstood"] += 1
        elif framing:
            fp, tags = fr.frame_pieces(sys.modules[__name__], g, rng, fr.as_laid(rec, by_key[key].get("door"), main_kind), main_kind)
            fp = fr.stand_frame(sys.modules[__name__], support, fp, fr.gate_course(ps, *entrance_gap(g, rec), tags))
            fp, _ = clear_ways(fp, [w for w in near if w["key"] != key], ground)
            fp, _ = sw.out_of_water(fp, ground)
            ps = ps + fp
            for t in tags:
                counts["entrance_" + t] += 1
            counts["entrances"] += 1
        ps = sm.off_rows(ps, world.get("house_rows"), ground, counts)
        for p in ps:
            by_kind[label or "enclosure:" + main_kind] += 1; by_role[p.role] += 1
        if not ps and sm.up_tree(world, by_key[key]):
            why[key], land_closed = "aloft_unlaid", False
        elif not ps and not land_closed and not housed and ("blocker" in rec or sb.body_of(rec) not in sb.LAND + ("",)):
            land_closed = sb.land_closes(sys.modules[__name__], g, ground)
            if land_closed and not beside and not retried and sb.body_of(rec) in ("", "forest", "marsh") and not sb.face_shown(g, ground):
                retried = True
                out["rec"] = dict(rec, foot=True)
                counts["emptied_footed"] += 1
                continue
            if not land_closed and not beside and rec.get("fine") and not retried and sb.body_of(rec) in ("forest", "marsh"):
                retried = True
                out["rec"] = dict(rec, stands_back=True)
                counts["emptied_made_fine"] += 1
                continue
            if not land_closed and not beside and not retried and faces_vacated(world, by_key[key], pw.SIDES):
                retried = True; counts["vacated_relaid"] += 1; out["g"] = sb.sub(sys.modules[__name__], g, VACATED_IN, VACATED_IN + g.span())
                continue
            if not land_closed:
                held.update({key: "wall"} if beside else {}); why.update({} if beside else {key: "emptied"})
        if land_closed and not ps:
            landed.update({key} if sb.face_shown(g, ground) else ())
            held.update({key: "wall"} if beside and not sb.face_shown(g, ground) else {})
            why.update({} if sb.face_shown(g, ground) or beside else {key: "foot_unlaid"})
        out["stones"] = ps
        break
    if way_kind and key not in c.tower_gate:
        g = out["g"]
        near = [w for w in corridors_near(index, *box_of(g)) if not sm.way_unseen(world, by_key[key], w)]
        out["stones"], cleared = city_ring.village_course(sys.modules[__name__], world, by_key[key], g, way_kind, near, yielded, ground, c.sides[key])
        out["wall_extra"] = sw.wet_spans(g, ground) + yielded
        counts["village_way_sides"] += 1; counts["cleared_for_ways"] += cleared
        by_kind["enclosure:" + way_kind] += len(out["stones"]); by_role.update(p.role for p in out["stones"])
    if c.homes.get(key) and out["stones"]:
        out["stones"] = home_clear.clear(sys.modules[__name__], out["g"], out["stones"], c.homes[key], support, corridors_near(index, *box_of(out["g"])))
    if c.openings.get(key) and out["stones"]:
        out["stones"], spans = mouth_opening.clear(sys.modules[__name__], out["g"], out["stones"], c.openings[key], c.support)
        out["wall_extra"] = list(out["wall_extra"]) + spans
    out["ways_on"] = exempt_spans(out["g"], [w for w in corridors_near(index, *box_of(out["g"])) if w.get("key") != key])
    return out

def behind_instance(c, key):
    """Whether a miniature or an instance (a space or place, with its logo or entrance front) stands behind key `key`'s side (ADR 0234; the
    user, 2026-12-03: "there might be a miniature or instance logo behind. In this case the miniatore or instance should always take ownership
    though"): a miniature's land side (side_miniature.held_keys(), its building's kit wall or canopy laid), a frame miniature's plot round its
    icon or model (side_miniature.icon_keys()), a gem's line (side_city.gem_keys()), a miniature's open front (side_small.is_front()), a way-in
    model (side_bodies.model_of(), a portal's look "model"). The first rank of side_stretches.plan(): it owns its stretch whatever else lays there. Any other portal
    into a space is a door in a wall: owners_before() ranks it first where it hangs."""
    e = c.by_key.get(key) or {}
    return key in c.seated or key in c.plots or key in c.gems or sm.is_front(e) or (into_space(e) and e["portal"].get("look") == "model") \
        or bool(sb.model_of(key, c.world.get("models") or frozenset()))


def into_space(e):
    return bool((e.get("portal") or {}).get("space"))


def line_claims(c, key, ringed=frozenset()):
    return behind_instance(c, key), key in ringed, key in c.rims


def own_wall(e, rec, place, a, b):
    return rec.get("blocker") == sk.KIT and (any((e.get("kit_" + face) or {}).get("roofed") for face in "ab") or stretches.holds_way(place, a, b))


def own_rank(e, rec, place, line, ps, a, b):
    """How much the stretch (a, b) of `line` (line_of()'s first part) is key `e`'s, among keys side_stretches.plan_rank() holds equal: its own
    wall there (own_wall()) first, then a doorway piece among its candidate stones `ps` there, which would go with the stretch (off_given())."""
    return 2 * own_wall(e, rec, place, a, b) + any(p.role in NONBLOCK_ROLES and abs(stretches.along(line[0], p) - (a + b) / 2.0) < (b - a) / 2.0 + p.wr / CELL for p in ps)


def owners_before(c, stones, recs, ringed=frozenset(), quiet=frozenset(), extras=None):
    """FIX.793 S4b, option (A) (Fable's review; the coordinator's call 2026-12-03; ADR 0234): the owner of every stretch two keys would lay,
    decided before anything is laid, on the keys' candidate stones (candidates(), `stones` {key: stones}: their standing cover, after footing,
    water, the ways and the mouth's and plots' spans) and records (`recs`, the records they laid by): side_stretches.plan(), a miniature or
    instance behind first (behind_instance()), or its door where it hangs, then the ring where it is a line's closure (`ringed`,
    city_ring.place_rings()), then a way with a leaf where it hangs (side_stretches.holds_way()), then plan_rank() (in it the higher of two rooms, side_stretches.drawn_above()), equals by own_rank(): a roofed room's kit
    wall, or a way's where it stands, before an open place's (ADR 0531), then the key whose doorway piece stands there. A key owns nothing where its candidates stand nothing (side_stretches.bare()). Returns (ceded {key: plan()'s rows (lo, hi, owner)}, given
    {key: side spans (u0, u1) it lays round: candidates(c, key, given)}, whole {keys ceded their whole stretch: not laid, held `stretch`}).
    `quiet`: the keys whose candidates stand nothing and name no drawer (every stone fell: emptied, no foot rock, no leaf): where the other
    keys' candidates close the line (covered() at COVER_MOST) such a key is held `stretch` too, never left on a reason no drawer proves.
    `extras` {key: the side spans (u0, u1) its candidate's gap check counted closed with no stone of its own (water, a town wall beside it, a
    mouth's or plot's span) or open floor (a way across it: an exit's, a bridge's)}: part of its proof (covered()'s `extra`), kept in its wall_extra for unproven_holds().
    Nothing laid is ever taken away (verify()'s T10 asserts one course a stretch)."""
    rooms = c.world["rooms"]
    together = rim.together(c.world, c.rims, stretches.drawn_together(c.world, sm.seen_inside(c.world, sm.whole_buildings(c.inside, c.buildings), c.laid_inside)))
    outside = {k: why for k, why in c.held.items() if why in OUTSIDE_HELD and k in c.by_key and k not in stones}
    eo = stretches.edges_of(c.by_key, {k: () for k in list(stones) + sorted(outside)})
    spared = {k: stretches.bare(rooms, eo[k], stones[k]) for k in stones if k in eo}
    planned = dict({k: c.sides.get(k) or {} for k in outside if k in eo}, **{k: recs[k] for k in stones if k in eo})
    c.joined = joined = stretches.one_lines(rooms, eo, stones)
    lines = stretches.Lines(rooms, eo, joined)
    counts = c.counts; counts["thin_lines_joined"] += len(joined)
    places = {k: stretches.way_place(rooms, eo[k], c.ways.get(k), sc.ENTRANCE_RUN_LEAST * sm.scale_of(c.world, eo[k]))
              for k in planned}
    claims = {k: line_claims(c, k, ringed) for k in planned}
    c.line_owners, c.offered = {k for k, claim in claims.items() if any(claim)}, {k for k in spared if not spared[k]}

    def first(k, a, b):
        here, (instance, ring, on_rim) = stretches.holds_way(places[k], a, b), claims[k]
        return instance or (here and into_space(eo[k])), ring, here and leaf_way(c.world, eo[k]), on_rim
    rows = stretches.plan(rooms, eo, planned, built, spared, together, first, outside, joined, lambda k, a, b: own_rank(eo[k], planned[k], places[k], stretches.line_of(rooms, eo[k], joined)[0], stones.get(k, ()), a, b), stretches.drawn_above(c.world))
    given, whole, extras = {}, set(), extras or {}

    def own(key):
        return stretches.to_line(c.geos[key], rooms, eo[key], extras.get(key) or ())
    for key in sorted(rows):
        rec, e = c.sides[key], eo[key]
        spans = stretches.spans_of(rows[key])
        ln = stretches.line_of(rooms, e, joined)
        left = stretches.minus(stretches.minus([(ln[1], ln[2])], spared.get(key, [])), stretches.merged(spans)) if ln else [(0.0, 1.0)]
        drawer, share = stretches.outside_of(rows[key], outside)
        if share and ("entrance" in rec or leaf_way(c.world, e)):
            rows[key] = [r for r in rows[key] if r[2] not in outside]
            spans = stretches.spans_of(rows[key])
            drawer, share = None, []
            if not spans:
                del rows[key]
                continue
            left = stretches.minus(stretches.minus([(ln[1], ln[2])], spared.get(key, [])), stretches.merged(spans)) if ln else [(0.0, 1.0)]
        if share:
            c.to_outside[key] = share
        if drawer and sum(b - a for a, b in left) <= stretches.LEAST and sum(b - a for a, b in stretches.minus(spans, share)) <= stretches.LEAST \
                and "entrance" not in rec and key not in ringed:
            whole.add(key); c.handed[key] = drawer; c.counts["outside_sides_held"] += 1
            c.held[key] = outside[drawer]
            c.wall_extra[key] = sorted(stretches.on_side(c.geos[key], rooms, e, spans) + list(extras.get(key) or ()))
            c.counts["stretch_sides_ceded"] += 1
            continue
        all_of = sum(b - a for a, b in left) <= stretches.LEAST and stretches.covered(rooms, eo, stones, key, closer_band.COVER_MOST, c.ways, own(key), joined, lines)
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
        if sum(b - a for a, b in stretches.spans_of(theirs)) > stretches.LEAST and "entrance" not in c.sides[key] and key not in ringed and stretches.covered(rooms, eo, stones, key, closer_band.COVER_MOST, c.ways, own(key), joined, lines):
            whole.add(key); c.held[key] = stretches.HELD; c.counts["stretch_sides_held_bare"] += 1
            rows[key] = theirs; c.wall_extra[key] = sorted(stretches.on_side(c.geos[key], rooms, e, stretches.spans_of(theirs)) + list(extras.get(key) or ()))
    return {k: v for k, v in rows.items() if k in whole or k in given}, given, whole


def commit(c, key, out):
    """Writes key `key`'s candidate `out` (candidates()) as laid: its stones, record, frame and side outputs into the pass's state `c`. The
    one writer of a key's pieces in run()."""
    c.pieces[key], c.sides[key], c.geos[key] = out["stones"], fr.unframed(out["rec"]) if out.get("unframed") else out["rec"], out["g"]
    c.counts.update(out["counts"]); c.by_kind.update(out["by_kind"]); c.by_role.update(out["by_role"])
    for t, fs in out["failures"].items():
        c.failures[t] += fs
    c.wall_extra[key] = out["wall_extra"]
    for part in ("over", "twin"):
        c.over_ways[part].update(out["over_ways"].get(part) or {})
    c.small_gaps.update(out["small_gaps"]); c.why.update(out["why"]); c.held.update(out["held"]); c.landed.update(out["landed"])
    c.made_fine.update(out["made_fine"]); c.bodies.update(out["bodies"]); c.bridge_sides.update(out["bridge"])


def run(world, edges, doc, ground, flat=(), bridges=(), lips=(), steps=(), memo=None, support=None, beside=()):
    """The whole pass. Returns a result dict: pieces (list of Piece with .edge), counts, failures (T0/T1/T3/T7/T8), and `sides`, the records laid.
    `flat`: edge keys closed_sides opened after the composition (opened_keys(): the final land shows no face there, and still no exit crosses):
    each is re-composed on the flat (side_compose.on_flat(): no face kind) and laid like any other, counted in counts["flat_recomposed"] (S4 B1).
    `bridges`: bridges_of(): their ways stay clear of any piece taller than 0.2, whatever side or reading asked for one (T9).
    `lips`: surface.json's `lips` (bake/surface/ridge_lips.py): tall crags along the step under a ridge's or cliff's crest, each lip a pseudo side "lip:<id>".
    FIX.793 S4b, option (A) (ADR 0234): candidates, then owners. Every key's candidate stones first (candidates(): pure, seeded by its key, no
    stone written), the rings' too (city_ring.plan_ring(): its gate towers' footprints known before, tower_spans()); then where each ring
    stands (city_ring.place_rings()) and the owner of every stretch (owners_before(): side_stretches.plan() on the candidates' cover); then each
    owner's stones are written (commit()), a key that cedes part of its line laid by candidates() round that part. Nothing laid is taken away.
    `memo`: a bake.side_pieces.side_keys.Memo: each key's candidates from the piece store where nothing it reads changed (the same stones, computed once).
    `support`: what the pieces stand on where it is not `ground` (side_frames.lay_storey() of a storey-0 room off its land, support.lower()): stand(),
    side_kits.seat() and a small room's side (side_small.lay(), on Scaled support) read it, the layout `ground`.
    `beside`: corridors of another pass on this pass's layer of the drawn file (side_frames.lay_storey()'s): its pieces are cleared out of them
    as out of its own (the index every candidate asks), and verify() holds them."""
    c = prepare(world, edges, doc, ground, flat, bridges, support, beside)
    edges, by_key, sides, geos, pieces, held, why, counts = c.edges, c.by_key, c.sides, c.geos, c.pieces, c.held, c.why, c.counts
    c.over_ways, c.small_gaps = {"over": {}, "twin": {}}, {}
    R = city_ring.plan_ring(sys.modules[__name__], world, edges, by_key, geos, ground, c.index, held, counts)
    c.towered = city_ring.tower_spans(R, geos); c.tower_gate = frozenset(R["gate_side"]); c.gate_yield = frozenset(R["gate_yield"])
    if memo is not None:
        memo.view(c)
    first = memo.first(c, sorted(geos), candidates) if memo is not None else {k: candidates(c, k) for k in sorted(geos)}
    placed = city_ring.place_rings(sys.modules[__name__], R, lambda k: first[k]["stones"] if k in first else (), world, c.city, held, why, counts, c.wall_extra)
    ringed = placed["owned"] & set(first)
    stones = {k: placed["pieces"][k] if k in ringed else first[k]["stones"] for k in first}
    quiet = {k for k, o in first.items() if not o["stones"] and not o["landed"] and not o["held"]}
    extras = {k: list(o["wall_extra"]) + list(o["ways_on"]) + ([(0.0, o["g"].L)] if o["rec"].get("blocker") == cn.CANOPY else []) for k, o in first.items()}
    rows, given, whole = owners_before(c, stones, {k: first[k]["rec"] for k in first}, ringed, quiet, extras)
    ceded = {k: stretches.spans_of(v) for k, v in rows.items()}
    laid = memo.laid(c, {k: given[k] for k in sorted(first) if k in given and k not in whole and k not in ringed}, candidates) if memo is not None else None
    opened = [k for k in sorted(first) if c.sides[k].get("rest")]
    for key in sorted(first):
        if key in whole or key in ringed or key in opened:
            continue
        commit(c, key, (laid[key] if laid is not None else candidates(c, key, given[key])) if key in given else first[key])
    for key in sorted(first):
        if key not in whole and key not in ringed and not pieces.get(key) and key not in held and edge_way.is_way(by_key.get(key)):
            held[key] = hold_proofs.OPEN_HELD; why.pop(key, None); counts["ways_open_unlaid"] += 1
    for key, ps in placed["pieces"].items():
        pieces[key], geos[key] = city_ring.laid_round(sys.modules[__name__], R, key, given[key]) if key in given else ps, placed["geos"][key]
    c.ceded_to = {k: stretches.owner_of(rows[k]) for k in sorted(rows) if not pieces.get(k)}
    ring = R["result"]
    ring["tower_sides"] = set(ring.get("tower_sides") or ()) | set(c.towered)
    for key in sorted(c.tower_gate | set(c.towered)):
        if key in first and first[key]["stones"] and not pieces.get(key) and key not in whole:
            why.setdefault(key, "gate tower")
    sb.lay_lips(sys.modules[__name__], lips, ground, c.index, counts, pieces, geos, c.by_kind, c.by_role); sb.lay_steps(sys.modules[__name__], steps, ground, counts, pieces, geos, c.by_kind, c.by_role, c.index); counts["crest_corners"] += sk.meet_runs(sides, geos, pieces); sk.lay_posts(sys.modules[__name__], sides, geos, ground, c.index, pieces, c.by_kind, c.by_role, counts, {k: sm.scale_of(world, by_key.get(k) or {"key": k}) for k in pieces}, given); cd.lay(sys.modules[__name__], world, edges, ground, c.index, counts, pieces, geos, c.by_kind, c.by_role)
    rise.corners(sys.modules[__name__], [k for k in pieces if k in geos and k in by_key and sb.great_hedge(sys.modules[__name__], world, by_key[k], (sides.get(k) or {}).get("blocker"), (sides.get(k) or {}).get("by"))], geos, pieces, c.support, course_heights.hedge_width(sb.GREAT_HEDGE_H))
    strewn.lay(sys.modules[__name__], world, edges, c.support, [*c.ways.values(), *bridges, *beside], pieces, geos, counts)
    standing = rim.Standing(NONBLOCK_ROLES, pieces) if opened else None
    for key in opened:
        rim.lay_open(sys.modules[__name__], c, key, first[key], standing, given.get(key, ()))
    city_fillers.lay(sys.modules[__name__], world, ground, c.index, counts, pieces, geos)
    sc_city.keep_rings(sys.modules[__name__], world, edges, aloft_tree.walled_rings(), pieces, geos, c.support, [*c.ways.values(), *bridges, *beside], counts)
    counts["kit_drawn_to_support"] += sk.seat(pieces, c.support) + piece_footing.reach_ground(pieces, c.support, world, foot_course.underground(world))
    shut = {k for k in pieces if by_key.get(k, {}).get("kind") in ("closed", "void") and "entrance" not in (sides.get(k) or {})}
    cn.under_decks(sys.modules[__name__], world, pieces, c.support, geos, shut, [*c.ways.values(), *bridges, *beside])
    plan_edges = stretches.edges_of(by_key, dict(pieces, **{k: () for k in ceded}))
    inside_pass = {k: stretches.minus(v, c.to_outside.get(k) or []) for k, v in ceded.items()}
    c.failures["T0"] += [(key, "ceded %.2f-%.2f, its owner laid nothing" % span) for key, span in
                         census.left_open(sys.modules[__name__], world, by_key, geos, ground, stretches.unclosed(world["rooms"], plan_edges, pieces, inside_pass, c.ways, c.joined))]
    held.update({k: "model" for k, rec in sides.items() if held.get(rec.get("same_as")) == "model"})
    why.update({k: "aloft_unlaid" for k, rec in sides.items() if rec.get("same_as") and k in by_key and k not in c.city and sm.up_tree(world, by_key[k])})
    census.mark(sys.modules[__name__], world, by_key, sides, pieces)
    interface, city, made_fine, landed = c.interface, c.city, c.made_fine, c.landed
    gate_cuts = {k: r["cut"] for k, r in (R.get("rows") or {}).items() if r.get("gate") and r.get("cut") and (k in ringed or k in (R["result"].get("apart") or {}))}
    arches = sorted(k for k, e in by_key.items() if pieces.get(k) and k in geos and fr.arch_stands(e, pieces[k], geos[k].L / 2.0, sides.get(k)))
    scales = {k: sm.scale_of(world, by_key.get(k) or {"key": k}) for k in pieces}
    return {"line_owners": sorted(c.line_owners & set(c.ways)), "offered": sorted(k for k in c.offered if not pieces.get(k)), "arches": arches, "rims": c.rims, "gate_cuts": gate_cuts, "past_stretch": past_stretch(pieces, geos, scales), "line_spans": {k: line_span(geos[k], scales[k]) for k in pieces if k in geos}, "open_gaps": open_gaps(c, ground, memo), "pieces": pieces, "scales": world.get("scales") or {}, "ring": ring, "over_ways": c.over_ways["over"], "twin_ways": c.over_ways["twin"], "sides": sides, "geos": geos, "ways": c.ways, "index": c.index, "counts": counts, "failures": c.failures, "by_kind": c.by_kind, "by_role": c.by_role,
            "village_ways": c.village_ways, "bodies": c.bodies, "materials": c.materials, "land": sorted({k for k, e in by_key.items() if k not in city and e.get("kind") in ("closed", "void") and str(e.get("coarse") or "").split(":")[0] in sb.LAND and k not in made_fine and why.get(k) != "foot_unlaid"} | landed), "held": {**held, **stretches.twin_holds(world, sides, by_key, city, pieces, c.lone, held, ceded)}, "ceded": ceded, "over_wall": c.over_wall, "ceded_to": c.ceded_to, "why": why, "interface": sorted(k for k in interface if by_key.get(k, {}).get("kind") in ("closed", "void", "opening", "drawn")), "bridges": list(bridges), "wall_extra": c.wall_extra, "bridge_sides": c.bridge_sides, "entrances": sm.room_units(world, sb.entrances_of(dict(sides, **c.entered), pieces, world.get("models") or frozenset(), {k for k, e in by_key.items() if side_miniature.course_gate(e)})), "lone": c.lone, "inside": sm.seen_inside(world, sm.whole_buildings(c.inside, c.buildings), c.laid_inside), "model_unreached": sorted(c.unreached), "plot_spans": c.plot_spans, "unproven": c.unproven, "handed": c.handed, "joined": c.joined}


CENSUS_PART = 64


def open_gaps(c, ground, memo=None):
    """side_census.open_gaps() of the pass `c` (run()): with `memo`, each side's measure from the piece store where what it reads is the same
    (census_view(): its frame, scale, pieces, ways near, extra spans and the land tiles under its band), else every side measured."""
    def gaps(geos):
        return census.open_gaps(sys.modules[__name__], c.world, c.by_key, c.sides, geos, c.pieces, ground, c.index, c.wall_extra, c.held,
                                c.small_gaps)
    if memo is None:
        return gaps(c.geos)

    def measure(keys):
        out = gaps({k: c.geos[k] for k in keys})
        return {k: out.get(k) for k in keys}
    got = memo.by_view("side_census", c.geos, measure, common=memo.box_view(ground), part=CENSUS_PART,
                       view=lambda k: census_view(c, k, c.geos[k], ground, memo.land_sign))
    return {k: got[k] for k in c.geos if got[k] is not None}


def census_view(c, key, g, ground, land_sign):
    """What side_census.open_gaps() reads of side `key` (bytes): its edge's kind, its record's entrance and canopy, its hold and small gap, its
    scale, frame, pieces (every field), the ways near its line, its extra spans and the digests of the land tiles under its band."""
    from bake.side_pieces import side_keys
    e, rec = c.by_key.get(key) or {}, c.sides.get(key) or {}
    box = box_of(g)
    reach = max(abs(g.lo), abs(g.hi)) + 1.0
    tiles = sorted("%d,%d" % t for t in side_keys.land_tile_range(ground, box[0] - reach, box[1] - reach, box[2] + reach, box[3] + reach))
    head = side_keys.canon({"kind": e.get("kind"), "entrance": "entrance" in rec, "canopy": rec.get("blocker") == cn.CANOPY, "held": key in c.held,
                            "small": (c.small_gaps or {}).get(key), "k": sm.scale_of(c.world, e), "geo": vars(g),
                            "ways": corridors_near(c.index, *box), "extra": c.wall_extra.get(key), "land": [[t, land_sign.get(t, b"").hex()] for t in tiles]})
    return head + b"|" + pickle.dumps([tuple(getattr(p, f, None) for f in Piece.__slots__) for p in c.pieces.get(key) or ()], protocol=4)


def line_span(g, scale):
    """[low, high, units]: where the stretch side `g` stands on starts and ends along its line, in cells of the layout (a cell's middle whole, so
    cell X reaches from X - 0.5 to X + 0.5), and its length in the units its room is laid in (side_small.virtual()): the one length a side's
    spans are written for (side_frames.wall_spans()) and the only place the game learns the stretch of a side no two rooms share (`rests`)."""
    ends = zip((g.px, g.py), g.xy(g.L, 0.0), strict=True)
    low, high = sorted(max(ends, key=lambda pair: abs(pair[1] - pair[0])))
    return [round(low / CELL, 6), round(high / CELL, 6), round(g.L / scale, 3)]


PAST_REACH = 2.0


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


def flat(result):
    """Every piece as columns, with its edge key index: the edges with a piece (a side the land closes, left with none, is the land's: encode())."""
    keys = sorted(k for k, ps in result["pieces"].items() if ps)
    ps, ek = [], []
    for i, k in enumerate(keys):
        ps.extend(result["pieces"][k])
        ek.extend([i] * len(result["pieces"][k]))
    cols = {"x": np.array([p.x for p in ps]), "y": np.array([p.y for p in ps]), "z": np.array([p.z for p in ps]), "r": np.array([p.r for p in ps]), "wr": np.array([p.wr for p in ps]),
            "h": np.array([p.h for p in ps]), "bhi": np.array([min(p.bhi, SINK_MOST.get(p.mesh, p.bhi)) for p in ps]), "lift": np.array([p.lift for p in ps]),
            "hero": np.array([p.role == "hero" for p in ps], bool), "edge": np.array(ek, np.int64), "yaw": np.array([p.yaw for p in ps]),
            "mesh": sk.mesh_index(ps, MESHES), "role": np.array([ROLES.index(p.role) for p in ps], np.uint8), "closes": np.array([census.far(sys.modules[__name__], p) for p in ps], bool),
            "tint": np.array([p.tint for p in ps], np.int64), "deep": np.array([p.deep for p in ps]),
            "thin": np.array(sk.thins(ps))}
    return keys, ps, cols


def way_row(w, lets):
    """The row of a way T3 held (side_frames.ways_doc()'s `ways`, FIX.833 hole 2c): [cx, cy, ax, ay, hw, hl, h, [the keys T3 lets stand in it]],
    exactly the corridor exit_way() gave and the pass cleared; the census of the drawn file (bake/tools/place_walls_census.py across_ways()) runs
    way_clear.corridor_hits() on these and nothing else, so the census and T3 give one answer on one file."""
    return [round(float(w["cx"]), 4), round(float(w["cy"]), 4), round(float(w["ax"]), 6), round(float(w["ay"]), 6), round(float(w["hw"]), 4),
            round(float(w["hl"]), 4), round(float(w.get("h", way_clear.CLEAR_H)), 4), sorted(lets)]


def own_treads(piece_key, way_key):
    """Whether a piece is a tread of way `way_key`'s own flight (side_bodies.lay_steps(), the pseudo side "steps:<edge key>"): the way is walked on
    them, so T3 lets them stand in its window. Their height is the steps' own rule (side_bodies.STEP_TOP), not the clear height of a small room's
    way (exit_way() scales that down: FIX.833 hole 2c, bake1204's 8466:west|8467:east, wild treads of 0.33 in a way cleared to 0.32)."""
    return piece_key == "steps:" + way_key


def laid_together(result, world, by_key):
    return stretches.edges_of(by_key, result["pieces"]), rim.together(world, result.get("rims") or {}, stretches.drawn_together(world, result.get("inside")))


def verify(result, world, edges, doc, ground, support=None, beside=()):
    fails, warn = result["failures"], result.setdefault("warnings", Counter())
    keys, ps, c = flat(result); edge_of = {e["key"]: e for e in edges}
    laid_by, together = laid_together(result, world, edge_of)
    for key, spans in sorted(stretches.owners(world["rooms"], laid_by, result["pieces"], together, result.get("joined")).items()):
        fails.setdefault("T10", []).append((key, "doubled:" + ",".join("%.2f-%.2f" % s for s in spans)))
    for key, spots in sorted(stretches.slot_doubles(laid_by, result["pieces"], together).items()):
        fails.setdefault("T10", []).append((key, "slot:" + ",".join("%.2f,%.2f" % s for s in sorted(set(spots)))))
    unwalled, result["known_open"] = foot_course.standing(result["pieces"], world, [*edges, *world.get("storey_edges", ())])
    for rid, side, u0, u1, key, _ in unwalled:
        fails.setdefault("T12", []).append((key, "open:%s %s %.2f-%.2f" % (rid, side, u0, u1)))
    for key, laid in sorted(result["pieces"].items()):
        courses = (result.get("foot") or {}).get(key, ())
        under = {id(p) for _, course in courses for p in course}
        walls = [([p for p in laid if id(p) not in under], list(((result.get("sides") or {}).get(key) or {}).get("faces", {}).values()))]
        for why in {one_wall.failing([p.mesh for p in ps_], faces) for ps_, faces in walls + [(course, [face]) for face, course in courses]} - {""}:
            fails.setdefault("T11", []).append((key, why))
    if len(ps):
        along = np.array([p.role.startswith("kit_") or p.mesh in ALONG_MESHES for p in ps], bool)
        tiled = np.array([p.role in sk.TILED for p in ps], bool)
        grounds = [(ground if support is None else support).of(k) for k in keys]
        found = []
        for stands in {id(g): g for g in grounds}.values():
            idx = np.nonzero(np.array([grounds[e] is stands for e in c["edge"]], bool))[0]
            bad = piece_footing.check_footing(stands, *(c[k][idx] for k in ("x", "y", "z", "r", "h", "bhi", "hero", "lift", "yaw")), along[idx], tiled[idx])
            loose = idx[[ps[i].mesh in ROCK_MESHES and ps[i].lift <= 0 for i in idx]]
            hangs = len(piece_footing.loose_hanging(stands, *(c[k][loose] for k in ("x", "y", "z", "wr")))) if len(loose) else 0
            if hangs:
                warn["T1_loose_hangs"] += hangs
            found += [(int(idx[i]), n, name) for n, name in enumerate(("band", "hero_bury", "overhang")) for i in bad[n]]
        for i, _, name in sorted(found, key=lambda f: (f[1], f[0])):
            fails["T1"].append((keys[c["edge"][i]], name))
    cell = np.floor(c["x"] / CELL).astype(np.int64) * 100003 + np.floor(c["y"] / CELL).astype(np.int64)
    order = np.argsort(cell, kind="stable")
    sc_ = cell[order]
    checked = result["way_checks"] = {}
    besides = result["beside_checks"] = []
    land_bad = ways_land_bad(ground, result["ways"])
    held = list(result["ways"].items()) + [(w["key"], w) for w in beside]
    codes = [(i * 100003 + j) for _, w in held for i in range(int(math.floor(w["cx"] / CELL)) - 1, int(math.floor(w["cx"] / CELL)) + 2)
             for j in range(int(math.floor(w["cy"] / CELL)) - 1, int(math.floor(w["cy"] / CELL)) + 2)]
    los, his = (np.searchsorted(sc_, np.array(codes, np.int64), side).tolist() for side in ("left", "right")) if codes else ([], [])
    for n_way, (key, w) in enumerate(held):
        idx = []
        for c9 in range(n_way * 9, n_way * 9 + 9):
            if his[c9] > los[c9]:
                idx.extend(order[los[c9]:his[c9]])
        lets = set()
        if idx:
            idx = np.array(idx)
            seen = way_clear.corridor_hits(c["x"][idx], c["y"][idx], c["wr"][idx], c["h"][idx], c["z"][idx], way_clear.ANY_GROUND, w["cx"], w["cy"], w["ax"], w["ay"],
                                     w["hw"], w["hl"], w.get("h", way_clear.CLEAR_H))
            low = set(idx[way_clear.corridor_hits(c["x"][idx], c["y"][idx], c["wr"][idx], c["h"][idx], c["z"][idx], ground.at, w["cx"], w["cy"], w["ax"], w["ay"], w["hw"],
                                            w["hl"], w.get("h", way_clear.CLEAR_H), (c["yaw"][idx], c["thin"][idx]))].tolist())
            hits = []
            for i in idx[seen].tolist():
                if ps[i].role in NONBLOCK_ROLES:
                    continue
                pk = keys[c["edge"][i]]
                pe = edge_of.get(pk) or {"key": pk}
                if i in low and ps[i].lift <= 0 and not own_treads(pk, key) and key not in (result.get("over_ways") or {}).get(pk, ()) and not sm.storey_apart(world, pe, w) and sm.in_way(world, pe, w, result["geos"].get(pk)):
                    hits.append(i)
                else:
                    lets.add(pk)
            lets -= {keys[c["edge"][i]] for i in hits}
            if hits:
                fails["T3"].append((key, "piece:" + ps[hits[0]].mesh))
        if n_way >= len(result["ways"]):
            besides.append([key] + way_row(w, lets))
            continue
        checked[key] = way_row(w, lets)
        if land_bad[key]:
            why = side_land.class_reason(edge_of.get(key) or {})
            warn["T3_land_steep" + ("_exempt_" + why if why else "")] += 1
    for b in result.get("bridges", ()):
        near_i = np.nonzero((np.abs(c["x"] - b["cx"]) < b["hl"] + 4.0) & (np.abs(c["y"] - b["cy"]) < b["hl"] + 4.0))[0].tolist() if len(ps) else []
        if near_i:
            idx = np.array(near_i)
            hits = way_clear.corridor_hits(c["x"][idx], c["y"][idx], c["wr"][idx], c["h"][idx], c["z"][idx], ground.at, b["cx"], b["cy"], b["ax"], b["ay"], b["hw"],
                                     b["hl"], b["h"])
            hits = [idx[i] for i in hits if ps[idx[i]].role not in NONBLOCK_ROLES and ps[idx[i]].lift <= 0 and sm.in_way(world, edge_of.get(keys[c["edge"][idx[i]]]) or {"key": keys[c["edge"][idx[i]]]}, b, result["geos"].get(keys[c["edge"][idx[i]]]))]
            if hits:
                fails["T9"].append((b["key"], "piece:" + ps[hits[0]].mesh))
    if len(ps):
        wet = sw.in_water(ground, c["x"], c["y"]) & np.array(sw.wets(ps), bool)
        for i in np.nonzero(wet)[0]:
            fails["T9"].append((keys[c["edge"][i]], "in water:" + ps[i].mesh))
    sides = dict(doc["sides"], **{k: rec for k, rec in (result.get("sides") or {}).items() if "entrance" in rec})
    rooms = world["rooms"]
    for e in edges:
        if e.get("kind") not in ("opening", "drawn") and not (e.get("kind") == "open" and "entrance" in (sides.get(e["key"]) or {})):
            continue
        rec = sides.get(e["key"])
        if rec is None:
            fails["T7"].append((e["key"], "no record"))
            continue
        if rec.get("over_wall") or e["key"] in (result.get("over_wall") or {}):
            continue
        if side_miniature.held(result, e["key"]):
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
        uc, w = entrance_gap(g, rec); w *= sm.scale_of(world, e)
        fails["T7"] += [(e["key"], why) for why in entrance_stretch.entrance_off(uc, w, g.L, ent, rooms, CELL)]
        if rec.get("secret") or ent.get("state") == "secret" or rec.get("blocker") == cn.CANOPY:
            continue
        if e["key"] in ((result.get("ring") or {}).get("tower_sides") or ()) or (result.get("village_ways") or {}).get(e["key"]) == "" or fr.free_arch(rec): continue
        ps_e = result["pieces"].get(e["key"], []) + result["pieces"].get(((result.get("ring") or {}).get("apart") or {}).get(e["key"], ""), [])
        spans = blocking_spans([p for p in ps_e if p.role != "frame"], sm.scale_of(world, e))
        land = sm.land_closed(sys.modules[__name__], world, e, g, ground)
        u0, u1 = uc - w / 2, uc + w / 2
        other = [wy for wy in corridors_near(result["index"], g.px, g.py, g.xy(g.L, 0)[0], g.xy(g.L, 0)[1]) if wy["key"] != e["key"]]
        k = sm.scale_of(world, e)
        for lo, hi in ((max(0.0, u0 - sc.ENTRANCE_RUN_LEAST * k), u0), (u1, min(g.L, u1 + sc.ENTRANCE_RUN_LEAST * k))):
            if hi > lo and gap_rule.widest(gap_rule.gaps(spans, lo, hi, land, exempt_spans(g, other) + list(result.get("wall_extra", {}).get(e["key"], ())))) >= gap_rule.GAP_MOST * k:
                fails["T8"].append((e["key"], "enclosure does not run %.0f units" % sc.ENTRANCE_RUN_LEAST))
    fails["T0"].extend(unproven_holds(result, world, edges))
    return result


def ways_land_bad(ground, ways):
    """{key: way_clear.way_land_bad()} of every way of `ways` in one reading of the land (the same points and the same arithmetic, point by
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
    step = np.abs(np.diff(H)) > walk_step.WALK_STEP
    out, at = {}, 0
    for key, xs in zip(keys, Xs):
        n = len(xs)
        out[key] = bool(step[at:at + n - 1].any()) if n > 1 else False
        at += n
    return out


def unproven_holds(result, world, edges):
    """T0 of the holds (B5, hold_proofs.holder_stands(), the stage's own rule): [(key, why)] of every side `result` holds "model" or "twin" with
    no body in its rooms to see that drawer: a model taken off inside a built room (side_small.model_unseen(), a way's side as a wall's), a twin with no pieces or its
    pieces shown only in other rooms (`inside`) or its rooms on another storey of the room's miniature (side_small.twin_unseen()). The stage lays such a side (run()): one left held is a side drawn as nothing."""
    by_key, over, inside = {e["key"]: e for e in edges}, world.get("over") or {}, result.get("inside") or {}
    sides, pieces, out = result.get("sides") or {}, result.get("pieces") or {}, []
    plot_spans = result.get("plot_spans") or {}
    edges_of = stretches.edges_of(by_key, dict(pieces, **{k: () for k in (result.get("held") or {})}))
    lines = stretches.Lines(world.get("rooms") or {}, edges_of, result.get("joined"))
    handed = result.get("handed") or {}
    for key, why in sorted((result.get("held") or {}).items()):
        e = by_key.get(key)
        if key in handed:
            continue
        if why == stretches.HELD:
            g, ek = (result.get("geos") or {}).get(key), edges_of.get(key)
            own = stretches.to_line(g, world.get("rooms") or {}, ek, (result.get("wall_extra") or {}).get(key) or ()) if g is not None and ek is not None else ()
            if not stretches.covered(world.get("rooms") or {}, edges_of, pieces, key, closer_band.COVER_MOST, result.get("ways"), own, result.get("joined"), lines):
                out.append((key, "held stretch, its line open"))
            continue
        if e is not None and why in hold_proofs.SPAN_HOLDERS:
            spans, length = plot_spans.get(key, ((), None))
            if length is None or not hold_proofs.holder_stands(why, None, spans=spans, length=length):
                out.append((key, "held %s, open past its model's spans" % why))
            continue
        if e is None or why not in hold_proofs.HOLDERS or pieces.get(key):
            continue
        if why == "model":
            unseen = sm.model_unseen(world, e, over, sides.get(key))
            out += [(key, "held model, unseen in " + ",".join(unseen))] if unseen else []
            continue
        twin = (sides.get(key) or {}).get("same_as")
        rooms = world.get("rooms") or {}
        apart = twin in by_key and sm.below(rooms, e, by_key[twin]) and not stands_at_room(pieces.get(twin), rooms, e)
        hidden = set(sm.twin_unseen(world.get("mini_storeys"), e, by_key[twin])) if twin in by_key else set()
        unseen = [r for r in sm.rooms_of(e) if not hold_proofs.holder_stands("twin", r, twin_laid=bool(pieces.get(twin)) and not apart, shown_to=inside.get(twin),
                                                                 air=hold_proofs.open_air((rooms.get(r) or {}).get("terrain", "")), drawn=r not in hidden)]
        out += [(key, "held twin, unseen in " + ",".join(sorted(unseen)))] if unseen else []
    return out


def stands_at_room(ps, rooms, e):
    """Whether any of pieces `ps` (a twin's) closes edge `e`'s first room at its floor (closer_band.stands_at(), `rooms` {id: {floor}}): a wall
    shared by two floors lays a course at each (side_kits.tiers(): 96168 A Watchtower's west at 9.45 and the Road to Isengard's at 11.38), and
    the upper course stands for the tower's top 96169 at 11.75 over the same line, as the census reads it (closer_band.on_line())."""
    floor = (rooms.get(e["a"]) or {}).get("floor")
    return floor is not None and any(hasattr(p, "z") and bool(closer_band.stands_at(float(p.z), float(p.h), float(floor), float(getattr(p, "k", 1.0) or 1.0)))
                                     for p in ps or ())


from bake.side_pieces.side_pieces_file import RECORD, SCHEMA  # noqa: E402


def encode(result, framed=()):
    """The file's bytes: 'Z' + zstd (or 'D' + deflate) of  'SIDP' u32 header length, header JSON, records sorted by frame, storey and tile (x, y within a
    tile as u16 of TILE units; z int16 / 100; yaw u16 / 65536 turns; w the footprint diameter and h the height, u16 / 100; rgb). `framed`: the local
    frames' storeys (bake/side_pieces/side_frames.py lay(), which writes the file)."""
    from bake.side_pieces import side_frames as sf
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
    lines.append("sides beside a city (its interface and gems: no pieces): %d; of them with a recipe left out here: %d; town wall chains outside cities: %s"
                 % (c["city_sides"], c["city_sides_without_pieces"], ", ".join("%s %d" % (m, c["coarse_town_wall_" + m]) for m in sb.WALL_MATERIALS) or "none"))
    lines.append(census.report_line(result))
    lines.append("sides closed by a drop with a course on the rim: %d, closed to %.1f over the room's floor with no gap of %.1f: %d"
                 % (len(result.get("rims") or ()), gap_rule.CLOSE_H, gap_rule.GAP_MOST, c["rim_sides_closed"]))
    past = result.get("past_stretch") or {}
    lines.append("sides with pieces past their own stretch (FIX.666, held at none): %d%s" % (len(past), "  e.g. " + ", ".join("%s %.2f" % kv for kv in sorted(past.items(), key=lambda kv: -kv[1])[:6]) if past else ""))
    if result.get("listing"):
        lines.append("T0 listing (S4 K2; reported, not failing): closed sides by why they have no piece: " + ", ".join("%s %d" % kv for kv in sorted(result["listing"].items(), key=lambda kv: -kv[1])))
    if "unseated" in result:
        lines.append("leaf ways whose seat stands no wall (FIX.907, tests/leaf_seat_ratchet.json): %d%s; of them a seat course unlaid: %d%s" % (
            len(result["unseated"]), "  e.g. " + ", ".join("%s %s" % kv for kv in result["unseated"][:6]) if result["unseated"] else "",
            len(result.get("seat_unlaid") or ()), "  " + ", ".join(k for k, _ in result["seat_unlaid"]) if result.get("seat_unlaid") else ""))
    lines.append("rock doors the planes laid no face for, left a rock leaf in the side's stone course (FIX.1522): %d%s" % (len(result.get("rock_unlaid") or ()), "  " + ", ".join(result["rock_unlaid"]) if result.get("rock_unlaid") else ""))
    unfit = result.get("unfit_covers") or []
    lines.append("hidden gaps whose run does not fit the way's window, left with the old cover: %d%s" % (len(unfit), "".join("\n  " + line for line in unfit)))
    lines.append("towns' dikes not dug as stated: %d%s" % (len(result.get("dikes") or ()), "".join("\n  " + line for line in result.get("dikes") or ())))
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


MODEL_HELD = ("model", side_miniature.HELD, st.ICON, GEM_HELD, HOUSE_HELD)
LAND_HELD = ("mouth", sm.KNOB, "water")
CLOSING_OFF = frozenset(stretches.WAY_ROLES) | frozenset(fr.FRAME_ROLES)


def course_kind(rec):
    """The kind a side record lays as its course (face.wall's "course:<kind>"): its body's main kind, its blocker, its enclosure's kind."""
    body = sb.body_of(rec)
    return sb.MAIN.get(body, body) if body else rec.get("blocker") or (rec.get("enclosure") or {}).get("kind") or DEFAULT_KIND


def one_framed(faces):
    return len({str((face or {}).get("frame", "")) for face in faces.values()}) == 1


def open_face(faces, walls):
    covered = [f for f in sorted(faces) if faces[f].get("covered")]
    if len(faces) != 2 or len(covered) != 1 or not one_framed(faces):
        return None
    shown = "b" if covered[0] == "a" else "a"
    face = faces[shown]
    hangs = face.get("exit", True) and not face.get("leafless") and not face.get("falls") and walls[shown] != "none"
    return shown if hangs else None


def leaf_owner(faces, walls, miniature_rooms):
    owned = [f for f, face in sorted(faces.items()) if str((face or {}).get("room", "")) in miniature_rooms]
    if len(owned) == 1:
        return owned[0]
    shown = open_face(faces, walls)
    if shown:
        return shown
    kits = [f for f in sorted(faces) if walls[f] == "kit"]
    models = [f for f in sorted(faces) if walls[f].startswith("model:")]
    return kits[0] if one_framed(faces) and len(kits) == 1 and len(models) == 1 else None


FLANK_REACH = 2.5


def natural(kind):
    return kind in SPEC and not SPEC[kind][5] and kind not in STRAIGHT_KINDS


def grows(p):
    return natural(p.kind) and p.mesh == SPEC[p.kind][0] and p.mesh not in sparse.MESHES and p.role not in CLOSING_OFF and p.role != "small" and p.lift <= 0


def grown_height(p):
    return min(p.h, piece_height(p.kind, 2.0 * p.wr))


def footed(p):
    """(z, h) of a standing piece over the ground at its middle: the depth it was footed to, else its own bury share."""
    return (p.z - p.under if p.under is not None else -p.blo * p.h), p.h


def top_over(p):
    return p.h + p.lift if p.lift > 0 or p.under is None else p.z + p.h - p.under


def flanks_of(keys, owners, recs, home):
    for k in keys:
        rec, laid = recs.get(k) or {}, home.get(k) or {}
        g = (laid.get("geos") or {}).get(k)
        if g is None or not rec.get("entrance"):
            continue
        stood = laid.get("pieces") or {}
        if any(j not in stood for j in owners):
            return None, False, None
        uc, w = entrance_gap(g, rec)
        lo, hi, reach = uc - w / 2.0, uc + w / 2.0, max(w, FLANK_REACH * min(1.0, g.L / CELL))
        tops, own_frame, tallest, laid_beside = [0.0, 0.0], False, [None, None], {}
        for p in [p for j in list(owners) + list(keys) for p in stood.get(j, ())]:
            u = g.uv(p.x, p.y)[0]
            if p.role in CLOSING_OFF:
                own_frame = own_frame or lo - reach <= u <= hi + reach
                continue
            top = top_over(p)
            for i, beside in enumerate((u <= lo and u + p.ar >= lo - reach, u >= hi and u - p.ar <= hi + reach)):
                if not beside:
                    continue
                tops[i] = max(tops[i], top)
                if grows(p) and (tallest[i] is None or grown_height(p) > grown_height(tallest[i])):
                    tallest[i] = p
                if p.kind in STRAIGHT_KINDS and not natural(p.kind) and p.role != "small" and p.mesh not in LOOSE_MESHES and p.mesh not in sparse.MESHES and p.lift <= 0:
                    pair = laid_beside.setdefault(p.kind, [None, None])
                    if pair[i] is None or sum(footed(p)) > sum(footed(pair[i])):
                        pair[i] = p
        return [round(float(t), 2) for t in tops], own_frame, (g, tallest, laid_beside)
    return None, False, None


def course_top(keys, owners, recs, home, rooms=()):
    for k in keys:
        rec, laid = recs.get(k) or {}, home.get(k) or {}
        g, stood = (laid.get("geos") or {}).get(k), laid.get("pieces") or {}
        course = [p for j in list(owners) + list(keys) for p in stood.get(j, ()) if fr.stands_in_course(p)]
        if g is None or not course:
            continue
        k = min((float((laid.get("scales") or {}).get(room, 1.0)) for room in rooms), default=1.0)
        uc, w = entrance_gap(g, rec) if rec.get("entrance") else (g.L / 2.0, 0.0)
        top = fr.top_beside(course, uc, w * k, along=lambda p, g=g: g.uv(p.x, p.y)[0], scale=k)
        if top is not None:
            return float(top)
    return None


def course_tops(faces, laid_at, recs, home):
    low, scales = {}, {}
    for f, (keys, owners) in laid_at.items():
        frame = faces[f].get("frame")
        rooms = [str(face.get("room", "")) for face in faces.values() if face.get("frame") == frame]
        top = course_top(keys, owners, recs, home, rooms)
        if top is None:
            continue
        low[frame] = min(top, low.get(frame, top))
        scales[frame] = next((home[k].get("scales") or {} for k in keys if k in home), {})
    return {f: round(low[face.get("frame")] / float(scales[face.get("frame")].get(str(face.get("room", "")), 1.0)), 2) for f, face in faces.items() if face.get("frame") in low}


def lower_beside(g, tallest, direction, height=grown_height):
    stood = [i for i in (0, 1) if tallest[i] is not None]
    if not stood:
        return None
    i = min(stood, key=lambda j: height(tallest[j]))
    out = pw.SIDES[direction]
    along = 1 if g.dy * out[0] - g.dx * out[1] > 0 else -1
    return tallest[i], 0 if len(stood) == 2 else along * (1 if i else -1)


def cover_of(face, f, wall, family, rec, shell_rooms, key="", top=None, reach=(0.0, 0.0), beside=None, span=None, leaf=None):
    if not face.get("covered"):
        return None
    if str(face.get("room", "")) in shell_rooms:
        return {"of": "shell"}
    if wall == "kit":
        return kit_cover(f, family, rec, reach)
    kind = wall.split(":", 1)[1] if wall.startswith("course:") else ""
    spec = SPEC.get(kind)
    if spec:
        half = float((face.get("window") or {}).get("width", 0.0)) / 2.0
        lo, hi = span or (-half, half)
        width = float(hi) - float(lo)
        return {"of": "course", "kind": kind, "mesh": spec[0], "piece": float(spec[1]), "colour": "%06x" % spec[6],
                "stones": course_stones(kind, width, top, key or str(face.get("room", "")), f, beside, span)}
    made = wall == "land" and (leaf or {}).get("kind") in way_records.MADE_LEAVES
    return {"of": "leaf", "word": str((leaf or {}).get("cover") or ("rocks" if made else ""))}


def face_leaf(row, f, hinge):
    leaf = dict(row.get("leaf") or {})
    per_face = leaf.pop("per_face", None) or {}
    leaf.update(per_face.get(f if f in per_face else hinge or leaf.get("hinge")) or {})
    return leaf


def kit_cover(f, family, rec, reach):
    faces = {k: x for k, x in (rec.get("faces") or {}).items() if isinstance(x, dict)}
    own = faces.get(f) or {}
    near = own if own.get("kit") or own.get("rock_kit") else next((x for x in faces.values() if x.get("kit")), own)
    family = own.get("family") or family or "worked"
    look = own.get("look")
    drawn = look and len(look) > 2 and look[2]
    kit = str(near.get("kit") or "") if drawn or not near else sk.wall_kit(dict(near, family=family), rec.get("key", ""), f)
    base = (sk.TABLE.get(kit) or {}).get("base", family)
    return {"of": "kit", "family": family if base == "natural" else base, "kit": kit, "reach": list(reach), **({"look": list(look)} if look else {})}


def own_bays(key, faces, pieces, recs, home, entrances):
    bays = {}
    for f, face in faces.items():
        room = str(face.get("room", ""))
        for k in (key, "%s:%s|" % (room, face.get("dir", ""))):
            rec, gap = recs.get(k) or {}, entrances.get(k)
            g = ((home.get(k) or {}).get("geos") or {}).get(k)
            walls = [p.h for p in pieces.get(k, ()) if p.role == "kit_wall"]
            if not (walls and gap and g is not None and rec.get("blocker") == sk.KIT):
                continue
            own = "a" if side_key.rooms_of(k)[0] == room else "b"
            family = str(((rec.get("faces") or {}).get(own) or {}).get("family") or rec.get("family") or "")
            bays[f] = dict(kit_cover(own, family, rec, kit_across(rec, k, g, face["dir"], sk.moved_in(pieces[k]))["reach"]), width=round(float(gap[1]), 3), height=round(max(walls), 3))
            break
    return bays


def looks_in(face, geo):
    side = pw.SIDES[face["dir"]]
    return side[0] * geo.nx + side[1] * geo.ny < 0


def runs_against(face, geo):
    ox, oy = pw.SIDES[face["dir"]]
    return geo.dx * -oy + geo.dy * ox < 0


def ring_covers(faces, answers, gates, bays):
    if not concealing(faces):
        return
    for f, info in gates.items():
        if not info["row"].get("cover_wall") or (answers[f].get("cover") or {}).get("of") == "shell":
            continue
        cover = dict(info["row"]["cover_wall"])
        near, far = cover["span"]
        turned = looks_in(faces[f], info["geo"])
        span = [-far, -near] if turned else [near, far]
        answers[f]["cover"] = dict(cover, of="ring", turned=turned, span=span)
        if f in bays and not (span[0] <= -bays[f]["reach"][0] and span[1] >= 0.0):
            answers[f]["cover"]["bay"] = bays[f]


def gap_covers(faces, answers, gaps):
    unfit = []
    for f, face in faces.items():
        info = gaps.get("%s:%s|" % (face.get("room", ""), face.get("dir", "")))
        own = answers[f].get("cover") or {}
        rocks = answers[f]["wall"] != "none" and own == {"of": "leaf", "word": "rocks"}
        if face.get("unseen") or not info or rocks or own.get("of") in ("shell", "ring"):
            continue
        if concealing(faces) and abs(info["off_middle"]) > 0.05:
            unfit.append("%s:%s: the ring's gap is %.2f off the way's window" % (face.get("room"), face.get("dir"), info["off_middle"]))
            continue
        window = face.get("window") or {}
        bay = {f: dict(own, width=window["width"], height=window["height"])} if own.get("of") == "kit" else {}
        run = {f: {"cover": None}}
        ring_covers(faces, run, {f: info}, bay)
        cover = run[f]["cover"]
        if not cover:
            continue
        if cover.get("rise") and runs_against(face, info["geo"]):
            cover["rise"] = -cover["rise"]
        answers[f]["cover"] = dict(own, behind=cover) if own.get("of") == "course" else cover
    return unfit


def ring_gate(faces, gates):
    if not gates:
        return None
    hung = [dict(info["row"]["hung"]) for info in gates.values()]
    out = [(one.pop("out"), one.pop("foot")) for one in hung]
    stands = {f: {"out": -at if looks_in(faces[f], info["geo"]) else at, "foot": foot, "turned": looks_in(faces[f], info["geo"])}
              for (f, info), (at, foot) in zip(gates.items(), out, strict=True)}
    return dict(hung[0], stands=stands)


def concealing(faces):
    return any(face.get("secret") and face.get("covered") for face in faces.values())


def kit_across(rec, key, g, direction, moved):
    span = sk.wall_span(rec, key)
    out = pw.SIDES[direction]
    f, o = ("a", "b") if out[0] * g.nx + out[1] * g.ny > 0 else ("b", "a")
    reach, jambs = sk.reach_of(rec, key, moved) or span, sk.jambs_of(rec, key, moved) or span
    return {"depth": span[o], "reach": [reach[f], reach[o]], "near": jambs[f], "through": span["a"] + span["b"]}


COVER_ROLES = ("core", "hero", "cover")
LOOSE_MESHES = ("rubble", "tree")


def tall_piece(g, width, beside, center=0.0):
    p, toward = beside
    half = width / 2.0
    rng = random.Random(seed_of(g.key, "tall"))
    tall = make(g, rng, p.kind, "core", half, 2.0 * p.wr, 0.0)
    tall.h = grown_height(p)
    tall.z = -p.blo * tall.h
    tall.u = center + toward * max(0.0, tall.ar - half)
    tall.x, tall.y = g.xy(tall.u, tall.v)
    return tall


def course_stones(kind, width, top, key, f, beside=None, span=None):
    """FIX.1199: the pieces that continue course `kind` across a window `width` wide, laid by the course's own laying (lay_course(), a
    dry-stone wall's lay_stone_wall() to `top`, the course's height beside the window) on a straight side through the window,
    so the cover is the same stones, sizes and tints as the course it closes. A course of growth or rock whose tallest piece `beside` the window
    (lower_beside(): the lower of the two sides') stands over that laying gets one more piece as wide, as high and as deep in the ground as
    that one (tall_piece(), FIX.1517), and one lower than that laying lowers it: the cover stands out from neither neighbour. A straight built
    course's cover is laid at the depth and the height of the lower of the two pieces beside it (footed(), FIX.2179). Only with `span` (a concealed way's frame gap, covered_span(), FIX.1519) does the cover run across that
    span and fill the slits its laying leaves. Rows [mesh, variant, x, z, y, w, h, yaw, rgb] in the window's frame: x along the side from its
    middle, z up from its floor, y across; w the footprint diameter, as the side tiles carry them."""
    from bake.side_pieces import side_variants
    if width <= 0.3:
        return []
    half = width / 2.0
    left, right = (-half, half) if span is None else (float(span[0]), float(span[1]))
    g = Geo("%s#cover:%s" % (key, f), (left, 0.0), (right, 0.0), (0.0, 1.0), -ENCLOSURE_BAND / 2.0, ENCLOSURE_BAND / 2.0,
            sc.run_course(key, 1, ENCLOSURE_BAND))
    rng = random.Random(seed_of(g.key))
    tall = top if top and top > 0.0 else None
    if kind in WALL_BOX_KINDS:
        ps = lay_stone_wall(g, rng, kind, 0.0, width, tall=tall)
    else:
        ps = lay_course(g, rng, kind, 0.0, width)
    ps = [p for p in ps if p.role in COVER_ROLES and p.h > 0.0]
    if span is not None:
        spans = [(p.u - p.ar, p.u + p.ar) for p in ps]
        for a, b in gap_rule.gaps(spans, 0.0, width):
            if b - a < 0.005:
                continue
            wm = SPEC.get(kind, SPEC[DEFAULT_KIND])[1]
            n = max(1, int(math.ceil((b - a) / max(wm, 0.5))))
            step = (b - a) / n
            for i in range(n):
                uc = a + step * (i + 0.5)
                q = make(g, rng, kind, "cover", uc, step + 0.06, line(g, kind, uc))
                if ps:
                    q.h = min(q.h, max(p.h for p in ps))
                ps.append(rubble_of(g, rng, q) if kind in WALL_BOX_KINDS else q)
    if beside and kind in STRAIGHT_KINDS:
        z, high = footed(beside[0])
        for p in ps:
            p.z, p.h = z, high
    elif beside and natural(kind):
        tall = tall_piece(g, width, beside, -left)
        for p in ps:
            p.h = min(p.h, tall.z + tall.h - p.z)
        if tall.z + tall.h > max((p.z + p.h for p in ps), default=0.0):
            ps.append(tall)
    return [[p.mesh, int(side_variants.choose(p.mesh, p.kind, key, p.x, p.y, False, PLACES)[0]), round(p.x, 3), round(p.z, 3),
             round(p.y, 3), round(2.0 * p.wr, 3), round(p.h, 3), round(p.yaw - g.dir, 4), "%06x" % int(p.tint)] for p in ps]


def covered_span(row, face, own_key, pieces, recs, home):
    if not (face.get("secret") and face.get("covered")):
        return None
    rec = recs.get(own_key) or {}
    g = ((home.get(own_key) or {}).get("geos") or {}).get(own_key)
    if g is None or not rec.get("entrance"):
        return None
    laid = pieces.get(own_key, ())
    frames = [p for p in laid if p.role in fr.FRAME_ROLES]
    if not frames:
        return None
    uc, _ = entrance_gap(g, rec)
    scale = frames[0].k or 1.0
    spans = []
    for p in laid:
        if p.role in fr.FRAME_ROLES or not closes(p):
            continue
        u = g.uv(p.x, p.y)[0]
        spans.append((u - p.ar, u + p.ar))
    if any(a - 0.01 * scale <= uc <= b + 0.01 * scale for a, b in spans):
        return None
    left = max([b for a, b in spans if b <= uc + 0.01 * scale], default=None)
    right = min([a for a, b in spans if a >= uc - 0.01 * scale], default=None)
    half = float((face.get("window") or {}).get("width", 0.0)) / 2.0
    lo = -half if left is None else min(-half, (left - uc) / scale)
    hi = half if right is None else max(half, (right - uc) / scale)
    out = pw.SIDES.get(str(face.get("dir")))
    if out is None:
        return None
    sign = g.dx * (-out[1]) + g.dy * out[0]
    return (lo, hi) if sign >= 0 else (-hi, -lo)


def plot_doorways(plots, rows):
    """The way rows that lead into a plot house (the edge table's `plots`) from outside it: the house's own wall stands there, its doorway as wide as the edge step's window."""
    home = {room: made["design"] + ":" + made["rooms"][0] for made in plots for room in made["rooms"]}
    return {key for key, row in rows.items() if len({home.get(str(face.get("room", ""))) for face in (row.get("faces") or {}).values()}) > 1}


NOT_TAKEN, TAKEN_SHELL, TAKEN_ROCK_WALL = 0, 1, 2


def shell_take(shell_rooms, told):
    """Fact side.shell_take, the one decider: what the cave shell takes of the edge `key` (`kit`: kit pieces stand on it; `entrance`: it has one):
    NOT_TAKEN where the shell draws none of its rooms, TAKEN_ROCK_WALL where a built room of the same frame keeps its kit wall in the rock (not on
    water, not an entrance under the open sky, never an undrawn room, which keeps no wall), TAKEN_SHELL else. `told`: {room: {"frame", "watery",
    "sky", "undrawn"}}. Baked into the side index (`shell`)."""
    def take(key, kit, entrance):
        ids = side_key.rooms_of(key)
        own = [rid in shell_rooms for rid in ids]
        if not any(own):
            return NOT_TAKEN
        if len(ids) == 2 and kit and own[0] != own[1]:
            built = told[ids[1] if own[0] else ids[0]]
            if told[ids[0]]["frame"] == told[ids[1]]["frame"] and not built["undrawn"] and not built["watery"] and not (entrance and built["sky"] == "open"):
                return TAKEN_ROCK_WALL
        return TAKEN_SHELL
    return take


def told_of(table, facts, kept=()):
    """{room: {"frame", "watery", "sky", "undrawn", "worked"}} shell_take() and rock_sides.settle() read, of the baked `facts` {room: record}. `worked`: a room of the
    frames `kept` (the shell record's `hewn_kept`) whose words tell of worked walls."""
    framed_in = {rid: fid for fid, f in (table.get("frames") or {}).items() for rid in f["rooms"]}
    return {rid: {"frame": framed_in.get(rid, ""), "watery": r["watery"], "sky": r["sky"], "undrawn": r["undrawn"], "worked": framed_in.get(rid) in kept and rock_sides.worked(r)} for rid, r in (facts or {}).items()}


def room_mark(fact):
    said = (fact.get("look") or {}).get("stands_on") or {}
    mark = (("built", bool(fact.get("built"))), ("stands_on", said.get("on")), ("stands_on_quote", said.get("evidence")),
            ("wall_look", str(fact.get("wall_look") or "")), ("watch_platform", bool(fact.get("watch_platform"))),
            ("culture", str(fact.get("culture") or "")), ("wear_kit", str(fact.get("kit") or "")))
    return {key: value for key, value in mark if value}


def room_facts_in(store_path):
    """{room: its baked facts} of the piece store (room_fact, release step 3r)."""
    from bake.shared.store import Store
    store = Store(store_path, create=False)
    try:
        return {record["id"]: record for record in store.reader().all("room_fact").values()}
    finally:
        store.close()


def reliefs_in(store_path):
    from bake.layout import baked_layout
    from bake.shared.store import Store
    store = Store(store_path, create=False)
    try:
        held = store.reader().all(baked_layout.kind_of(baked_layout.GROUND, baked_layout.LAND))
    finally:
        store.close()
    if not held:
        raise LookupError("no ground record of the rooms in %s: run step 6w first" % store_path)
    return {rid: list(baked_layout.plain(row).get("rl") or ()) for rid, row in held.items()}


def line_backs(rooms, rows):
    stands = {}
    for key, row in sorted(rows.items()):
        for f, face in sorted((row.get("faces") or {}).items()):
            rid, side = str(face.get("room", "")), face.get("dir")
            if face.get("frame") == "world" and side in pw.SIDES and rid in rooms:
                stands.setdefault((pw.stretch_of(rooms, {"a": rid, "dir_a": side}), rooms[rid]["z"]), []).append((key, f))
    backs = {}
    for faces in stands.values():
        for key, f in faces:
            for other, g in faces:
                if other != key:
                    backs.setdefault(key, {})[f] = [other, g]
    return backs


def face_walls(result, framed, rows, edges_by_key, through=None, model_faces=None, miniature_rooms=None, shell_rooms=frozenset(), house_doorways=frozenset(), laid=None, take=None, passages=None):
    passes = [result] + [f["result"] for f in framed or () if f.get("result")]
    through = through or {}
    take = take or shell_take(frozenset(), {})
    pieces, recs, held, land, city, over, entrances, gate_cuts, by_city, apart_rings, home = {}, {}, {}, set(), set(), {}, {}, {}, {}, {}, {}
    shown = sm.shown_in(passes)
    city_laid, screened = aloft_tree.self_walled(), aloft_tree.screened_flets()
    tower_gate = {k for r in passes for k in (r.get("ring") or {}).get("tower_gate") or ()}
    course_face, ring_recs, ring_depth, ring_info, frame_ways, gaps = {}, {}, {}, {}, {}, {}
    for r in passes:
        over.update(r.get("over_wall") or {})
        over.update(r.get("ceded_to") or {})
        for k, ps in (r.get("pieces") or {}).items():
            pieces.setdefault(k, []).extend(ps)
        for k, rec in list((r.get("composed") or {}).items()) + list((r.get("sides") or {}).items()):
            if k not in recs or (r.get("pieces") or {}).get(k):
                recs[k] = rec
                home[k] = r
        for k, v in (r.get("held") or {}).items():
            held.setdefault(k, v)
        for k, v in (r.get("entrances") or {}).items():
            entrances.setdefault(k, v)
        for k, v in (r.get("gate_cuts") or {}).items():
            gate_cuts.setdefault(k, v)
        by_city.update(gate_cuts, **((r.get("ring") or {}).get("apart") or {}))
        apart_rings.update((r.get("ring") or {}).get("apart") or {})
        land.update(r.get("land") or ())
        city.update(r.get("interface") or ())
        ring = r.get("ring") or {}
        apart, plan = ring.get("apart") or {}, ring.get("plan") or {}
        for k, crow in sorted(plan.items()):
            if crow.get("gate_cover") and (k in apart or k in ring.get("laid", ())):
                gaps[k] = {"row": {"cover_wall": crow["gate_cover"]["cover"]}, "off_middle": crow["gate_cover"]["off_middle"], "geo": r["geos"][apart.get(k, k)]}
        for k, ring_key in sorted(apart.items()):
            crow = plan.get(k) or {}
            if not crow.get("course") or not crow.get("gate"):
                continue
            info = {"key": ring_key, "row": crow, "geo": r["geos"][ring_key], "gate": next((g for g, way in (ring.get("gate_ways") or {}).items() if way == k), "")}
            course_face[k] = info
            ring_info[ring_key] = info
            ring_depth[ring_key] = float((crow.get("ring_wall") or ("", "", 0.0, 0.6))[3])
            if crow.get("ring_kit"):
                ring_recs[ring_key] = {"blocker": sk.KIT, "family": "worked",
                                       "faces": {f: {"kit": crow["ring_kit"], "family": "worked"} for f in ("a", "b")}}

    land.update(k for k, e in edges_by_key.items() if laid and bf.rock_laid(e, laid))

    def ring_answer(info):
        if info["row"].get("ring_kit"):
            return "kit", "worked", info["key"]
        return "course:" + sb.WALL_MAIN[info["row"]["kind"]], "worked", info["key"]

    def wall_of(row, f, other):
        face = (row.get("faces") or {}).get(f) or {}
        fk = "%s:%s|" % (face.get("room", ""), face.get("dir", ""))
        keys = [row["key"], fk] if not row["key"].endswith("|") else [row["key"]]
        stood_ring = course_face.get(fk) or (course_face.get(row["key"]) if not face.get("leafless") else None)
        if stood_ring:
            return ring_answer(stood_ring)
        if fk in through:
            far = ((row.get("faces") or {}).get(other) or {}).get("frame") or face.get("frame") or "world"
            return "model:" + str(far), "worked", None
        if row["key"] in tower_gate or city_laid.intersection(str(side.get("room", "")) for side in (row.get("faces") or {}).values()):
            return "course:city", "worked", None
        if str(face.get("room", "")) in screened:
            return "course:city", "worked", None
        portal = str(((edges_by_key.get(row["key"]) or {}).get("portal") or {}).get("space") or "")
        model = "model:" + (portal or str(face.get("frame") or "world")), "worked", None
        if any(held.get(k) in MODEL_HELD for k in keys):
            return model
        for k in [over.get(k) for k in keys if over.get(k) and over.get(k) != k] + keys:
            stood = [p for p in pieces.get(k, ()) if p.role not in CLOSING_OFF]
            if stood and k in shown and str(face.get("room", "")) not in shown[k]:
                return model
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
                return "course:city", "worked", k
        for k in keys:
            if pieces.get(apart_rings.get(k)):
                return "course:city", "worked", k
        mine = next((k for k in keys if k in recs), None)
        return "none", "", mine

    answers, unseated, unlaid, concealed_frames = {}, [], [], {}
    for key, row in sorted(rows.items()):
        faces = row.get("faces") or {}
        if not faces:
            continue
        own_gates = {f: course_face.get("%s:%s|" % (face.get("room", ""), face.get("dir", ""))) or course_face.get(key) for f, face in faces.items()}
        gate = next((info for info in own_gates.values() if info), None)
        seen = {f: face for f, face in faces.items() if not face.get("unseen")}
        gates = {f: info or gate for f, info in own_gates.items() if not faces[f].get("leafless") and f in seen} if gate else {}
        ways_through = {info["gate"] for info in gates.values()} - {""}
        frame_ways.update(dict.fromkeys(ways_through, key))
        concealed = concealing(faces)
        if concealed and ways_through:
            concealed_frames[key] = []
        elif concealed and any(p.role in fr.FRAME_ROLES for p in pieces.get(key, ())):
            concealed_frames[key] = sorted({str(face.get("room", "")) for face in faces.values()
                                            if face.get("room") and face.get("exit") and not (face.get("secret") and face.get("covered"))})
        walls, fams, own = {}, {}, {}
        for f in faces:
            walls[f], fams[f], own[f] = wall_of(row, f, "b" if f == "a" else "a")
        ring_faces = [f for f in faces if own[f] in ring_info]
        if ring_faces:
            first = ring_faces[0]
            for f in faces:
                if walls[f] == "none" and not faces[f].get("leafless"):
                    walls[f], fams[f], own[f] = walls[first], fams[first], own[first]
        for f in faces.keys() - seen.keys():
            walls[f], fams[f], own[f] = "none", "", None
        hinge = None
        if leaf_row(row):
            word = ((edges_by_key.get(key) or {}).get("door") or {}).get("face")
            holder = gate_tower.held_by(edges_by_key.get(key)) if key in tower_gate else ""
            drawn = {f: walls[f] for f in seen}
            hinge = next((f for f, face in seen.items() if holder and str(face.get("room", "")) == holder), None) or stretches.seat(drawn, word, leaf_owner(seen, drawn, miniature_rooms or {}))
            if walls[hinge] == "none":
                unseated.append((key, hinge))
                rec = recs.get(own[hinge] or "") or {}
                if own[hinge] and not any(over.get(k) for k in (key, own[hinge])) and ("blocker" in rec or "enclosure" in rec or sb.body_of(rec)) and not rec.get("same_as"):
                    unlaid.append((own[hinge], "seat unlaid"))
        flanked, framed, lower, laid_at = {}, False, {}, {}
        if leaf_row(row) and key not in tower_gate:
            for f, face in seen.items():
                fk = "%s:%s|" % (face.get("room", ""), face.get("dir", ""))
                keys = [key, fk] if not key.endswith("|") else [key]
                flanks, own_frame, tallest = flanks_of(keys, [over[k] for k in keys if over.get(k) and over[k] != k], recs, home)
                if way_records.face_yard({"wall": walls[f]}):
                    laid_at[f] = (keys, [over[k] for k in keys if over.get(k) and over[k] != k])
                if flanks is not None and walls[f] not in ("land",) and not walls[f].startswith("model:"):
                    flanked[f] = flanks
                    framed = framed or own_frame
                    g_beside, grown, laid_beside = tallest
                    kind = walls[f].split(":", 1)[-1]
                    lower[f] = lower_beside(g_beside, laid_beside[kind], face["dir"], lambda p: sum(footed(p))) if kind in laid_beside \
                        else lower_beside(g_beside, grown, face["dir"])
        stands = {}
        for f in faces:
            rec, g = recs.get(own[f] or "") or {}, ((home.get(own[f] or "") or {}).get("geos") or {}).get(own[f])
            if (own[f] or "") in ring_depth:
                depth = ring_depth[own[f]]
                stands[f] = {"depth": depth, "reach": [depth / 2.0] * 2, "through": depth}
            elif walls[f] == "kit" and rec.get("blocker") == sk.KIT and g is not None:
                stands[f] = kit_across(rec, own[f], g, faces[f]["dir"], sk.moved_in(pieces[own[f]]))
            else:
                depth = way_records.depth_of(walls[f], fams[f])
                stands[f] = {"depth": depth, "reach": [depth / 2.0] * 2, "through": depth}
        spans = {f: covered_span(row, faces[f], own[f] or key, pieces, recs, home) for f in faces}
        kit_stands = any(p.role in stretches.KIT_ROLES for p in pieces.get(key, ()))
        answers[key] = {"faces": {f: {"wall": walls[f], "depth": stands[f]["depth"], **({"near": stands[f]["near"]} if "near" in stands[f] else {}),
                                      "cover": None if f not in seen else cover_of(faces[f], f, walls[f], fams[f], ring_recs.get(own[f] or "") or recs.get(own[f] or "") or {}, shell_rooms, own[f] or "",
                                                        max(flanked[f]) if flanked.get(f) else None, stands[f]["reach"], lower.get(f), spans.get(f), face_leaf(row, f, hinge))} for f in faces},
                        "hinge": hinge, "shell": take(key, kit_stands, key in entrances) == TAKEN_SHELL}
        gate = rock_sides.gate_of(edges_by_key.get(key) or {})
        if gate:
            answers[key]["gate"] = gate
        if ring_faces:
            view_frame = str(faces[ring_faces[0]].get("frame") or "")
            for f in faces if view_frame else ():
                if f not in ring_faces and not faces[f].get("leafless"):
                    answers[key]["faces"][f]["frame"] = view_frame
        if ring_faces and str(((row.get("frame") or {}).get("kind")) or "") == "gate_towers":
            answers[key]["frame"] = {"kind": "none", "file": "", "piece": ""}
        ring_covers(faces, answers[key]["faces"], gates, own_bays(key, faces, pieces, recs, home, entrances) if gates else {})
        result.setdefault("unfit_covers", []).extend(gap_covers(faces, answers[key]["faces"], gaps))
        hung_on = ring_course.hung_faces(row, {f: bool(info["row"].get("hung")) for f, info in own_gates.items() if info and f in seen})
        hung = ring_gate(faces, {f: gates[f] for f in hung_on if f in gates}) if hung_on else None
        if hung:
            answers[key]["hung"] = hung
        if gates:
            answers[key]["ring_gate"] = True
        for f, flanks in flanked.items():
            answers[key]["faces"][f]["flanks"] = flanks
            answers[key]["framed"] = framed
        for f, top in course_tops(faces, laid_at, recs, home).items():
            answers[key]["faces"][f]["course_top"] = top
        for f in faces:
            got = model_faces.of(key, faces[f]) if model_faces is not None and walls[f].startswith("model:") else None
            if got:
                answers[key]["faces"][f]["model"] = got
        drawer = str(row.get("drawer", ""))
        space = drawer[len("model:"):] if drawer.startswith("model:") else next((w[len("model:"):] for w in walls.values() if w.startswith("model:")), "")
        if model_faces is not None and space and len(faces) == 2:
            rooms = {f: str(face.get("room", "")) for f, face in faces.items()}
            answers[key]["own_door"] = {f: model_faces.has_own_door(key, next(r for g, r in rooms.items() if g != f), space, faces[f]) for f in faces}
            answers[key]["asks_gate"] = model_faces.asks_gate(key)
        keys = [key] + ["%s:%s|" % (face.get("room", ""), face.get("dir", "")) for face in faces.values()]
        if not (((edges_by_key.get(key) or {}).get("doorway") or {}).get("opening")) or (gates and any(k in gate_cuts for k in keys)):
            through_wall = max(a["through"] for a in stands.values())
            screened_seat = hinge is not None and walls[hinge] == "course:city" and str(faces[hinge].get("room", "")) in screened
            cut = house_doorway(row, through_wall) if key in house_doorways else cut_of(row, entrances, pieces, through_wall, gate_cuts, screened_seat)
            cut = passage_cut(row, cut, passages or {})
            if cut:
                answers[key]["opening"] = cut
    result["concealed_frames"], result["frame_ways"], result["shell_take"] = concealed_frames, frame_ways, take
    return answers, unseated, unlaid


OPEN_TOP, SQUARE = "open", "square"
TOPPED = ("posts_lintel", "recess", "flush", "kit_doorway")


def house_doorway(row, depth):
    """The opening of a way into a plot house (plot_doorways()): the doorway the house was built with, the edge step's window, square."""
    window = next(iter(row["faces"].values()))["window"]
    return {"width": round(float(window["width"]), 2), "height": round(float(window["height"]), 2), "shape": SQUARE, "depth": round(depth, 3)}


def passage_cut(row, cut, passages):
    """`cut` (cut_of()) as wide as the hand-told cave passage (`passages` {room: width}, shell_members.record()) a way with no leaf runs into."""
    told = [passages[room] for face in (row.get("faces") or {}).values() if (room := str(face.get("room", ""))) in passages]
    if not cut or not told or leaf_row(row):
        return cut
    return dict(cut, width=round(max(told), 2))


def cut_of(row, entrances, pieces, depth, gate_cuts=None, screened=False):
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
    return dict(aloft_tree.screen_opening(), depth=round(depth, 3)) if screened else None


def stage(map_path, out_dir, overlays_dir, shell, frames_to=None, book=None, memo=None, given=None, people=None, facts=None, reliefs=None, clock=None):
    """The side stage over a world folder `out_dir` (sides.json, edges.json.gz, the final height_fine.bin): (result, framed, report). The ONE
    path: the bake's extras() and the command line (main(), every trial) both run it, so a trial measures what the bake lays (exits3's release
    bake, 2026-12-03: main() built its own world, no plates, way windows, miniatures or canyon dress, and 18 trials passed T10 that the bake
    failed 90 times). `frames_to`: where the frames' land goes (frame_land.bin; `out_dir` unless given). `book`: the bake's hand receipt book
    (bake/inputs/hand_receipts.py, world_bake's story `receipts`), where the hand lines' sides are answered (hand_lines()); a fresh one unless given.
    `memo`: a bake.side_pieces.side_keys.Memo over a piece store (run()): the land pass's keys computed again only where what they read changed.
    `shell`: the cave shell's record (bake/cave_shell/shell_members.py record_of(), release step 6c's pieces) the frames' land lays the shell's frames by.
    `given`: {name: bytes} of the files `out_dir` holds none of, world.json, surface.json and the edge table (release step 7s:
    world_io.given_of()). `facts`: {room: its baked facts} (room_facts_in()), which shell_take() reads. `reliefs`: {room: its relief} (reliefs_in(), step 6w's ground record), which gives a frame's doorway the height the walk crosses its line at. `people`: {MMapper id: people} (place.people, bake/people/people_pieces.py), which the fence variants read
    (bake/side_pieces/side_variants.py); none where the caller writes no side_pieces.bin.
    `clock`: a bake.shared.common.Clock that takes the seconds of the stage's parts."""
    from bake.shared import world_io
    clock = clock or Clock()
    folder = world_io.WorldFolder(out_dir, given=given)
    with open(os.path.join(out_dir, "heights.json"), encoding="utf-8") as handle:
        heights = json.load(handle)
    floors = drawn_floors(heights["rooms"], fixed=heights.get("fixed"))
    fixed = heights.get("fixed") or {}
    table = world_io.parse_edges(folder.read_bytes(world_io.EDGES))
    sk.use(table)
    from bake.sockets import gem_fronts
    gem_fronts.after_fit(table["edges"], world_io.surface_of(folder))
    world = pw.load_world(map_path, floors, overlays_dir, table.get("world"), *landform_field.hill_and_dry(out_dir))
    world["room_marks"] = {rid: mark for rid, r in (facts or {}).items() if (mark := room_mark(r))}
    side_open.mark_rooms(world["rooms"], world["room_marks"])
    world["plates"], world["slabs"] = sc.load_plates(map_path, world), sk.slab_floors(world_io.surface_of(folder))
    world["vacated"] = {(int(c[0]), int(c[1])) for c in heights.get("vacated") or ()}
    world["way_sides"] = way_records.sides(table)
    side_miniature.load(world, table, overlays_dir); sc_city.footprints(world, folder)
    doc = plan_of(out_dir)
    edges = side_miniature.unbodied(world, portals.split(world, table, table["edges"], world.setdefault("off", set(doc["off"])), dropped := {}, through := {}))
    edges = sm.plot_faces([sc.void_way(e) for e in edges], table)
    ground = support.of_folder(folder)
    for e, rec in rim.open_sides(sys.modules[__name__], world, edges, doc, ground):
        edges.append(e)
        doc["sides"][e["key"]] = rec
    world["landforms"] = {rid: r["landform"] for rid, r in heights["rooms"].items() if r.get("landform")}; world["canyon_walls"] = {rid: r["canyon_walls"] for rid, r in heights["rooms"].items() if r.get("canyon_walls")}
    world["mouth_laid"], world["building_laid"] = mouth_opening.footprints_of(out_dir), sm.building_laid_of(out_dir)
    world["home_fronts"] = home_clear.fronts_of(out_dir)
    free_laid_rock(doc, table["edges"], world["building_laid"])
    world["takers"] = st.boxes_of(folder, world["rooms"])
    world["course_faces"], world["mouth_knobs"] = sm.course_faces_of(out_dir), sm.mouth_knobs_of(out_dir)
    world["mouth_openings"] = mouth_opening.openings_of(out_dir, heights, world["mouth_laid"])
    flat = flat_of(out_dir, edges)
    from bake.side_pieces import side_frames as sf
    sf.table_rooms(world, table, map_path, overlays_dir)
    world["open_world"], world["kit_ways"] = True, sk.named_ways()
    from bake.side_pieces import side_variants
    world["places"] = side_variants.with_streaks(side_variants.places_of(world.get("desolation"), people, overlays_dir),
                                                 dict(world.get("plates") or {}, **world["rooms"]))
    side_hand.check_housed_rooms(world["places"]["housed"], set(world["rooms"]) | {rid for f in (table.get("frames") or {}).values() for rid in f["rooms"]})
    off = sf.off_storeys(heights["rooms"])
    ground.under = piece_footing.rooms_under({rid: sf.world_row(world["rooms"][rid], n) for rid, n in off.items() if rid in world["rooms"]}, 0)
    ground.drawn = piece_footing.rooms_at({rid: sf.world_row(r, 0) for rid, r in world["rooms"].items() if rid not in off}, 0)
    by_face = defaultdict(list)
    for e in edges:
        for face in (e.get("a"), e.get("b")):
            by_face[face].append(e)
    ground.doorways = sf.lower_doorways(world, {rid: sf.world_row(world["rooms"][rid], n) for rid, n in off.items() if rid in world["rooms"]}, by_face, 0)
    clock.lap("read")
    laid = run(world, edges, doc, ground, flat, bridges_of(world, edges, fixed), sb.lips_of(folder), sb.steps_of(out_dir), memo)
    clock.lap("land sides")
    result = verify(laid, world, edges, doc, ground)
    clock.lap("rules")
    shelled = {str(r) for name in ("rooms", "isles") for r in (shell or {}).get(name) or ()}
    told = told_of(table, facts, (shell or {}).get("hewn_kept") or ())
    rock = {"rooms": sorted(shelled), "watery": sorted(rid for rid, r in (facts or {}).items() if r["watery"]), "worked": sorted(rid for rid, said in told.items() if said["worked"])}
    framed = sf.lay_all(map_path, table, overlays_dir, result, world, heights["rooms"], edges, (folder, frames_to or out_dir), ground, memo, shell, reliefs, rock)
    clock.lap("frames and storeys")
    result["failures"].setdefault("T10", []).extend(sf.laid_by_two(result, framed))
    sf.stood_open(result, framed, (shell or {}).get("open") or ())
    result["way_through"] = through
    gem_doors = [door for socket in way_records.sockets_of(world_io.surface_of(folder)) for door in way_records.gem_doors(socket)]
    result["face_walls"], result["unseated"], unlaid = face_walls(result, framed, world["way_sides"], {e["key"]: e for e in table["edges"]}, through,
                                                                    model_doors.Faces(table, gem_doors), world.get("mini_rooms"), shelled,
                                                                    plot_doorways(table.get("plots") or (), world["way_sides"]), world["building_laid"],
                                                                    shell_take(shelled, told), (shell or {}).get("passages"))
    for key, back in line_backs(world["rooms"], world["way_sides"]).items():
        if key in result["face_walls"]:
            result["face_walls"][key]["back"] = back
    result["seat_unlaid"] = unlaid
    result["rock_unlaid"] = sorted(e["key"] for e in table["edges"] if (f := bf.fronts_of([e])) and f[0]["piece"] == bf.ROCK_DOOR and not bf.rock_laid(e, world["building_laid"]))
    result["failures"]["T0"] += city_ring.towerless([(r.get("ring") or {}).get("plan") or {} for r in [result] + [f["result"] for f in framed]], table["edges"])
    result["failures"]["T8"] += unlaid
    result["held"].update(sf.held_rows(result, framed, edges, dropped, sf.ringed_sides(table)))
    result["listing"] = sf.listing_of(result, framed, edges, doc, sf.ringed_sides(table))
    result["receipts"] = hand_lines(result, framed, overlays_dir, hand_receipts.new_book() if book is None else book)
    result["places"] = side_variants.with_edge_styles(world["places"], edges)
    if memo is not None:
        memo.finish()
    report = whole_report(result, framed, table)
    clock.lap("way walls and lists")
    return result, framed, report


def free_laid_rock(doc, edges, laid):
    """A way whose rock door front the planes laid stands in that face: its plan record runs 0/0 and flanks nothing, whichever room states the look (FIX.1522)."""
    for e in edges:
        enc = (doc["sides"].get(e["key"]) or {}).get("enclosure")
        if enc and bf.rock_laid(e, laid):
            enc["run"] = {"left": 0.0, "right": 0.0, "to_corner": False}
            enc.pop("flank", None)


def plan_of(out_dir):
    """sides.json, side_compose's plan: a plan of another schema has no `off` to split by alike, so its world is baked again."""
    path = os.path.join(out_dir, "sides.json")
    with open(path, encoding="utf-8") as handle:
        doc = json.load(handle)
    if doc.get("schema") != sc.SCHEMA:
        raise ValueError(f"{path}: side plan schema {doc.get('schema')}, this code splits by schema {sc.SCHEMA}'s `off`: bake the side plan again")
    return doc


def extras(map_path, out_dir, overlays_dir, book=None, memo=None, ways_store=None, into=None, given=None, clock=None):
    """The bake's call (release step 7s, or world_bake.planes_stage after the last land write): stage() over `out_dir`; writes side_pieces.bin
    and the frames' land into `into` (`out_dir` unless given) and returns the report and side_pieces.bin's bytes; the hand lines' sides are noted in `book` (stage()). Stops
    the bake (SystemExit) on a town's dike that is not dug as stated (frame_land.dike_faults()) and on a failure of T0, T1, T3, T7, T8, T9 or T10. `memo`: a bake.side_pieces.side_keys.Memo (stage()); after_planes()
    and release() make it under the piece store."""
    from bake.cave_shell import shell_members
    from bake.shared import fault
    from bake.shared.store import store_path
    from bake.people import people_pieces
    from bake.side_pieces import side_frames as sf
    into = into or out_dir
    store = ways_store or store_path()
    result, framed, text = stage(map_path, out_dir, overlays_dir, shell_members.read(store), frames_to=into, book=book, memo=memo, given=given,
                                 people=people_pieces.stored_ids(store), facts=room_facts_in(store), reliefs=reliefs_in(store), clock=clock)
    if result["dikes"]:
        sys.stderr.write(text)
        words = "side pieces: a town's dike is not dug as stated: " + "; ".join(result["dikes"])
        if not fault.tell(words):
            raise SystemExit(words)
    if failed(result) or sf.failures(framed):
        sys.stderr.write(text)
        words = "side pieces: %d rule failures (%s), %d in frames; see the report above" % (failed(result), "/".join(FAILURES), len(sf.failures(framed)))
        if not fault.tell(words):
            raise SystemExit(words)
    most = seat_ceiling()
    if len(result["unseated"]) > most:
        sys.stderr.write(text)
        words = "side pieces: %d leaf ways whose seat stands no wall, over the ceiling %d (%s: it only falls)" % (len(result["unseated"]), most, SEAT_RATCHET)
        if not fault.tell(words):
            raise SystemExit(words)
    written = sf.write(os.path.join(into, "side_pieces.bin"), result, framed, memo)
    if ways_store is not None:
        wall_pieces.step(ways_store, result["face_walls"])
    return text, written


SEAT_RATCHET = os.path.join("tests", "leaf_seat_ratchet.json")


def seat_ceiling():
    """FIX.907's drawn check: the most leaf ways whose seat stands no wall (face_walls()'s `unseated`), tests/leaf_seat_ratchet.json `most.unseated`:
    it only falls, and rises only by the user's word."""
    with open(os.path.join(PROJECT, SEAT_RATCHET), encoding="utf-8") as handle:
        return int(json.load(handle)["most"]["unseated"])


def hand_lines(result, framed, overlays_dir, book):
    """side_hand.note_fates() over the land's pass and every frame's storey: each hand line's side answered in the receipt book `book`
    (bake/inputs/hand_receipts.py, the one record; FIX.832 slice c). Returns the book."""
    from bake.side_plan import side_hand
    rs = [result] + [f["result"] for f in framed]
    sides = dict(result.get("sides") or {})
    for r in rs[1:]:
        sides.update(r.get("composed") or {})
    pieces = {k: ps for r in rs for k, ps in (r.get("pieces") or {}).items() if ps}
    held = {k: v for r in rs for k, v in (r.get("held") or {}).items()}
    city = {k for r in rs for k in r.get("interface") or ()}
    side_hand.note_fates(book, side_hand.hand_sides(overlays_dir), sides, pieces, held, city)
    return book


def whole_report(result, framed, table):
    """The stage's report, the one assembly (extras() and main()): the land's pass, the frames', the holds with no proof (FIX.799 E4), the hand lines."""
    from bake.side_pieces import side_frames as sf
    return report_text(result) + sf.report_text(framed, table) + sf.holds_report(result, framed, table["edges"]) + hand_report(result["receipts"]) \
        + foot_course.report([result, *(f["result"] for f in framed)])


def hand_report(book):
    """The report's line of the hand lines, read from the receipt book (hand_lines()): how many sides are taken, moved and waiting, and each
    one moved or waiting with its why."""
    from bake.side_plan import side_hand
    rows = side_hand.side_receipts(book)
    by = {v: sum(1 for _, verdict, _ in rows if verdict == v) for v in hand_receipts.VERDICTS}
    return "hand lines: %d sides, %s%s\n" % (len(rows), ", ".join("%d %s" % (by[v], v) for v in hand_receipts.VERDICTS),
                                            "".join("\n  %s: %s %s" % row for row in sorted(rows) if row[1] != side_hand.TAKEN))


def after_planes(map_path, out_dir, overlays_dir, log, book=None, ways_store=None):
    """world_bake.planes_stage's call in a baseline, after the last write of the land: the pieces when the folder has a plan (sides.json), else
    nothing. `book`: the bake's hand receipt book, which world_bake writes after (hand_receipts.write()). The release's sides are step 7s
    (release())."""
    if not os.path.exists(os.path.join(out_dir, "sides.json")):
        return
    log("  side pieces: " + extras(map_path, out_dir, overlays_dir, book, None, ways_store)[0].splitlines()[2])


def release(map_path, in_dir, out_dir, overlays_dir, stage_name, log=print):
    """Release step 7s: the side stage over the world in `in_dir` and world.json, surface.json and the edge table from the piece store (world_io.given_of(); extras(), its checks stop the step), the keys from the piece store, the way
    walls put there; side_pieces.bin, side_ways.json.gz and frame_land.bin written into `out_dir`; the world bake's receipt book
    (hand_receipts.book_of()) with the hand lines' sides answered in it put for step 8w; each tile's pieces put in the store
    (bake/side_pieces/tile_pieces.py, what step 8c reads)."""
    from bake.side_pieces import side_keys, tile_pieces
    from bake.shared import world_io
    from bake.shared.store import Store, store_path
    path = store_path()
    clock = Clock()
    memo = side_keys.Memo(Store(path))
    try:
        reader = memo.store.reader()
        book = hand_receipts.book_of(reader, stage_name)
        given = world_io.given_of(reader, stage_name, (world_io.META, world_io.SURFACE, world_io.EDGES))
        text, written = extras(map_path, in_dir, overlays_dir, book, memo, path, into=out_dir, given=given, clock=clock)
        clock.lap("write")
        tile_pieces.put(memo.store, written, tile_pieces.Land.of_folder(world_io.WorldFolder(in_dir, given=given)))
        hand_receipts.put_book(memo.store, book, hand_receipts.SIDES)
        clock.lap("tiles")
    finally:
        memo.store.close()
    log(clock.line("side pieces"))
    log("side pieces: " + text.splitlines()[2] + "\nside pieces (pieces): " + memo.report_line())


def main(argv=None):
    """The side stage from the command line, for trials: stage() over a world folder, the bake's own path (no second way to build its inputs).
    Prints the report; writes side_pieces.bin to --out (the frames' land beside it) when given; exit 1 on a rule failure, as the bake stops."""
    import argparse
    import time
    here = PROJECT
    parser = argparse.ArgumentParser(description="the side pieces over a world folder (data/world, or a copy): the report (and, with --out, side_pieces.bin)")
    parser.add_argument("--map", required=True)
    parser.add_argument("--world", default=os.path.join(here, "data", "world"))
    parser.add_argument("--overlays", default=os.path.join(here, "data", "overlays"))
    parser.add_argument("--out", default=None, help="write side_pieces.bin here, and the frames' land beside it (else the world folder keeps both)")
    parser.add_argument("--store", default=None, help="a piece store (SQLite file): the land pass's keys from it where nothing they read "
                        "changed, and put back (bake/side_pieces/side_keys.py); without it every key is computed")
    parser.add_argument("--in", dest="in_dir", default=None, help="release step 7s: the step's in/ folder; --out is then its out/ folder (release())")
    parser.add_argument("--stage", default="world", help="release step 7s: the world bake stage whose receipt book it reads")
    args = parser.parse_args(argv)
    if args.in_dir:
        if not args.out or args.store:
            parser.error("--in goes with --out (a folder), without --store (the bake's store)")
        release(args.map, args.in_dir, args.out, args.overlays, args.stage)
        return 0
    t0 = time.time()
    from bake.side_pieces import side_frames as sf
    memo = None
    if args.store:
        from bake.side_pieces import side_keys
        from bake.shared.store import Store
        memo = side_keys.Memo(Store(args.store))
    from bake.cave_shell import shell_members
    held = shell_members.record_of(memo.store.reader()) if memo is not None else None
    shell = held if held and held["frames"] else shell_members.shell_record(os.path.join(args.world, "edges.json.gz"), args.map)
    from bake.people import people_pieces
    people = people_pieces.ids_of(memo.store.reader()) if memo is not None else people_pieces.stored_ids()
    from bake.shared.store import store_path
    result, framed, text = stage(args.map, args.world, args.overlays, shell, os.path.dirname(os.path.abspath(args.out)) if args.out else None, memo=memo,
                                 people=people, facts=room_facts_in(args.store or store_path()), reliefs=reliefs_in(args.store or store_path()))
    print(text)
    if memo is not None:
        print(memo.report_line())
        memo.store.close()
    if args.out:
        data = sf.write(args.out, result, framed)
        print("wrote %s: %d bytes (and %s beside it)" % (args.out, len(data), sf.WAYS_FILE))
    print("%.0f s" % (time.time() - t0))
    return 1 if result["dikes"] or failed(result) or sf.failures(framed) else 0


if __name__ == "__main__":
    from bake.side_pieces import side_pieces as _module
    raise SystemExit(_module.main())
