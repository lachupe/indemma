"""The water under the side pieces (borders design T9, the user 2026-11-05: "we keep placing blocks on the way to and from the bridges"): no piece stands in water.

The water's sheet (water_sheet.bin, on height_fine's points) is read into Ground.sheet (side_pieces.ground_of); a piece stands in water where the sheet at
its middle is more than WATER_DEEP over the land. A piece the water holds moves to the dry land of its side's band (nudge_dry); one with no dry land
across the band is dropped (out_of_water); a ford's own stones and reeds stay. Where the water covers the whole band the side is closed by the water
(wet_spans: exempt from the gap rules T0, T8).

A local frame's flat ground (side_frames.flat_ground()) has no sheet: its `closed` marks, from the map's facts, the points of a water room (terrain
WATER, RAPIDS, UNDERWATER: WATER) and of a deathtrap (PIT: never drawn, MapLayout.deathtrap(), so a hole with no floor; the falls among them). in_water
holds both (FIX.418: the Ost-in-Edhil falls' boulders and bushes stood in the water and over the drop), so the land's rules apply in frames; and no
piece's footing reaches over a pit (side_pieces.stand(), over_pit()).

Every function takes a Ground (anything with `.at(X, Y)` and `.water_at(X, Y)`) and a Geo of side_pieces; nothing here imports side_pieces.
"""
from __future__ import annotations

import os
import zlib

import numpy as np

from bake.shared.grid import CELL_UNITS as CELL

WATER_DEEP = 0.05            # a piece stands in water where the water's sheet is this far over the land at its middle (T9)
WATER_OK_MESHES = ("reed",)   # reeds grow in the shallows; a ford's own stones (role ford) stand in the water by their job
HAND_WET_KINDS = ("rapids",)  # only a hand line (data/overlays/sides_hand.json) lays these: rocks across a river where the user asked for a barrier
                              # between two water rooms (MAPEDIT.745, 750, 1104); no rule of the bake picks them, T9 holds for every other piece
RAPIDS_OVER = 0.6             # a hand's river rock stands this far over the water's sheet
RAPIDS_WIDE = 1.4             # a river rock is at least this wide (units)
RAPIDS_LEAST = 1.8            # and this tall at the least (a frame has no sheet: its rocks stood 0.6 over the river bed, read as pebbles, MAPEDIT.750)
WATER, PIT = 1, 2            # Ground.closed's codes (a frame's): a water room's point, a deathtrap's (no floor); 0 the ground


def in_water(ground, X, Y):
    """Whether the land at the world points (X, Y) lies under the water's sheet by more than WATER_DEEP, or in a frame on a water room or over a
    pit (closed_at()); False where the ground has neither."""
    sheet = ground.water_at(X, Y) if hasattr(ground, "water_at") else np.full(np.shape(X), np.nan)
    wet = closed_at(ground, X, Y) != 0
    ok = np.isfinite(sheet)
    if ok.any():
        wet[ok] |= (sheet[ok] - ground.at(np.asarray(X)[ok], np.asarray(Y)[ok])) > WATER_DEEP      # B5: a side stood on its floor reads the water's depth over the land under it (water_at() of Scaled and Stood)
    return wet


def closed_at(ground, X, Y):
    """Ground.closed at the world points (X, Y), the nearest grid point's (as Ground.water_at()): WATER, PIT or 0; 0 where the ground has none (the
    land: its water is the sheet, its falls the land's own chasm) and outside the box. A side laid at a room's scale (side_small.Scaled) reads the
    real ground's marks where its points shrink onto (FEAT.210)."""
    if getattr(ground, "scaled_of", None) is not None:
        X, Y = ground.real(X, Y)
        ground = ground.scaled_of
    X = np.asarray(X, float)
    closed = getattr(ground, "closed", None)
    if closed is None:
        return np.zeros(X.shape, np.uint8)
    px = np.floor((X / CELL - (ground.west - 0.5)) * ground.per).astype(np.int64)
    py = np.floor(((ground.north + 0.5) - np.asarray(Y, float) / CELL) * ground.per).astype(np.int64)
    rows, cols = closed.shape
    inside = (px >= 0) & (px < cols) & (py >= 0) & (py < rows)
    return np.where(inside, closed[np.clip(py, 0, rows - 1), np.clip(px, 0, cols - 1)], 0).astype(np.uint8)


def over_pit(ground, X, Y):
    """Whether the world points (X, Y) lie over a pit of a frame (closed_at() PIT: an undrawn deathtrap, no floor to stand on)."""
    return closed_at(ground, X, Y) == PIT


def wets(ps):
    """The pieces `in_water` may not hold: not a ford's stones, not a reed, not a cave's wall (a kit module stands on its side's line as the room's
    own walls did, water or not: bake/side_pieces/side_kits.py), not a tree room's canopy (it hangs at the platform over whatever lies below)."""
    return [p.role != "ford" and p.mesh not in WATER_OK_MESHES and not p.role.startswith("kit_") and p.kind not in ("canopy",) + HAND_WET_KINDS for p in ps]


