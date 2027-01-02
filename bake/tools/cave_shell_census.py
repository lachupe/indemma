#!/usr/bin/env python3
"""A read-only census of the shipped cave shell's defects (FIX.655, MAPEDIT.1218, block B1), room by room, in these classes:

  no_hollow   a shell room with no hollow over its walked area: no floor under it or no ceiling over it (the room open to the sky, or
              sunk in rock);
  open_edge   the shell standing open: a wall band that ends in the air (a vertical edge of the wall used by one triangle only, welded
              over the tiles), or a hidden way's patch whose walls do not meet the rock round it where the game lays it in (its cut);
              a wall that ends at an open shaft, under a built room above or at a way's opening into a built room (bake/cave_shell/field.py
              openings(): the room's kit walls go on from there) is not one: all cut on purpose;
  in_built    shell triangles inside a built (non-cave) room's rectangle, from its floor to 3 units up (the predicate of
              tests/test_cave_shell.py test_the_shell_stays_out_of_built_rooms on the real map);
  way_uncut   a way (exit) out of a shell room whose walking line (the shell's own, through where the way record's window stands on the
              side, EYE over the ground under it: eye_line()) meets the shell's wall before its opening: before the side for a way
              into a built room or another frame's room, before the stub's flat end for a way out, anywhere for a way between two shell
              rooms; a hidden way is checked on its patch, as the game shows it with Discovery off;
  cut_end_gap the void seen from a built room through the side a way crosses into it from the shell (field.openings(): the built room
              draws no side there, the shell closes it): looking out of the built room across the side, low and level or from above as
              the map camera does, a sight line whose first shell face shows its back, or that meets none and does not end in the cave's
              hollow (floor under, roof over), looks into the void (MAPEDIT.1218: black holes beside the way into the Hewn Halls 109770, where the cut wall's
              ends meet the hall). Counted by the shell room.
  rim_step    the rock's top standing in the air over its edge (FIX.655: saw-toothed flaps along 110035's outer rim, the rim of the vine
              veil's patch flying over its rolled-down rock): an edge of the top (wall, rim and cap, welded) used by one triangle, not
              upright (that is open_edge's), past which, a little out, the highest of the shell's floor, walls and top lies more than
              STEP_DROP below it, or nothing does and it stands more than STEP_VOID over the rock's foot (the lowest floor of the rooms
              near, less mesh.SINK): the rock's top ends there in a step, not rolled down to its foot. The game's view: the tiles cut out
              exactly under each hidden way's patch (clip_out()), the patches laid in. An edge by an open shaft, a built room or a way's
              opening into one is cut on purpose;
  stray_shard a shard of the cave's ground standing up out of it: a floor triangle that rises more than SHARD_RISE and faces up less
              than SHARD_UP (FIX.655: the last row of the vine veil's floor heaped into mounds at its mouth, standing out of the rock);
  lid_hole    the lid torn (MAPEDIT.1261, 118902 Lofty Cavern: "opening or tearing in the cave lid"): sight lines up from the walked area
              at EYE, straight up and slanting (LID_ELEVATIONS, every LID_AZ degrees round), up to the room's ceiling (mesh.room_height())
              and LID_OVER past it, within its rectangle and LID_PAST round it, that meet no shell face and end where no lid covers them,
              or whose first face shows its back; a line ending over a built room (its kit closes it), an open shaft or a way out's flat
              end is not one. Slow (about 0.2 s a room): only with `--lid`;
  exit_uncut  an open exit of the edge table out of a shell room (level, by its side) that the shell's plan has no way for, or whose
              walking line from the room's middle (the shared side's, by a room beside it) to EXIT_PAST past the side meets the shell's wall (MAPEDIT.1201, 101112 "no
              opening to the east": way_uncut tests only the planned ways, and into a built room only up to its side);
  water_tunnel a way between a shell room and a room of water beside it drawn as a tunnel: the cave's hollow spans less than WATER_OPEN of
              their shared side (MAPEDIT.1206, 110036 Landing: "there is no tunnel to the south, south is the lake");
  way_seam    the hollow standing open round a way's opening up or down (MAPEDIT.1404: "the cave still has some tearing" at 119854's
              pit): an edge of the welded floor, walls, ceiling, dark sheet and lid used by one triangle within SEAM_ROUND of the opening
              the way record gives (ways.hole_box()), not on an opening the bake declares (mesh.declared(), the bake's own rule: a
              void's column, a built room, a side into one, where an opening's lining ends open on purpose): its lining does not stand
              on the cut edge. The open far end of a way up to open land (ways.shows_sky()) is none;
  way_covered a way up or down whose opening is not cut, or is covered (MAPEDIT.1400: "caves cover exits almost completelly"): more than
              COVER_MOST of the points inside its opening (ways.opening_field()) under a floor (a way down) or a ceiling or dark sheet (a
              way up) of its room's storey, or under a wall leaning over it, within COVER_UP over the floor;
  frame_gap   a level way's framed window (a door, a gate, an arch: way_records.framed_windows()) that does not fill the shell's opening
              (MAPEDIT.1405: "both do not cover the opening in the cave. They should be wider"): where the way crosses the side
              (rooms.side_point()) and FRAME_BACK inside the room (the rock closing a way out's side stands inside it, field.necks()),
              along the side at EYE over the ground, the hollow runs on more than FRAME_GAP past the window's edge on either side
              before a wall meets it, at both (not a way into a built room);
  way_out_rock a way out of the frame (bake/side_pieces/frame_land.py frame_ways_out(): a level way into a room the frame does not hold, with an
              outside cell past its side) whose walking line from the room's middle to OUT_PAST past the side (onto the outside cell, where
              the game's surround lays its ground: InstanceSurround.way_tiles()) meets the shell's wall (MAPEDIT.1417, A Damp Cave 986:
              "exit out of the cave is full solid, there should be opening out": the way ended in a flat rock face past the side);
  over_jamb   the void over the jambs of a side a way crosses from the shell into a built room (MAPEDIT.1294, 119144 Shattered Forge:
              "tearing, broken connection" under its vault): level lines out of the built room at JAMB_EYES over its floor, above
              cut_end_gap's GAP_EYES and under the built room's ceiling, that meet no face and end out of the hollow or over its roof, or
              meet a back face. Counted by the shell room.

It reads the world's own files, as the bake and the game do: cave_shell.bin through bake/tiles/pack.read_store() and
packing.unpack_tile() (the reader tests/test_cave_shell.py's ShellFile test uses), and the rooms, rectangles and exits of each frame
through bake/cave_shell/rooms.load() from the same edge table. Writes nothing.

    python3 -m bake.tools.cave_shell_census [--world=DIR] [--frame=NAME ...] [--room=ID ...] [--json]

The map-wide counts are report-only bands in data/count_bands.json (cave_shell_no_hollow, ...): a line each, never a failure.
"""
from __future__ import annotations

import argparse
import json
import os
import sys
import time

import numpy as np

from bake.shared.paths import ROOT
from bake.cave_shell import checks, mesh, packing, rooms as R, secrets, space
from bake.tiles import pack
from bake.cave_shell.field import MOUTH_REACH, StoreyField, blind_past, inward, opening_rows, openings, way_end
from bake.cave_shell.shaft_edge import BITE, ShaftEdge

CLASSES = ("no_hollow", "open_edge", "in_built", "way_uncut", "cut_end_gap", "rim_step", "stray_shard", "lid_hole", "exit_uncut",
           "water_tunnel", "over_jamb", "way_seam", "way_covered", "frame_gap", "way_out_rock")
SEAM_ROUND = 1.0
COVER_MOST = 0.1
COVER_UP = 3.0
FRAME_GAP = 0.6
FRAME_BACK = 0.8
FLOOR, WALLS, RIM_CAP, HIGH, DARK, BED, END, END_HIGH = 0, 1, 2, 3, 4, 5, 6, 7
WALL_SEEN = (WALLS, HIGH, END, END_HIGH)
CELL = R.CELL
WELD = pack.QUANTUM      # points a unit: the file's own grid, so two tiles' copies of a point weld
WALKED_TO = 0.75            # share of a room's half its walked lines are sampled to (the hollow keeps in from a side)
HOLLOW_LEAST = 0.5          # share of the walked points with a floor under and a ceiling over, at least
CEILING_OVER = 1.8          # units over the floor a ceiling stands, at least
FLOOR_UNDER = 3.0           # units under the floor the floor (or a water bed) lies, at most
FLAT = 0.4                  # |normal's up| of a floor or ceiling triangle, at least
ROOF_FLAT = 0.05
EYE = 1.2                   # units over the floor a way's walking line is tested at
BUILT_IN = 0.3              # units in from a built room's sides (a wall's foot splays under its kit wall)
BUILT_UP = 3.0              # units over a built room's floor the shell may not stand
UPRIGHT = 0.5               # a wall edge whose rise is at least this share of its length is an end of the band
SEAM_GAP = 0.6              # units a patch's wall may stand off the rock round it at its cut
SEAM_NEAR = 1.0             # units of a cut a patch's wall end counts as at it
CUT_KEEP = 0.75             # units of a void or a built room above where a wall may end
OPEN_KEEP = 1.25            # units more off a way's opening into a built room: the band's end there leans into the cave as its wall does
GAP_STEP = 0.5              # units between the sight lines along an opening's side
GAP_EYES = (0.4, 1.2, 2.4)  # units over the floor of the level sight lines out of the built room
GAP_BACK = 1.0              # units inside the built room the level lines start
GAP_REACH = 4.0             # units past the side they end
GAP_HIGH = ((3.0, 6.0), (4.0, 3.0))   # (units back into the built room, units up) of the sight lines from above, as the map camera looks
GAP_INTO = (1.0, 1.6)       # units past the side they look down to, just under the floor there (past where they cross the floor's height)
GAP_LEAST = 2               # sight lines into the void an opening needs to count (one may graze an edge)
PIT_EDGE = 0.5
STEP_OUT = 0.1              # units out past an edge of the rock's top its step is looked for (a hair: where the cap meets the wall's top at a sharp corner a wider look passed both)
STEP_DROP = 1.5             # units the top may stand over what lies past its edge (the cap over the rim it covers, a ledge)
STEP_VOID = 0.35            # units an edge with nothing past it may stand over the rock's foot
STEP_MEETS = 0.4           # units within which an edge of carved rock's top meets a wall of it
STEP_NEAR = 8.0             # units round an edge within which a room's floor counts for the rock's foot
STEP_LEAST = 2              # steps a room needs to count (one may graze a corner)
END_KEEP = 0.6              # units round a way out's flat end (field.way_end()) where the rock's top may end: the way walks on out there
ON_CUT = 0.02               # units off a patch's rect an edge counts as on its cut (the game's own cut line, where the patch takes over)
SHARD_RISE = 0.5            # units a floor triangle rises from its lowest corner to its highest, at most
SHARD_UP = 0.35             # |normal's up| of a floor triangle, at least
LID_ELEVATIONS = (30, 40, 50, 60, 75)   # degrees over level of the slanting sight lines up (and one straight up)
LID_AZ = 10                 # degrees round between them
LID_EVERY = 4               # every this many of the walked points (walked()) the lines start from, inside the hollow
LID_PAST = 2.0              # units round the room's rectangle a line may run before it ends
LID_OVER = 1.0              # units past the room's ceiling a line rises to
ON_EDGE = 1e-6              # a line through a shared edge or point of two faces meets them (it passed between both in rounding: FIX.796)
LID_ROOF = 4.0              # units past the highest room a lid over a line's end is looked for: the roof rises away from the walls
                            # (mesh.roof_field()), over an unseen room's ceiling too, where the line ended under it (FIX.796)
LID_LEAST = 3               # lines through the lid a room needs to count (one may graze a seam)
LID_SEEN = (FLOOR, WALLS, RIM_CAP, HIGH, DARK, END, END_HIGH)
EXIT_PAST = 0.5             # units past the side it ends
OUT_PAST = MOUTH_REACH + 0.5
WATER_OPEN = 0.6            # share of a side between a cave and its water the hollow spans, at least
JAMB_EYES = (3.0, 3.6, 4.2)  # units over a built room's floor of the level lines over the jambs: up to its ceiling (the kit wall's top and a
                             # vault's rise, RoomCeiling.standard_edge() and RISE)


# --- reading -----------------------------------------------------------------------------------------------------------------------

class ShellFile:
    """The shipped cave_shell.bin, read as the game reads it: the header, then only the sections asked for."""

    def __init__(self, path):
        self.header, self.start, self.data = pack.read_store(path)
        self.frames = self.header.get("frames", {})

    def raw(self, at):
        return pack.section(self.data, self.start, at)

    def storey(self, frame, storey):
        """{batch: (points, triangles)} of a storey's tiles, joined."""
        rows = {}
        for at in self.frames[frame].get("storeys", {}).get(str(storey), {}).values():
            for batch, (v, _n, tri, _shade) in packing.unpack_tile(self.raw(at)).items():
                rows.setdefault(counted_as(batch), []).append((v, tri))
        return join(rows)

    def secrets(self, frame, storey, known=lambda _way: True):
        """[(key, rect (x0, z0, x1, z1) in the shell's space, {batch: (points, triangles)})] of a storey's hidden ways' patches, as drawn
        where `known`("room:direction") says which ways the character knows (secrets.drawn()); by default every way."""
        out, kept = [], self.frames[frame].get("secrets", {})
        for key in sorted(secrets.drawn(kept, known)):
            row = kept[key]
            if int(row.get("storey", 0)) != int(storey):
                continue
            rows = {}
            for batch, (v, _n, tri, _shade) in packing.unpack_tile(self.raw(row["block"])).items():
                rows.setdefault(counted_as(batch), []).append((v, tri))
            out.append((key, tuple(float(c) for c in row["rect"]), join(rows)))
        return out


def counted_as(batch):
    """The batch a triangle is looked at as: a laid floor (laid_floors.py) is the floor."""
    return FLOOR if batch in packing.LAID.values() else batch


def join(rows):
    out = {}
    for batch, parts in rows.items():
        at, tris = 0, []
        for v, t in parts:
            tris.append(np.asarray(t, np.int64).reshape(-1, 3) + at)
            at += len(v)
        out[batch] = (np.vstack([p[0] for p in parts]).astype(float), np.vstack(tris) if tris else np.zeros((0, 3), np.int64))
    return out


def from_parts(parts):
    """{batch: (points, triangles)} of mesh.build()'s parts, as the file holds them (a test's way in)."""
    rows = {}
    for batch, (v, _n, t) in packing.one_block(parts).items():
        rows.setdefault(counted_as(batch), []).append((v, t))
    return join(rows)


def keep(view, drop):
    """`view` without each triangle whose middle `drop(x, z)` says (an array of bools)."""
    out = {}
    for batch, (v, t) in view.items():
        if not len(t):
            continue
        mid = v[t].mean(axis=1)
        out[batch] = (v, t[~drop(mid[:, 0], mid[:, 2])])
    return out


def in_rects(rects):
    def drop(x, z):
        inside = np.zeros(x.shape, bool)
        for x0, z0, x1, z1 in rects:
            inside |= (x > min(x0, x1)) & (x < max(x0, x1)) & (z > min(z0, z1)) & (z < max(z0, z1))
        return inside
    return drop


# --- geometry ----------------------------------------------------------------------------------------------------------------------

def face_up(v, t):
    """|the up share| of each triangle's normal."""
    face = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    return np.abs(face[:, 1]) / np.maximum(np.linalg.norm(face, axis=1), 1e-12)


def covered(px, pz, v, t):
    """(P, M) bools: plan point p inside triangle m's plan (x, z), and (P, M) the triangle's height there."""
    a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
    x, z = px[:, None], pz[:, None]
    d = (b[:, 2] - c[:, 2]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 2] - c[:, 2])
    d = np.where(np.abs(d) < 1e-12, 1e-12, d)
    l1 = ((b[:, 2] - c[:, 2]) * (x - c[:, 0]) + (c[:, 0] - b[:, 0]) * (z - c[:, 2])) / d
    l2 = ((c[:, 2] - a[:, 2]) * (x - c[:, 0]) + (a[:, 0] - c[:, 0]) * (z - c[:, 2])) / d
    l3 = 1.0 - l1 - l2
    inside = (l1 >= -1e-6) & (l2 >= -1e-6) & (l3 >= -1e-6)
    return inside, l1 * a[:, 1] + l2 * b[:, 1] + l3 * c[:, 1]


def segment_hits(p0, p1, v, t):
    """Each triangle the segment p0 -> p1 (3D) passes through (Moller-Trumbore)."""
    if not len(t):
        return np.zeros(0, bool)
    a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
    d = np.asarray(p1, float) - np.asarray(p0, float)
    e1, e2 = b - a, c - a
    h = np.cross(d, e2)
    det = (e1 * h).sum(axis=1)
    ok = np.abs(det) > 1e-12
    inv = np.where(ok, 1.0 / np.where(ok, det, 1.0), 0.0)
    s = np.asarray(p0, float) - a
    u = (s * h).sum(axis=1) * inv
    q = np.cross(s, e1)
    w = (q * d).sum(axis=1) * inv
    k = (e2 * q).sum(axis=1) * inv
    return ok & (u >= 0) & (w >= 0) & (u + w <= 1) & (k >= 0) & (k <= 1)


_boxes = {}


def near_box(v, t, x0, z0, x1, z1, pad=0.0):
    """The triangles whose plan bounds meet the plan box (x0, z0, x1, z1) grown by `pad`. Each triangle array's bounds are worked out
    once (by its identity; classify() clears them)."""
    if not len(t):
        return t
    key = (id(v), id(t))
    if key not in _boxes:
        p = v[t]
        _boxes[key] = (v, t, p[:, :, 0].min(1), p[:, :, 0].max(1), p[:, :, 2].min(1), p[:, :, 2].max(1))
    _v, _t, ax, bx, az, bz = _boxes[key]
    lo_x, hi_x, lo_z, hi_z = min(x0, x1) - pad, max(x0, x1) + pad, min(z0, z1) - pad, max(z0, z1) + pad
    return t[(bx >= lo_x) & (ax <= hi_x) & (bz >= lo_z) & (az <= hi_z)]


def welded(view, batches, owners=False):
    """(points, triangles) of the listed batches welded on the file's grid; with `owners`, also each triangle's batch."""
    vs, ts, bs, at = [], [], [], 0
    for b in batches:
        if b in view and len(view[b][1]):
            v, t = view[b]
            vs.append(v)
            ts.append(t + at)
            bs.append(np.full(len(t), b))
            at += len(v)
    if not vs:
        empty = (np.zeros((0, 3)), np.zeros((0, 3), np.int64))
        return empty + (np.zeros(0, int),) if owners else empty
    v, t, b = np.vstack(vs), np.vstack(ts), np.concatenate(bs)
    key = np.rint(v * WELD).astype(np.int64)
    uniq, inverse = np.unique(key, axis=0, return_inverse=True)
    t = inverse.reshape(-1)[t]
    real = (t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 2] != t[:, 0])     # a wall row run together (no height there) is no triangle
    return (uniq / WELD, t[real], b[real]) if owners else (uniq / WELD, t[real])


SURFACE_STEPS = 4            # a triangle sampled at quarters of its sides: points about a quarter unit apart on the wall