def over_water(ps, ground):
    """A hand's river rocks (HAND_WET_KINDS) stand at least RAPIDS_LEAST tall and RAPIDS_OVER over the water's sheet, read from the ground under
    their middle: set BEFORE they are stood (nudge_dry()), so side_pieces.stand() buries their foot for that height (T1, the s1122g verify).
    On a small room's side laid in room units (side_small.Scaled, scale `s`) both are in room units, so the rock shrunk back stands as tall in
    the world (99326 east at 0.71: its rocks stood 1.0-1.7 over a bed under water, MAPEDIT.1104 "still open water")."""
    s = float(getattr(ground, "s", 1.0) or 1.0)
    real = getattr(ground, "scaled_of", None) if s != 1.0 else None
    for p in ps:
        if p.kind not in HAND_WET_KINDS:
            continue
        p.h = max(p.h, RAPIDS_LEAST / s)
        if p.wr < RAPIDS_WIDE / 2.0 / s:      # no thin spire: a rock as wide as a body (5443: 0.6-0.7 wide rocks stood apart in the water)
            k = RAPIDS_WIDE / 2.0 / s / p.wr
            p.wr, p.ar, p.r = p.wr * k, p.ar * k, p.r * k
        here = np.array([p.x]), np.array([p.y])
        sheet_of = real if real is not None and hasattr(real, "water_at") else ground if hasattr(ground, "water_at") else None
        if sheet_of is None:
            continue
        at = ground.real(*here) if real is not None else here
        sheet = float(np.asarray(sheet_of.water_at(*at))[0])
        if np.isfinite(sheet):
            bed = float(np.asarray(sheet_of.at(*at))[0])
            p.h = max(p.h, (sheet - bed + RAPIDS_OVER) / s)
    return ps


def out_of_water(ps, ground):
    """T9: no piece stands in water (the way a bridge's banks and the shores read from the water). Returns (kept, dropped); a ford's stones and reeds stay."""
    if not ps:
        return ps, 0
    wet = in_water(ground, np.array([p.x for p in ps]), np.array([p.y for p in ps])) & np.array(wets(ps), bool)
    return [p for p, w in zip(ps, wet) if not w], int(wet.sum())




def wet_spans(g, ground):
    """The spans of the side's line where the water covers every place a piece could stand across the band (the band less 0.3 each edge), or a
    frame's pit lies across it (a deathtrap's drop: the step off is the deathtrap, no walker passes the rim): the water or the drop closes there,
    no piece need stand (T0, T8)."""
    us = np.arange(0.25, g.L, 0.5)
    vs = np.arange(g.lo + 0.3, g.hi - 0.3 + 0.01, 0.25)
    if not len(vs):
        return []
    U, V = np.meshgrid(us, vs, indexing="ij")
    X, Y = g.xy(U, V)
    wet = in_water(ground, X.ravel(), Y.ravel()).reshape(U.shape).all(axis=1) | over_pit(ground, X.ravel(), Y.ravel()).reshape(U.shape).any(axis=1)
    wet = wet | np.concatenate([[False], wet[:-1]]) | np.concatenate([wet[1:], [False]])           # the water's edge is soft: half a unit more each way
    return [(float(u - 0.25), float(u + 0.25)) for u, b in zip(us, wet) if b]


def dry_v(g, ground, u, v):
    """v if the land at (u, v) is dry, else the nearest dry v across the band (v itself when the whole band is wet)."""
    vs = np.arange(g.lo + 0.3, g.hi - 0.3 + 0.01, 0.25)
    if not len(vs):
        return v
    X, Y = g.xy(u, vs)
    dry = ~in_water(ground, X, Y)
    if not dry.any() or not in_water(ground, *[np.array([a]) for a in g.xy(u, v)])[0]:
        return v
    return float(vs[dry][np.argmin(np.abs(vs[dry] - v))])


def nudge_dry(g, ps, ground, counts=None):
    """Moves each piece the water holds to the nearest dry place across its side's band (a piece stands on the land the side's band has; only a band
    wholly under water leaves none, and out_of_water drops those)."""
    if not ps:
        return ps
    over_water(ps, ground)      # a hand's river rocks: their height before they are stood
    wet = in_water(ground, np.array([p.x for p in ps]), np.array([p.y for p in ps])) & np.array(wets(ps), bool)
    for p, w in zip(ps, wet):
        if w and p.role not in ("frame", "lintel", "mouth"):
            p.v = dry_v(g, ground, p.u, p.v)
            p.x, p.y = g.xy(p.u, p.v)
            if counts is not None:
                counts["moved_out_of_water"] += 1
    return ps




def sheet_of(path, world, shape):
    """The water's sheet over height_fine's points (float16, NaN where no water: a dry point beside the water, reach < 0, counts as none), from
    water_sheet.bin; None when the folder has none."""
    ws = (world.get("surface") or {}).get("water_sheet")
    if not ws or not os.path.exists(path):
        return None
    from bake.water import water_verdict
    with open(path, "rb") as handle:
        raw = zlib.decompress(handle.read())
    runs, heights = water_verdict.decode_sheet(raw, int(ws["runs_count"]), int(ws["points"]))
    sheet = np.full(shape, np.nan, np.float16)
    at = 0
    for row, first, length, reach in runs.tolist():
        if reach > 0:
            sheet[row, first:first + length] = heights[at:at + length]
        at += length
    return sheet


def wholly_wet(g, ground):
    """Whether the water covers side `g`'s whole line (side_water.wet_spans()): the water closes it, no piece need stand (`held: water`)."""
    return sum(hi - lo for lo, hi in wet_spans(g, ground)) >= g.L - 0.5