def surface_points(v, t):
    """Points spread over the triangles' faces (a wall's surface, not only its corners), for a distance to it."""
    w = [(i / SURFACE_STEPS, j / SURFACE_STEPS) for i in range(SURFACE_STEPS + 1) for j in range(SURFACE_STEPS + 1 - i)]
    a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
    return np.concatenate([a * (1 - p - q) + b * p + c * q for p, q in w])


def band_ends(v, t, mine=None):
    """The edges of a wall band used by one triangle that rise more than they run: where a wall stops in the air. [(a, b)] points.
    `mine`: which triangles' edges count (the rest, a rim welded on, only close the band's top)."""
    if not len(t):
        return np.zeros((0, 2, 3))
    e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]])
    e = np.sort(e, axis=1)
    uniq, inverse, count = np.unique(e, axis=0, return_inverse=True, return_counts=True)
    lone_edge = count[inverse.reshape(-1)] == 1
    if mine is not None:
        lone_edge &= np.concatenate([mine, mine, mine])
    lone = e[lone_edge]
    a, b = v[lone[:, 0]], v[lone[:, 1]]
    rise = np.abs(a[:, 1] - b[:, 1])
    length = np.linalg.norm(a - b, axis=1)
    up = rise >= UPRIGHT * np.maximum(length, 1e-9)
    return np.stack([a[up], b[up]], axis=1)


# --- the classes -------------------------------------------------------------------------------------------------------------------

def plan(r):
    """(x0, z0, x1, z1) of a room's rectangle in the shell's space (x east, z = -north)."""
    (cx, cy), (hx, hy) = r.centre, r.half
    return cx - hx, -(cy + hy), cx + hx, -(cy - hy)


def walked(place, r):
    """(x, y) plan points of room `r`'s walked area: its middle and its walking lines inside its rectangle, every unit, and a small ring
    round its middle (where figures stand); a tunnel's hollow is no wider than its way, so a box over the whole room would not do."""
    (cx, cy), (hx, hy) = r.centre, r.half
    pts = [(cx, cy)] + [(cx + dx, cy + dy) for dx, dy in ((1.5, 0), (-1.5, 0), (0, 1.5), (0, -1.5))]
    paths = [path for room, _o, _k, path, hidden, _i in ways(place, r.storey) if room == r.id and not hidden]
    paths += [path for a, b, _k, path in place.links if b == r.id]
    lines = [(*path[i], *path[i + 1]) for path in paths for i in range(len(path) - 1)]
    for x0, y0, x1, y1 in lines:
        n = max(2, int(np.hypot(x1 - x0, y1 - y0)) + 1)
        for k in np.linspace(0.0, 1.0, n):
            x, y = x0 + (x1 - x0) * k, y0 + (y1 - y0) * k
            if abs(x - cx) <= hx * WALKED_TO and abs(y - cy) <= hy * WALKED_TO:
                pts.append((x, y))
    return np.array(pts)


def no_hollow(place, r, view):
    """The shares of room `r`'s walked points (walked()) with a floor under them and a roof over them (the shell's ceiling, or a built
    room's floor right above, which closes it where the shell has none: under a bridge over water, mesh.slabs_of()): (both, floor, roof)."""
    (cx, cy), (hx, hy) = r.centre, r.half
    p = walked(place, r)
    px, pz = p[:, 0], -p[:, 1]
    box = (cx - hx, -(cy + hy), cx + hx, -(cy - hy))
    over = np.zeros(px.shape, bool)
    for o in place.rooms.values():
        if not o.shell and o.storey == r.storey + 1 and o not in place.voids:
            x0, z0, x1, z1 = plan(o)
            over |= (px > x0) & (px < x1) & (pz > z0) & (pz < z1)
    ok_floor = np.zeros(px.shape, bool)
    ok_roof = np.zeros(px.shape, bool)
    for batches, test in (((FLOOR,), "floor"), ((HIGH, DARK), "roof")):
        for b in batches:
            if b not in view:
                continue
            v, t = view[b]
            t = near_box(v, t, *box, pad=2.0)
            if not len(t):
                continue
            t = t[face_up(v, t) >= (FLAT if test == "floor" else ROOF_FLAT)]
            if not len(t):
                continue
            inside, h = covered(px, pz, v, t)
            if test == "floor":
                ok_floor |= (inside & (h > r.floor - FLOOR_UNDER) & (h < r.floor + 1.0)).any(axis=1)
            else:
                ok_roof |= (inside & (h > r.floor + CEILING_OVER)).any(axis=1)
    ok_roof |= over
    return float((ok_floor & ok_roof).mean()), float(ok_floor.mean()), float(ok_roof.mean())


def in_built(place, storey, view):
    """{built room id: triangles of the storey's shell inside it}: a built room of this storey or one above, from its floor to BUILT_UP over it."""
    out = {}
    for o in place.rooms.values():
        if o.shell or o.storey < storey or o in place.voids:
            continue
        x0, z0, x1, z1 = plan(o)
        base = (o.storey - storey) * mesh.LEVEL + o.floor
        n = 0
        for b, (v, t) in view.items():
            t = near_box(v, t, x0, z0, x1, z1)
            if not len(t):
                continue
            mid = v[t].mean(axis=1)
            n += int(((mid[:, 0] > x0 + BUILT_IN) & (mid[:, 0] < x1 - BUILT_IN) & (mid[:, 2] > z0 + BUILT_IN) & (mid[:, 2] < z1 - BUILT_IN)
                      & (mid[:, 1] > base - 0.05) & (mid[:, 1] < base + BUILT_UP)).sum())
        if n:
            out[o.id] = n
    return out


def beside(place, r, o, step):
    """Whether room `o` lies across room `r`'s side `step` (dx, dy) on its storey, the way there not shut (rooms.Place.shut)."""
    side = R.shared_side(r, o) if o is not None and o.storey == r.storey else None
    return side is not None and R.step_to(r, side) == (int(step[0]), int(step[1])) and (r.id, (int(step[0]), int(step[1]))) not in place.shut


def reaching(points, past):
    """`points` with its last piece made `past` units longer (shorter where negative)."""
    (ax, ay), (bx, by) = points[-2], points[-1]
    n = max(float(np.hypot(bx - ax, by - ay)), 1e-9)
    return points[:-1] + [(bx + (bx - ax) / n * past, by + (by - ay) / n * past)]


def ways(place, storey):
    """[(room, other, kind, [(x, y)] the walking line in plan units to test, hidden, into)] of the storey's ways out of shell rooms, each
    along the shell's own line (rooms.way_leg(), rooms.walking_path(): through where the way record's window stands on the side); `into`
    is "built" (a built room beside it), "shell" (a shell room) or "out" (anything else: another frame, a room not beside it)."""
    out = []
    for k, step, kind, other in list(place.stubs) + [(k, s, "secret", o) for k, s, _d, o in place.secrets]:
        r = place.rooms[k]
        if r.storey != storey:
            continue
        o = place.rooms.get(other)
        if beside(place, r, o, step):
            into = "shell" if o.shell else "built"
            past = -0.1 if not o.shell else 1.0
        else:
            into = "out"
            past = blind_past(place, r, other, step) - 0.4
        out.append((k, str(other), kind, reaching(R.way_leg(r, step), past), kind == "secret", into))
    for a, b, kind, path in place.links:
        if place.rooms[a].storey != storey:
            continue
        out.append((a, b, kind, list(path), False, "shell"))
    return out


EYE_STEP = 0.5


def eye_line(r, points, view):
    """The walking line `points` [(x, y)] as 3D points EYE over the cave's ground under it (the shell's own floor, the highest under each
    point; room `r`'s floor until the line first finds one, the last found where it leaves the floor): a walker's eyes follow the ground
    through a way between rooms whose floors differ, so a level line from one room's height tests nothing a walker meets."""
    xs, ys = [], []
    for (ax, ay), (bx, by) in zip(points[:-1], points[1:]):
        n = max(1, int(np.ceil(np.hypot(bx - ax, by - ay) / EYE_STEP)))
        t = np.arange(n) / n
        xs.append(ax + (bx - ax) * t)
        ys.append(ay + (by - ay) * t)
    xs, ys = np.concatenate(xs + [[points[-1][0]]]), np.concatenate(ys + [[points[-1][1]]])
    ground = highest_under(xs, -ys, view, (FLOOR,))
    last = r.floor
    out = []
    for x, y, g in zip(xs, ys, ground):
        last = float(g) if np.isfinite(g) else last
        out.append((float(x), last + EYE, float(-y)))
    return out


def way_blocked(r, points, view):
    """Whether the walking line `points` [(x, y)] (plan units), at EYE over the ground (eye_line()), passes through a wall."""
    line = eye_line(r, points, view)
    for b in WALL_SEEN:
        if b not in view:
            continue
        v, t = view[b]
        for p0, p1 in zip(line[:-1], line[1:]):
            near = near_box(v, t, p0[0], p0[2], p1[0], p1[2], pad=0.5)
            if len(near) and segment_hits(p0, p1, v, near).any():
                return True
    return False


def open_edges(place, storey, view, cuts=()):
    """[(x, z, height)] of the wall band's ends in the air: not in a cut (a hidden way's rect), at an open shaft, under a built room above or
    at a way's opening into a built room (field.openings(), the bake's own rule)."""
    # the low band, its top closed by the rim (its top row slopes down with the rock's top by a way out): walls_high shares its file
    # batch with the ceiling, whose edge meets no wall by design
    # batch with the ceiling, whose edge meets no wall by design; the floor welded on too: the wall's foot is its edge (FIX.796 step 3)
    v, t, owner = welded(view, (FLOOR, WALLS, RIM_CAP, END), owners=True)
    ends = band_ends(v, t, owner == WALLS)
    if not len(ends):
        return []
    mid = ends.mean(axis=1)
    x, z = mid[:, 0], mid[:, 2]
    fine = np.zeros(len(mid), bool)
    fine |= ShaftEdge(place.open_over(storey))(x, -z) < CUT_KEEP
    rects = [(x0 - CUT_KEEP, z0 - CUT_KEEP, x1 + CUT_KEEP, z1 + CUT_KEEP) for x0, z0, x1, z1 in
             (plan(o) for o in place.rooms.values() if o.storey > storey and not o.shell and o not in place.voids)]
    rects += [(min(a, c) - SEAM_NEAR, min(b, d) - SEAM_NEAR, max(a, c) + SEAM_NEAR, max(b, d) + SEAM_NEAR) for a, b, c, d in cuts]
    rects += [(min(x0, x1) - OPEN_KEEP, min(-y0, -y1) - OPEN_KEEP, max(x0, x1) + OPEN_KEEP, max(-y0, -y1) + OPEN_KEEP)
              for x0, y0, x1, y1 in openings(place, storey)]
    for x0, z0, x1, z1 in rects:
        fine |= (x > min(x0, x1) - CUT_KEEP) & (x < max(x0, x1) + CUT_KEEP) & (z > min(z0, z1) - CUT_KEEP) & (z < max(z0, z1) + CUT_KEEP)
    return [tuple(float(c) for c in m) for m in mid[~fine]]


def first_hit(p0, p1, v, t):
    """(how far along p0 -> p1, 0 to 1, the first triangle it passes through lies, whether that one's front faces p0), (None, False) where
    it passes through none. The front is -cross(b - a, c - a), as mesh.normals() and Godot wind it; a face's back is not drawn, so a line
    whose first face shows its back sees through it."""
    if not len(t):
        return None, False
    a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
    d = np.asarray(p1, float) - np.asarray(p0, float)
    e1, e2 = b - a, c - a
    h = np.cross(d, e2)
    det = (e1 * h).sum(axis=1)
    ok = np.abs(det) > 1e-12
    inv = np.where(ok, 1.0 / np.where(ok, det, 1.0), 0.0)
    s = np.asarray(p0, float) - a
    u = (s * h).sum(axis=1) * inv
    q = np.cross(s, e1)
    w = (q * d).sum(axis=1) * inv
    k = (e2 * q).sum(axis=1) * inv
    hit = ok & (u >= 0) & (w >= 0) & (u + w <= 1) & (k >= 0) & (k <= 1)
    if not hit.any():
        return None, False
    i = np.flatnonzero(hit)[int(np.argmin(k[hit]))]
    return float(k[i]), bool((-np.cross(e1[i], e2[i]) * d).sum() < 0)


def sight(p0, p1, view, batches):
    """None where the line p0 -> p1 meets no face of `batches`; else whether the first it meets shows it its front."""
    best, front = None, False
    for b in batches:
        if b not in view:
            continue
        v, t = view[b]
        t = near_box(v, t, p0[0], p0[2], p1[0], p1[2], pad=0.5)
        k, f = first_hit(p0, p1, v, t)
        if k is not None and (best is None or k < best):
            best, front = k, f
    return None if best is None else front


def hollow_at(x, z, floor, view):
    """Whether the plan point (x, z) has the shell's floor under it (near `floor`) and its roof over it: the cave's hollow. A roof closes
    the hollow at any slope (ROOF_FLAT: where a tunnel's low roof meets a chamber's vault it stands steep, and is the roof still)."""
    px, pz = np.array([x]), np.array([z])
    found = []
    for batches, up in (((FLOOR,), True), ((HIGH, DARK), False)):
        ok = False
        for b in batches:
            if b not in view:
                continue
            v, t = view[b]
            t = near_box(v, t, x, z, x, z, pad=0.5)
            if not len(t):
                continue
            t = t[face_up(v, t) >= (FLAT if up else ROOF_FLAT)]
            if not len(t):
                continue
            inside, h = covered(px, pz, v, t)
            ok = ok or bool((inside & ((h > floor - FLOOR_UNDER) & (h < floor + 1.0) if up else (h > floor + CEILING_OVER))).any())
        found.append(ok)
    return all(found)


SEEN = (FLOOR, WALLS, RIM_CAP, HIGH, END, END_HIGH)


def over_pit(place, storey):
    """Whether a plan point (x, z) stands over the opening of a way down of `storey` (ways.shaft_boxes(), its wobble and PIT_EDGE round it):
    the floor is cut there on purpose, so a sight line ending over it ends in the cave's hollow."""
    from bake.cave_shell import ways
    grow = ways.OPENING_WOBBLE + PIT_EDGE
    boxes = [box for _k, box in ways.shaft_boxes(place, storey)]
    return lambda x, z: any(x0 - grow <= x <= x1 + grow and y0 - grow <= -z <= y1 + grow for x0, y0, x1, y1 in boxes)


def cut_end_gaps(place, storey, view):
    """{shell room id: sight lines into the void} through the sides ways cross from the shell into built rooms (field.opening_rows(), the
    bake's own rule): along each side, every GAP_STEP, level lines out of the built room at GAP_EYES and lines from above at GAP_HIGH; a
    line whose first shell face shows it its back (drawn from the other side only: seen through), or that meets none and (a level one) does
    not end in the cave's hollow, looks into the void."""
    pit = over_pit(place, storey)
    out = {}
    for k, other, side in opening_rows(place, storey):
        r, o = place.rooms[k], place.rooms[other]
        dx, dy = inward(place, k, side)
        x0, y0, x1, y1 = side
        n = max(1, int(round(np.hypot(x1 - x0, y1 - y0) / GAP_STEP)))
        fl = max(r.floor, o.floor)
        bad = 0
        for i in range(n):
            s = (i + 0.5) / n
            sx, sy = x0 + (x1 - x0) * s, y0 + (y1 - y0) * s
            for eye in GAP_EYES:
                p0 = (sx - dx * GAP_BACK, fl + eye, -(sy - dy * GAP_BACK))
                p1 = (sx + dx * GAP_REACH, fl + eye, -(sy + dy * GAP_REACH))
                seen = sight(p0, p1, view, SEEN)
                if seen is False or (seen is None and not (hollow_at(p1[0], p1[2], r.floor, view) or pit(p1[0], p1[2]))):
                    bad += 1
            for back, up in GAP_HIGH:
                for into in GAP_INTO:
                    p0 = (sx - dx * back, fl + up, -(sy - dy * back))
                    p1 = (sx + dx * into, fl - 0.3, -(sy + dy * into))
                    if not sight(p0, p1, view, SEEN):
                        bad += 1
        if bad >= GAP_LEAST:
            out[k] = out.get(k, 0) + bad
    return out


def rays_first(p0, d, v, t, chunk=64):
    """first_hit() for many segments at once: (how far along each p0 -> p0 + d the first triangle of `t` it passes through lies, inf where
    none; whether that one's front faces it)."""
    a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
    e1, e2 = b - a, c - a
    front = -np.cross(e1, e2)
    far = np.full(len(p0), np.inf)
    seen = np.zeros(len(p0), bool)
    for i in range(0, len(p0), chunk):
        dd = d[i:i + chunk, None, :]
        s = p0[i:i + chunk, None, :] - a[None]
        h = np.cross(dd, e2[None])
        det = (e1[None] * h).sum(-1)
        ok = np.abs(det) > 1e-12
        inv = np.where(ok, 1.0 / np.where(ok, det, 1.0), 0.0)
        u = (s * h).sum(-1) * inv
        q = np.cross(s, e1[None])
        w = (q * dd).sum(-1) * inv
        k = (e2[None] * q).sum(-1) * inv
        k = np.where(ok & (u >= -ON_EDGE) & (w >= -ON_EDGE) & (u + w <= 1 + ON_EDGE) & (k >= 0) & (k <= 1), k, np.inf)
        j = k.argmin(axis=1)
        far[i:i + chunk] = k[np.arange(len(j)), j]
        seen[i:i + chunk] = (front[j] * d[i:i + chunk]).sum(-1) < 0
    return far, seen


def first_of(p0, d, view, batches, box, pad):
    """rays_first() over `batches`, the triangles near the plan box `box` (x0, z0, x1, z1) grown by `pad`."""
    far, seen = np.full(len(p0), np.inf), np.zeros(len(p0), bool)
    for b in batches:
        if b not in view:
            continue
        v, t = view[b]
        t = near_box(v, t, *box, pad=pad)
        if not len(t):
            continue
        k, f = rays_first(p0, d, v, t)
        nearer = k < far
        far[nearer], seen[nearer] = k[nearer], f[nearer]
    return far, seen


def lid_lines(place, r, view):
    """(starts, segments) of room `r`'s sight lines up (the class lid_hole): from every LID_EVERY-th walked point inside the hollow, at EYE,
    one straight up and one every LID_AZ degrees round at each of LID_ELEVATIONS, each up to the room's ceiling and LID_OVER past it or
    to its rectangle grown by LID_PAST, whichever comes first."""
    (cx, cy), (hx, hy) = r.centre, r.half
    rise = mesh.room_height(place, r) + LID_OVER - EYE
    x0, x1, y0, y1 = cx - hx - LID_PAST, cx + hx + LID_PAST, cy - hy - LID_PAST, cy + hy + LID_PAST
    p0, d = [], []
    for x, y in walked(place, r)[::LID_EVERY]:
        if not hollow_at(x, -y, r.floor, view):
            continue
        start = (x, r.floor + EYE, -y)
        p0.append(start)
        d.append((0.0, rise, 0.0))
        for el in np.radians(LID_ELEVATIONS):
            for az in np.radians(np.arange(0, 360, LID_AZ)):
                ux, uy = float(np.cos(az)), float(np.sin(az))
                out = [(x1 - x) / ux if ux > 1e-9 else (x0 - x) / ux if ux < -1e-9 else np.inf,
                       (y1 - y) / uy if uy > 1e-9 else (y0 - y) / uy if uy < -1e-9 else np.inf]
                run = min(rise / np.tan(el), min(out))
                p0.append(start)
                d.append((ux * run, run * np.tan(el), -uy * run))
    return np.array(p0, float).reshape(-1, 3), np.array(d, float).reshape(-1, 3)


def lid_holes(place, storey, view):
    """{shell room id: {lines, through, back}} (the class lid_hole), LID_LEAST lines or more: `through` meet no face and end under no lid,
    `back` see a face's back first (a band of the wall or rim hanging over the walked area, seen from behind)."""
    keep_out = [plan(o) for o in place.rooms.values() if not o.shell and o.storey >= storey and o not in place.voids]
    keep_out += way_ends(place, storey)
    shaft = ShaftEdge(place.open_over(storey))
    out = {}
    for r in place.on(storey):
        p0, d = lid_lines(place, r, view)
        if not len(p0):
            continue
        (cx, cy), (hx, hy) = r.centre, r.half
        box, pad = (cx - hx, -(cy + hy), cx + hx, -(cy - hy)), LID_PAST + 0.5
        far, seen = first_of(p0, d, view, LID_SEEN, box, pad)
        back, through = int((np.isfinite(far) & ~seen).sum()), 0
        for i in np.flatnonzero(~np.isfinite(far)):        # through nothing: is a lid over where it ends?
            e = p0[i] + d[i]
            if shaft(e[:1], -e[2:])[0] < 0.0 or any(min(a, c) < e[0] < max(a, c) and min(b, f) < e[2] < max(b, f) for a, b, c, f in keep_out):
                continue
            up = np.array([(0.0, r.floor + space.dark_over(r) + LID_OVER + LID_ROOF - e[1], 0.0)])
            k, f = first_of(e[None], up, view, LID_SEEN, (e[0], e[2], e[0], e[2]), 0.5)
            through += int(not (np.isfinite(k[0]) and f[0]))
        if back + through >= LID_LEAST:
            out[r.id] = {"lines": back + through, "through": through, "back": back}
    return out


def side_of(step):
    """The side name of a room whose side is crossed by the unit step (dx, dy) out of it."""
    return {(1, 0): "east", (-1, 0): "west", (0, 1): "north", (0, -1): "south"}[(int(round(step[0])), int(round(step[1])))]


def planned_sides(place, storey):
    """{shell room id: {side}} the shell's plan has a way across (stubs, hidden ways, links between shell rooms)."""
    out = {}
    for k, step, _kind, _other in list(place.stubs) + [(k, s, "secret", o) for k, s, _d, o in place.secrets]:
        out.setdefault(k, set()).add(side_of(step))
    for a, b, _kind, _path in place.links:
        ra, rb = place.rooms[a], place.rooms[b]
        side = R.shared_side(ra, rb)
        for room, other in ((ra, rb), (rb, ra)):
            if side is not None:
                x0, y0, x1, y1 = side
                step = (np.sign(x0 - room.centre[0]), 0) if x0 == x1 else (0, np.sign(y0 - room.centre[1]))
            else:
                dx, dy = other.centre[0] - room.centre[0], other.centre[1] - room.centre[1]
                step = (np.sign(dx), 0) if abs(dx) >= abs(dy) else (0, np.sign(dy))
            out.setdefault(room.id, set()).add(side_of(step))
    return out


def exits_uncut(place, storey, view, exits):
    """{shell room id: [{to, side, why}]} (the class exit_uncut) of `exits` ({room: [(side, other)]}: the edge table's open level exits)."""
    planned = planned_sides(place, storey)
    out = {}
    for r in place.on(storey):
        for side, other in exits.get(r.id, ()):
            if side not in R.STEP:
                continue
            step = R.STEP[side]
            o = place.rooms.get(str(other))
            shared = R.shared_side(r, o) if o is not None and o.storey == r.storey else None
            on_side = shared is not None and R.step_to(r, shared) == step
            past = min(EXIT_PAST, blind_past(place, r, other, step) - 0.4)
            line = reaching(R.way_leg(r, step, R.crossing_of(r, shared) if on_side else None), past)
            rock_door = "%s:%s" % (r.id, side) in place.doors
            apart = o is not None and o.storey == r.storey and o.shell and shared is None
            why = "unplanned" if side not in planned.get(r.id, ()) else \
                "walled" if not rock_door and not apart and way_blocked(r, line, view) else ""
            if why:
                out.setdefault(r.id, []).append({"to": str(other), "side": side, "why": why})
    return out


def ways_out_rock(place, storey, view):
    """{shell room id: [{side}]} (the class way_out_rock) of the storey's ways out of the frame with an outside cell (rooms.Place.outside)
    whose walking line to OUT_PAST past the side meets the shell's wall."""
    out = {}
    for (k, step), _cell in sorted(place.outside.items()):
        r = place.rooms[k]
        if r.storey == storey and way_blocked(r, reaching(R.way_leg(r, step), OUT_PAST), view):
            out.setdefault(k, []).append({"side": side_of(step)})
    return out


def water_tunnels(place, storey, view):
    """{shell room id: {to, open}} (the class water_tunnel): a way between a cave room and a room of water beside it whose hollow spans less
    than WATER_OPEN of their shared side."""
    out = {}
    pairs = [(a, b) for a, b, _k, _p in place.links] + [(k, o) for k, _s, _kind, o in place.stubs]
    for a, b in pairs:
        ra, rb = place.rooms.get(a), place.rooms.get(b)
        if ra is None or rb is None or ra.storey != storey or rb.storey != storey:
            continue
        wet = [x.terrain in R.WET_TERRAINS for x in (ra, rb)]
        if wet[0] == wet[1]:
            continue
        cave = ra if not wet[0] else rb
        if not cave.shell:
            continue
        side = R.shared_side(ra, rb)
        if side is None:
            continue
        x0, y0, x1, y1 = side
        n = max(1, int(round(np.hypot(x1 - x0, y1 - y0) / GAP_STEP)))
        hollow = sum(hollow_at(x0 + (x1 - x0) * (i + 0.5) / n, -(y0 + (y1 - y0) * (i + 0.5) / n), cave.floor, view) for i in range(n))
        if hollow < WATER_OPEN * n:
            out[cave.id] = {"to": (rb if cave is ra else ra).id, "open": round(hollow / n, 2)}
    return out


def roof_over(x, z, h, view):
    """Whether a flat face of the shell's roof (ceiling or dark sheet) stands over height `h` at plan point (x, z)."""
    px, pz = np.array([x]), np.array([z])
    for b in (HIGH, DARK):
        if b not in view:
            continue
        v, t = view[b]
        t = near_box(v, t, x, z, x, z, pad=0.5)
        if len(t):
            t = t[face_up(v, t) >= FLAT]
        if len(t):
            inside, hh = covered(px, pz, v, t)
            if (inside & (hh > h)).any():
                return True
    return False


def over_jambs(place, storey, view):
    """{shell room id: lines} (the class over_jamb): along each side a way crosses from the shell into a built room (opening_rows()), every GAP_STEP,
    level lines out of the built room at JAMB_EYES over its floor that meet a back face first, or none and end where no hollow with a roof
    over the line is."""
    pit = over_pit(place, storey)
    out = {}
    for k, other, side in opening_rows(place, storey):
        r, o = place.rooms[k], place.rooms[other]
        dx, dy = inward(place, k, side)
        x0, y0, x1, y1 = side
        n = max(1, int(round(np.hypot(x1 - x0, y1 - y0) / GAP_STEP)))
        bad = 0
        for i in range(n):
            s = (i + 0.5) / n
            sx, sy = x0 + (x1 - x0) * s, y0 + (y1 - y0) * s
            for eye in JAMB_EYES:
                h = o.floor + eye
                p0 = (sx - dx * GAP_BACK, h, -(sy - dy * GAP_BACK))
                p1 = (sx + dx * GAP_REACH, h, -(sy + dy * GAP_REACH))
                seen = sight(p0, p1, view, SEEN + (DARK,))
                if seen is False or (seen is None and not ((hollow_at(p1[0], p1[2], r.floor, view) or pit(p1[0], p1[2])) and roof_over(p1[0], p1[2], h, view))):
                    bad += 1
        if bad >= GAP_LEAST:
            out[k] = out.get(k, 0) + bad
    return out


def way_boxes(place, storey):
    """[(room, direction, (x0, y0, x1, y1) plan)] of the openings of the ways up and down of `storey`'s shell rooms that show."""
    from bake.cave_shell import ways
    out = []
    for (k, direction), anchor in sorted(place.way_spots.items()):
        r = place.rooms.get(k)
        if r is None or r.storey != storey or not r.shell or anchor.get("hidden"):
            continue
        box = ways.hole_box(anchor, r)
        if box is not None:
            out.append((r, direction, box))
    return out


def round_opening(mid, box):
    """Which of the points `mid` lie within SEAM_ROUND of the opening `box` (x0, y0, x1, y1)."""
    x0, y0, x1, y1 = box
    return (mid[:, 0] > x0 - SEAM_ROUND) & (mid[:, 0] < x1 + SEAM_ROUND) & (-mid[:, 2] > y0 - SEAM_ROUND) & (-mid[:, 2] < y1 + SEAM_ROUND)


def way_seams(place, storey, view):
    """{room: [direction]} of way_seam."""
    v, t = welded(view, (FLOOR, WALLS, HIGH, DARK, END, END_HIGH))
    if not len(t):
        return {}
    e = np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), axis=1)
    uniq, count = np.unique(e, axis=0, return_counts=True)
    lone = uniq[count == 1]
    mid = (v[lone[:, 0]] + v[lone[:, 1]]) / 2.0
    f = StoreyField(place, storey)
    mid = mid[~(mesh.declared(f, mid[:, 0], -mid[:, 2]) | mesh.apart(f, v, t)[lone].all(axis=1))]
    boxes = [(r, direction, round_opening(mid, box)) for r, direction, box in way_boxes(place, storey)]
    from bake.cave_shell import ways
    sky = np.zeros(len(mid), bool)
    for r, direction, near in boxes:
        if near.any() and direction == "up" and ways.shows_sky(place, r.id):
            sky |= near & (mid[:, 1] >= mid[near, 1].max() - 1.0 / WELD)
    out = {}
    for r, direction, near in boxes:
        if (near & ~sky).any():
            out.setdefault(r.id, []).append({"way": direction, "edges": int((near & ~sky).sum())})
    return out


def ways_covered(place, storey, view):
    """{room: [what]} of way_covered."""
    from bake.cave_shell import ways
    out = {}
    for r, direction, box in way_boxes(place, storey):
        x0, y0, x1, y1 = box
        X, Y = np.meshgrid(np.linspace(x0, x1, 9), np.linspace(y0, y1, 9))
        inside = ways.opening_field(X.ravel(), Y.ravel(), box) < -0.2
        px, pz = X.ravel()[inside], -Y.ravel()[inside]
        if not len(px):
            continue
        hit = np.zeros(len(px), bool)
        RX, RY = np.meshgrid(np.linspace(x0 - 1.5, x1 + 1.5, 13), np.linspace(y0 - 1.5, y1 + 1.5, 13))
        RX, RY = RX.ravel(), RY.ravel()
        ring = ways.opening_field(RX, RY, box) > 0.4
        roof = r.floor + COVER_UP
        for b in (HIGH, DARK) if direction == "up" else ():
            if b in view:
                v, t = view[b]
                t = near_box(v, t, x0, -y1, x1, -y0, pad=1.5)
                if len(t):
                    ins, h = covered(RX[ring], -RY[ring], v, t[face_up(v, t) >= FLAT])
                    if ins.any():
                        roof = max(roof, float(np.where(ins, h, -np.inf).max()))
        for b in (FLOOR, WALLS, HIGH, DARK, END, END_HIGH):
            if b not in view:
                continue
            v, t = view[b]
            t = near_box(v, t, x0, -y1, x1, -y0, pad=0.5)
            if not len(t):
                continue
            if b in (HIGH, DARK) and direction == "up":
                flat = face_up(v, t) >= FLAT
                ins, h = covered(px, pz, v, t[flat])
                hit |= (ins & (h < roof + 0.5)).any(axis=1)
                t = t[~flat]
            if b == FLOOR and direction == "down":
                ins, _h = covered(px, pz, v, t)
                hit |= ins.any(axis=1)
                continue
            if b in WALL_SEEN and len(t):
                ins, h = covered(px, pz, v, t)
                hit |= (ins & (h > r.floor + 0.3) & (h < r.floor + COVER_UP)).any(axis=1)
        share = float(hit.mean())
        if share > COVER_MOST:
            out.setdefault(r.id, []).append({"way": direction, "covered": round(share, 2)})
    return out


def frame_gaps(place, storey, view):
    """{room: [what]} of frame_gap."""
    from bake.cave_shell.field import framed_by_side, level_ways, window_of
    framed = framed_by_side(place)
    out = {}
    for k, step, o, _radius, (sx, sy) in level_ways(place, storey):
        r = place.rooms[k]
        window = window_of(framed, k, step, o)
        if window is None or (o is not None and R.end_of(place, k, o.id, step) == R.ROOM_END):
            continue
        side = side_of(step)
        hx, hy = r.half
        dx, dy = step
        w = r.way_frame.shape(float(window["width"])) / 2.0
        ux, uy = (0.0, 1.0) if dx else (1.0, 0.0)
        reach = hy if dx else hx
        gaps = []
        for back in (0.0, FRAME_BACK):
            mx, my = sx - dx * back, sy - dy * back
            if not hollow_at(mx, -my, r.floor, view):
                continue
            h = float(highest_under(np.array([mx]), np.array([-my]), view, (FLOOR,))[0]) + EYE
            worst = 0.0
            for sign in (-1.0, 1.0):
                p0 = (mx, h, -my)
                p1 = (mx + sign * ux * (w + reach), h, -(my + sign * uy * (w + reach)))
                first = w + reach
                for b in WALL_SEEN:
                    if b not in view:
                        continue
                    v, t = view[b]
                    t = near_box(v, t, min(p0[0], p1[0]), min(p0[2], p1[2]), max(p0[0], p1[0]), max(p0[2], p1[2]), pad=0.5)
                    if not len(t):
                        continue
                    along, _front = first_hit(p0, p1, v, t)
                    if along is not None:
                        first = min(first, float(along) * (w + reach))
                worst = max(worst, first - w)
            gaps.append(worst)
        if gaps and min(gaps) > FRAME_GAP:
            out.setdefault(k, []).append({"side": side, "window": round(2 * w, 2), "gap": round(min(gaps), 2)})
    return out


def clip_plane(poly, axis, value, keep_below):
    """The part of a convex polygon (points (x, height, z)) on one side of the plane `axis` = `value`."""
    out = []
    n = len(poly)
    for i in range(n):
        a, b = poly[i], poly[(i + 1) % n]
        ina = a[axis] <= value if keep_below else a[axis] >= value
        inb = b[axis] <= value if keep_below else b[axis] >= value
        if ina:
            out.append(a)
        if ina != inb:
            k = (value - a[axis]) / (b[axis] - a[axis])
            out.append(a + (b - a) * k)
    return out


def clip_out(view, rects):
    """`view` with every triangle cut exactly at each of `rects` (x0, z0, x1, z1) and the part inside left out: the game cuts the tiles
    under a shown patch by the fragment (cave_shell_draw.gd set_secret_cuts()), not by the triangle."""
    if not rects:
        return view
    out = {}
    for batch, (v, t) in view.items():
        vs, ts, at = [v], [], len(v)
        keep = np.ones(len(t), bool)
        for x0, z0, x1, z1 in rects:
            lo_x, hi_x, lo_z, hi_z = min(x0, x1), max(x0, x1), min(z0, z1), max(z0, z1)
            if not len(t):
                break
            p = v[t]
            touch = keep & (p[:, :, 0].max(1) > lo_x) & (p[:, :, 0].min(1) < hi_x) & (p[:, :, 2].max(1) > lo_z) & (p[:, :, 2].min(1) < hi_z)
            for k in np.flatnonzero(touch):
                keep[k] = False
                rest = [q for q in v[t[k]]]
                for axis, value, below in ((0, lo_x, True), (0, hi_x, False), (2, lo_z, True), (2, hi_z, False)):
                    if len(rest) < 3:
                        break
                    part = clip_plane(rest, axis, value, below)
                    if len(part) >= 3:
                        vs.append(np.array(part))
                        ts.append(np.array([[at, at + i, at + i + 1] for i in range(1, len(part) - 1)], np.int64))
                        at += len(part)
                    rest = clip_plane(rest, axis, value, not below)
        tri = np.vstack([t[keep]] + ts) if ts else t[keep]
        out[batch] = (np.vstack(vs), tri)
    return out


def highest_under(px, pz, view, batches, cell=4.0):
    """The highest face of `batches` over each plan point (x, z), -inf where none."""
    best = np.full(px.shape, -np.inf)
    if not len(px):
        return best
    keys = np.stack([np.floor(px / cell), np.floor(pz / cell)], axis=1).astype(np.int64)
    groups = {}
    for i, key in enumerate(map(tuple, keys)):
        groups.setdefault(key, []).append(i)
    for (gx, gz), idx in groups.items():
        idx = np.array(idx)
        for b in batches:
            if b not in view:
                continue
            v, t = view[b]
            t = near_box(v, t, gx * cell, gz * cell, (gx + 1) * cell, (gz + 1) * cell)
            if not len(t):
                continue
            inside, h = covered(px[idx], pz[idx], v, t)
            best[idx] = np.maximum(best[idx], np.where(inside, h, -np.inf).max(axis=1))
    return best


def kept_cuts(place, storey):
    """Rects (x0, z0, x1, z1) round what the shell's rock is cut at on purpose: open shafts, built rooms of this storey or one above, ways'
    openings into built rooms."""
    rects = [(a - BITE, -d - BITE, c + BITE, -b + BITE) for a, b, c, d in place.open_over(storey)]
    rects += [(x0 - CUT_KEEP, z0 - CUT_KEEP, x1 + CUT_KEEP, z1 + CUT_KEEP) for x0, z0, x1, z1 in
              (plan(o) for o in place.rooms.values() if o.storey >= storey and not o.shell and o not in place.voids)]
    rects += [(min(x0, x1) - OPEN_KEEP, min(-y0, -y1) - OPEN_KEEP, max(x0, x1) + OPEN_KEEP, max(-y0, -y1) + OPEN_KEEP)
              for x0, y0, x1, y1 in openings(place, storey)]
    return rects


def way_ends(place, storey):
    """Rects (x0, z0, x1, z1) round the flat ends of the storey's ways out (field.way_end(): not into a built room or a shell room beside
    it, hidden ways too), END_KEEP each way."""
    out = []
    for k, step, _kind, other in list(place.stubs) + [(k, s, "secret", o) for k, s, _d, o in place.secrets]:
        r, o = place.rooms[k], place.rooms.get(other)
        if r.storey != storey or beside(place, r, o, step):
            continue
        x0, y0, x1, y1 = way_end(r, step, blind_past(place, r, other, step))
        out.append((min(x0, x1) - END_KEEP, -max(y0, y1) - END_KEEP, max(x0, x1) + END_KEEP, -min(y0, y1) + END_KEEP))
    return out


def rim_steps(place, storey, view, cuts=()):
    """[(x, z, height, how far it stands over what lies past it)] of the edges where the rock's top ends in a step (the class rim_step)."""
    # the floor welded on too: the wall's foot is the floor's edge (FIX.796 step 3), no step; only the top's own edges count
    v, t, owner = welded(view, (FLOOR, WALLS, RIM_CAP, END), owners=True)
    if not len(t):
        return []
    e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]])
    third = np.concatenate([t[:, 2], t[:, 0], t[:, 1]])
    key = np.sort(e, axis=1)
    _u, inverse, count = np.unique(key, axis=0, return_inverse=True, return_counts=True)
    lone = (count[inverse.reshape(-1)] == 1) & np.tile(owner != FLOOR, 3)
    e, third, mine = e[lone], third[lone], np.tile(owner, 3)[lone]
    a, b, c = v[e[:, 0]], v[e[:, 1]], v[third]
    rise = np.abs(a[:, 1] - b[:, 1])
    flat = rise < UPRIGHT * np.maximum(np.linalg.norm(a - b, axis=1), 1e-9)
    a, b, c, mine = a[flat], b[flat], c[flat], mine[flat]
    mid = (a + b) / 2
    ex, ez = b[:, 0] - a[:, 0], b[:, 2] - a[:, 2]
    size = np.maximum(np.hypot(ex, ez), 1e-9)
    nx, nz = ez / size, -ex / size
    away = np.sign(-((c[:, 0] - a[:, 0]) * nx + (c[:, 2] - a[:, 2]) * nz))
    away = np.where(away == 0, 1.0, away)
    qx, qz = mid[:, 0] + nx * away * STEP_OUT, mid[:, 2] + nz * away * STEP_OUT
    fine = np.zeros(len(mid), bool)
    for x0, z0, x1, z1 in kept_cuts(place, storey) + way_ends(place, storey):
        fine |= (mid[:, 0] > min(x0, x1)) & (mid[:, 0] < max(x0, x1)) & (mid[:, 2] > min(z0, z1)) & (mid[:, 2] < max(z0, z1))
    for x0, z0, x1, z1 in cuts:          # on a patch's cut line: the game cuts the tiles there, the patch takes over (open_edge's seams)
        lo_x, hi_x, lo_z, hi_z = min(x0, x1), max(x0, x1), min(z0, z1), max(z0, z1)
        along = (mid[:, 0] > lo_x - ON_CUT) & (mid[:, 0] < hi_x + ON_CUT) & (mid[:, 2] > lo_z - ON_CUT) & (mid[:, 2] < hi_z + ON_CUT)
        fine |= along & ((np.abs(mid[:, 0] - lo_x) < ON_CUT) | (np.abs(mid[:, 0] - hi_x) < ON_CUT)
                         | (np.abs(mid[:, 2] - lo_z) < ON_CUT) | (np.abs(mid[:, 2] - hi_z) < ON_CUT))
    mid, qx, qz, mine = mid[~fine], qx[~fine], qz[~fine], mine[~fine]
    under = highest_under(qx, qz, view, (FLOOR, WALLS, RIM_CAP, END))
    foot = np.full(len(mid), np.inf)
    for r in place.on(storey):
        x0, z0, x1, z1 = plan(r)
        d = np.hypot(np.maximum(np.maximum(x0 - mid[:, 0], mid[:, 0] - x1), 0), np.maximum(np.maximum(z0 - mid[:, 2], mid[:, 2] - z1), 0))
        foot = np.where(d < STEP_NEAR, np.minimum(foot, r.floor - mesh.SINK), foot)
    foot = np.where(np.isfinite(foot), foot, mid[:, 1])
    over = np.where(np.isfinite(under), mid[:, 1] - under, mid[:, 1] - foot)
    bad = np.where(np.isfinite(under), over > STEP_DROP, over > STEP_VOID)
    bad[bad] = ~at_carved(place, storey, mid[bad], mine[bad], view)
    return [(float(m[0]), float(m[2]), float(m[1]), round(float(o), 2)) for m, o in zip(mid[bad], over[bad])]


def at_carved(place, storey, mid, mine, view):
    """Whether each edge (its middle, its batch) is one of carved rock (bake/cave_shell/carved.py), whose top is cut through it, the two sharing
    no points: an edge of the top at a wall, within STEP_MEETS, or a wall's that goes on over the top's height."""
    from bake.cave_shell import carved, worn
    out = np.zeros(len(mid), bool)
    f = StoreyField(place, storey)
    if not len(mid) or not worn.on(f):
        return out
    some = np.flatnonzero(worn.shares_at(f, mid[:, 0], -mid[:, 2]) > carved.KEPT)
    for own, other, reach in ((RIM_CAP, WALLS, STEP_MEETS), (WALLS, HIGH, 2.0 / WELD)):
        at = some[mine[some] == own]
        if not len(at) or other not in view or not len(view[other][1]):
            continue
        v, t = view[other]
        low, high = mid[at].min(axis=0) - reach, mid[at].max(axis=0) + reach
        t = t[((v[t].max(axis=1) >= low) & (v[t].min(axis=1) <= high)).all(axis=1)]
        pts = surface_points(v, t)
        pts = pts[np.argsort(pts[:, 0], kind="stable")]
        for k in at:
            a, b = np.searchsorted(pts[:, 0], [mid[k, 0] - reach, mid[k, 0] + reach])
            out[k] = bool((np.linalg.norm(pts[a:b] - mid[k], axis=1) <= reach).any())
    return out


def stray_shards(view):
    """[(x, z, height)] of the floor triangles standing up out of the ground (the class stray_shard)."""
    if FLOOR not in view or not len(view[FLOOR][1]):
        return []
    v, t = view[FLOOR]
    p = v[t]
    rise = p[:, :, 1].max(1) - p[:, :, 1].min(1)
    bad = (rise > SHARD_RISE) & (face_up(v, t) < SHARD_UP)
    mid = p[bad].mean(axis=1)
    return [(float(m[0]), float(m[2]), float(m[1])) for m in mid]


def seam_gaps(rect, patch, main):
    """[(x, z, height, gap)] where a hidden way's patch's wall ends at its cut and the rock round it (`main`, the tiles outside the cut)
    stands more than SEAM_GAP off: the game lays the patch in, and the two do not meet."""
    v, t = welded(patch, WALL_SEEN)
    ends = band_ends(v, t)
    if not len(ends):
        return []
    ends = ends[~overlapped(v, t, ends)]
    x0, z0, x1, z1 = min(rect[0], rect[2]), min(rect[1], rect[3]), max(rect[0], rect[2]), max(rect[1], rect[3])
    mid = ends.mean(axis=1)
    edge = np.minimum.reduce([np.abs(mid[:, 0] - x0), np.abs(mid[:, 0] - x1), np.abs(mid[:, 2] - z0), np.abs(mid[:, 2] - z1)])
    at_cut = mid[edge < SEAM_NEAR]
    if not len(at_cut):
        return []
    wv, wt = welded(main, WALL_SEEN)
    wt = near_box(wv, wt, x0, z0, x1, z1, pad=3.0)
    if not len(wt):
        return [(float(m[0]), float(m[2]), float(m[1]), 99.0) for m in at_cut]
    pts = surface_points(wv, wt)
    out = []
    for m in at_cut:
        gap = float(np.min(np.linalg.norm(pts - m, axis=1)))
        if gap > SEAM_GAP:
            out.append((float(m[0]), float(m[2]), float(m[1]), round(gap, 2)))
    return out


def overlapped(v, t, ends):
    """Which ends of the wall band `v`, `t` another piece of it runs past, within SEAM_GAP: carved rock and the plain wall it goes on in share no
    points."""
    from bake.cave_shell.carved_mesh import pieces
    piece = pieces(len(v), t)
    out = np.zeros(len(ends), bool)
    at = {tuple(p): k for k, p in enumerate(v.tolist())}
    for k, (a, b) in enumerate(ends):
        mid, own = (a + b) / 2, piece[at[tuple(a.tolist())]]
        near = t[(np.abs(v[t].mean(axis=1) - mid).max(axis=1) < 4.0) & (piece[t[:, 0]] != own)]
        out[k] = len(near) > 0 and bool((np.linalg.norm(surface_points(v, near) - mid, axis=1) <= SEAM_GAP).any())
    return out


def nearest_room(rooms, x, z):
    best, far = None, 1e9
    for r in rooms:
        (cx, cy), (hx, hy) = r.centre, r.half
        d = np.hypot(max(abs(x - cx) - hx, 0.0), max(abs(-z - cy) - hy, 0.0))
        if d < far:
            best, far = r, d
    return best


def classify(place, storey, view, patches=(), lid=False, exits=None):
    """{class: {room id: what}} of one storey: `view` its tiles ({batch: (points, triangles)}), `patches` its hidden ways' patches
    [(key, rect, view)], shown as the game shows them with Discovery off (the tiles cut out under each). `lid`: also the slow class
    lid_hole; `exits` ({room: [(side, other)]}, the edge table's open level exits) for exit_uncut."""
    _boxes.clear()
    found = {c: {} for c in CLASSES}
    cuts = [rect for _, rect, _ in patches]
    main = keep(view, in_rects(cuts)) if cuts else view
    shown = dict(main)
    for _, _, patch in patches:          # the patches join the view: their floors, ceilings and walls stand where the tiles were cut
        for b, (v, t) in patch.items():
            if b in shown:
                ov, ot = shown[b]
                shown[b] = (np.vstack([ov, v]), np.vstack([ot, t + len(ov)]))
            else:
                shown[b] = (v, t)
    members = place.on(storey)
    for r in members:
        share, under, over = no_hollow(place, r, shown)
        if share < HOLLOW_LEAST:
            found["no_hollow"][r.id] = {"hollow": round(share, 2), "floor": round(under, 2), "ceiling": round(over, 2)}
    for k, n in in_built(place, storey, view).items():
        found["in_built"][k] = {"triangles": n}
    tested = found.setdefault("_ways", {})
    for room, other, kind, line, hidden, into in ways(place, storey):
        r = place.rooms[room]
        blocked = way_blocked(r, line, shown)
        row = tested.setdefault(into, [0, 0])
        row[0] += 1
        row[1] += int(blocked)
        if blocked:
            found["way_uncut"].setdefault(room, []).append({"to": other, "kind": kind, "hidden": hidden, "into": into})
    for k, n in cut_end_gaps(place, storey, shown).items():
        found["cut_end_gap"][k] = {"lines": n}
    for k, n in over_jambs(place, storey, shown).items():
        found["over_jamb"][k] = {"lines": n}
    found["water_tunnel"].update(water_tunnels(place, storey, shown))
    found["way_seam"].update(way_seams(place, storey, view))
    found["way_covered"].update(ways_covered(place, storey, view))
    found["frame_gap"].update(frame_gaps(place, storey, shown))
    found["way_out_rock"].update(ways_out_rock(place, storey, shown))
    if exits is not None:
        found["exit_uncut"].update(exits_uncut(place, storey, shown, exits))
    if lid:
        found["lid_hole"].update(lid_holes(place, storey, shown))
    ends = open_edges(place, storey, main, cuts)
    for x, h, z in [(e[0], e[1], e[2]) for e in ends]:
        r = nearest_room(members, x, z)
        if r is not None:
            row = found["open_edge"].setdefault(r.id, {"ends": 0, "seams": 0})
            row["ends"] += 1
    game = clip_out(view, cuts)            # as the game shows it: the tiles cut exactly under each patch, the patches laid in
    for _, _, patch in patches:
        for b, (v, t) in patch.items():
            ov, ot = game.get(b, (np.zeros((0, 3)), np.zeros((0, 3), np.int64)))
            game[b] = (np.vstack([ov, v]), np.vstack([ot, t + len(ov)]))
    for x, z, h, over in rim_steps(place, storey, game, cuts):
        r = nearest_room(members, x, z)
        if r is not None:
            row = found["rim_step"].setdefault(r.id, {"steps": 0, "worst": 0.0})
            row["steps"] += 1
            row["worst"] = max(row["worst"], over)
    for x, z, h in stray_shards(game):
        r = nearest_room(members, x, z)
        if r is not None:
            row = found["stray_shard"].setdefault(r.id, {"shards": 0})
            row["shards"] += 1
    found["rim_step"] = {k: w for k, w in found["rim_step"].items() if w["steps"] >= STEP_LEAST}
    for i, (key, rect, patch) in enumerate(patches):
        rest = dict(main)     # the rock round a patch: the cut tiles and the other patches (the far end of a way between two rooms meets the other's)
        for j, (_, _, other) in enumerate(patches):
            if j != i:
                for b, (v, t) in other.items():
                    ov, ot = rest.get(b, (np.zeros((0, 3)), np.zeros((0, 3), np.int64)))
                    rest[b] = (np.vstack([ov, v]), np.vstack([ot, t + len(ov)]))
        gaps = seam_gaps(rect, patch, rest)
        if gaps:
            room = key.split(":")[0]
            row = found["open_edge"].setdefault(room, {"ends": 0, "seams": 0})
            row["seams"] += len(gaps)
            row["worst_seam"] = max(g[3] for g in gaps)
    return found


# --- the census --------------------------------------------------------------------------------------------------------------------

def open_exits(table):
    """{room: [(side, other)]} of the edge table's open level exits out of each room (not closed, not up or down)."""
    out = {}
    for e in table["edges"]:
        if e.get("kind") == "closed" or e.get("passage") == "vertical":
            continue
        for s, o in (("a", "b"), ("b", "a")):
            if e.get(s) and e.get("exit_" + s) and e.get("dir_" + s) in R.STEP:
                out.setdefault(e[s], []).append((e["dir_" + s], e.get(o)))
    return out


def census(world, frames=None, say=None, lid=False):
    """{"frames": n, "rooms": n, "counts": {class: rooms}, "rows": [{class, frame, storey, room, name, what}]} of the shipped shell.
    `lid`: also the slow class lid_hole (its count is None without it)."""
    shell = ShellFile(os.path.join(world, "cave_shell.bin"))
    edges = os.path.join(world, "edges.json.gz")
    pilot = os.path.join(ROOT, "data", "cave_shell_pilot.json")
    table, _names = R.sources(edges, R.default_map())
    exits = open_exits(table)
    rows, rooms, tested = [], 0, {}
    for frame in (frames or sorted(shell.frames)):
        if frame not in shell.frames:
            continue
        place = R.load(frame, edges, None, pilot)
        for storey in place.storeys():
            if str(storey) not in shell.frames[frame].get("storeys", {}):
                continue
            view = shell.storey(frame, storey)
            found = classify(place, storey, view, shell.secrets(frame, storey), lid, exits)
            rooms += len(place.on(storey))
            for into, (n, bad) in found["_ways"].items():
                tested.setdefault(into, [0, 0])
                tested[into][0] += n
                tested[into][1] += bad
            for c in CLASSES:
                for k, what in sorted(found[c].items()):
                    r = place.rooms.get(k)
                    rows.append({"class": c, "frame": frame, "storey": storey, "room": k, "name": r.name if r else "", "what": what})
        if say:
            say(frame)
    counts = {c: len({(r["frame"], r["room"]) for r in rows if r["class"] == c}) for c in CLASSES}
    if not lid:
        counts["lid_hole"] = None
    ways_tested = {k: {"ways": n, "uncut": bad} for k, (n, bad) in sorted(tested.items())}
    return {"frames": len(frames or shell.frames), "rooms": rooms, "counts": counts, "ways": ways_tested, "rows": rows}


def bands(counts):
    """The report-only band lines of data/count_bands.json, one a class: never a failure."""
    from bake.shared import count_bands
    say = "cave shell %s: %d rooms"
    return [count_bands.check("cave_shell_no_hollow", counts["no_hollow"], say % ("no_hollow", counts["no_hollow"]))[1],
            count_bands.check("cave_shell_open_edge", counts["open_edge"], say % ("open_edge", counts["open_edge"]))[1],
            count_bands.check("cave_shell_in_built", counts["in_built"], say % ("in_built", counts["in_built"]))[1],
            count_bands.check("cave_shell_way_uncut", counts["way_uncut"], say % ("way_uncut", counts["way_uncut"]))[1],
            count_bands.check("cave_shell_cut_end_gap", counts["cut_end_gap"], say % ("cut_end_gap", counts["cut_end_gap"]))[1],
            count_bands.check("cave_shell_rim_step", counts["rim_step"], say % ("rim_step", counts["rim_step"]))[1],
            count_bands.check("cave_shell_stray_shard", counts["stray_shard"], say % ("stray_shard", counts["stray_shard"]))[1]] \
        + [count_bands.check("cave_shell_lid_hole", counts["lid_hole"], say % ("lid_hole", counts["lid_hole"]))[1]
           if counts["lid_hole"] is not None else "cave shell lid_hole: not run (--lid)",
           count_bands.check("cave_shell_exit_uncut", counts["exit_uncut"], say % ("exit_uncut", counts["exit_uncut"]))[1],
           count_bands.check("cave_shell_water_tunnel", counts["water_tunnel"], say % ("water_tunnel", counts["water_tunnel"]))[1],
           count_bands.check("cave_shell_over_jamb", counts["over_jamb"], say % ("over_jamb", counts["over_jamb"]))[1]] \
        + [say % (c, counts[c]) for c in ("way_seam", "way_covered", "frame_gap", "way_out_rock")]


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--world", default=os.path.join(ROOT, "data", "world"), help="the folder of cave_shell.bin and edges.json.gz")
    ap.add_argument("--frame", action="append", help="only this frame (repeatable)")
    ap.add_argument("--room", action="append", help="list only the rows of this room (repeatable); the counts stay the frames'")
    ap.add_argument("--lid", action="store_true", help="also the class lid_hole (slow: about 20 minutes map-wide)")
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)
    started = time.time()
    out = census(args.world, args.frame, lid=args.lid)
    out["seconds"] = round(time.time() - started, 1)
    shown = [r for r in out["rows"] if not args.room or r["room"] in args.room]
    if args.json:
        print(json.dumps(dict(out, rows=shown), indent=1))
        return 0
    print("cave shell census: %d frames, %d shell rooms, %.1f s" % (out["frames"], out["rooms"], out["seconds"]))
    print("  ways tested by what they lead into: " + ", ".join("%s %d (uncut %d)" % (k, v["ways"], v["uncut"]) for k, v in out["ways"].items()))
    for line in bands(out["counts"]) if not args.frame else ["%s: %s" % (c, "not run (--lid)" if out["counts"][c] is None else "%d rooms" % out["counts"][c]) for c in CLASSES]:
        print("  " + line)
    print("%-10s %-32s %7s %-8s %-28s %s" % ("class", "frame", "storey", "room", "name", "what"))
    for r in shown[:60] if not args.room else shown:
        print("%-10s %-32s %7d %-8s %-28s %s" % (r["class"], r["frame"][:32], r["storey"], r["room"], r["name"][:28], json.dumps(r["what"])))
    if len(shown) > 60 and not args.room:
        print("... %d rows more (--json for all)" % (len(shown) - 60))
    return 0


if __name__ == "__main__":
    sys.exit(main())
