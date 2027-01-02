#!/usr/bin/env python3
"""The rooms' strong word cliffs made real (FEAT.71 step 1, the other half): a CUT face along a wandering line on a room's side whose
words state a cliff or a wall of rock with a height, run by tools/planes_faces_stage.py after the tiles and the massifs.

The stage's side strips (planes_faces.py, SIDE_FACTS) only pull the land beyond a side toward the fact's height; the later tiles'
blending, the joins and the membrane round the strips smear them (8303 Road through the Lower Pass: "a rather high cliff towers above
you", 10 units, met on its tile, 3 on the final land). Here, after every tile is written, the land beyond each such side is laid at
the fact's height and the step between the room's floor and it is a cut (cuts.bin, as tools/massifs.py writes it): the client draws a
vertical rock face there.

A side qualifies (candidates()):
  - its fact (tools/side_facts.py) is of a wall kind (KINDS: cliff, wall, rock wall, precipice, escarpment) of HEIGHT_LEAST or more,
    from the hand or the stored readings (a `rises` row names no wall);
  - no walked exit crosses it (side_facts.py leaves those out); a room across with no exit to it is allowed (the stage leaves those
    sides to the floors' order): where its floor stands over the top the step between the two becomes the cut, where it does not the
    side is skipped below; of two rooms stating one wall from both sides (a rise and the other's drop) the lower room's rise is cut;
  - its room is in no massif (tools/massifs.py lays those);
  - or it is a cleft's or a cliff's rim beside a walk the feature catalogue marks `cut_rim` (tools/land_features.py; FEAT.91 package
    9: the rims once drawn as strips only), its walks kept as solved;
  - PF_WORD_CLIFFS=off leaves them all out.
Laid (lay()):
  - the foot line just inside the room's cell edge (FOOT_IN), wandering along the side as the natural face line (bake/land/face_line.py: the
    one line the room across and the side round the corner read too);
  - beyond it the land is the room's floor at the side plus the fact's height (up) or minus it (down), held for DEPTH units, then
    falling back toward the land at BACK a unit over BACK_REACH (no wall with a straight back); the height eases off past the side's
    ends (END) so the wall's ends slope away;
  - never over another room's stand area (the cone: CONE a unit off it, as the strips' and the massifs'), never over water or a
    walk (kept as solved, eased over EASE points). A walk or water beyond skips the side, except a hand's wall (a set_in, a hand
    ledge, a hand face line of sides_hand.json): it stands, its walks kept, and a blade it would leave goes to its higher side;
    a room standing beyond within the held depth that is not over the top (under the foot) cancels the side (the layout puts something else there), unless the gap between the foot line and its stand area is FIN_GAP
    or more: the wall is then a FIN (FEAT.91 package 9), rising at the side, held for the gap less FIN_KEEP, falling back toward the
    room beyond at ROCK_FALL a unit (bake/mountain/field.py's rock masses'), its top broken by the crags; and where every room beyond
    an up wall stands TURN_LEAST or more under its foot the wall is laid as the step down to them, a drop behind a cut (MAPEDIT.107,
    15248 Crevice in the Pass);
  - never in the cell of a deck up a tree (st.decks, bake/land/aloft_deck.py deck_cells()): the land under it is the land round it, so a side
    with such a cell in its held strip is skipped, a hand's too, and one beside it eases into the cell as into a walk; the same for a
    settlement's own cell (st.settled, bake/planes/settled_ground.py);
  - a cut on every edge the foot line crosses where the land steps CUT_LEAST or more, crossing at the line's own place.
Writes height_fine.bin, cuts.bin, rock.bin and heights.json (C on a side cut over most of its length) in place, and word_cliffs.json
(the sides, cut or skipped and why) into the bake's reports (report_path())."""
import collections
import json
import math
import os

import numpy as np

from bake.inputs.spaces import cells_mask
from bake.land import aloft_deck
from bake.planes import blade_census, massifs as ms
from bake.planes.walked_surface import surface_of, water_surface  # noqa: E402
from bake.shared.land_samples import load_fine  # noqa: E402
from bake.shared import exit_rule, land_mask  # noqa: E402
from bake.shared.grid import FINE, UNIT, east_cells, north_cells  # noqa: E402,F401
from bake.shared.common import env  # noqa: E402
from bake.side_plan import side_facts as words_facts, side_record
from bake.shared import land_codecs  # noqa: E402

KINDS = words_facts.WALL_KINDS
SOURCES = ("hand", "reading")
HEIGHT_LEAST = 6.0          # units: a fact this high or more is cut (the strips carry the lower ones)
FOOT_IN = 0.5               # units inside the room's cell edge where the foot line stands on average
DEPTH = (8.0, 16.0)         # units past the foot held at the fact's height: 6 + the height, within these
BACK = 0.75                 # units a unit the land behind the held depth falls back toward the land (rises, behind a drop)
BACK_REACH = 12.0           # units behind the held depth over which the laid land eases into the land (24 at 0.5 a unit lifted the
                            # land under walks two cells off a 16-unit wall: grid_walked_cliffs 166 -> 170)
END = 0.3                   # the share of the side past each end over which the height eases to nothing ...
END_SLOPE = 1.6             # ... and at least this many units a unit of height (steeper ends, where the line steps a row, read as blades)
ACROSS_SHARE = 0.5          # a room across the side (no exit) standing this share of the height over the top (under the foot) takes the
                            # cut between the two (tools/room_planes.py orders an agreed wall's floors 0.75 of it apart, centre to centre)
LOOK = 10.0                 # units past the held depth within which a room not over the top (under the foot) cancels the side
CONE = 1.5                  # units a unit: the most the laid land rises over (falls under) another room's stand area
CONE_REACH = 16             # points off another room's stand area within which the cone holds
CUT_LEAST = 1.5             # units: a step this high or more across the foot line is a cut (ms.CUT_LEAST)
TURN_LEAST = 3.0            # units: an up wall whose rooms beyond all stand this much or more under its foot is laid as the step down
                            # to them (lay_on(), MAPEDIT.107); a smaller step stays the floors' slope
EASE = 4                    # points over which walks and water ease into the laid land (2 left fins either side of a walk)
WALK_SHARE = 0.02           # the share of the held strip's middle a walk or water may take; more, and the side is skipped (a road
                            # running beyond the wall would be notched into fins)
CUT_SIDE_SHARE = 0.5        # the share of the side's middle edges cut for its letter to become C
BLADE_DROP, BLADE_WIDTH = blade_census.BLADE_DROP, 2
GRID_KEEP = 1.5             # points either side of the straight line between two walked rooms' middles kept (shape_checks'
                            # grid_walked_cliffs walks it, not the walk's tube)
FIN_GAP = 6.0               # units between the foot line and a room's stand area beyond, at the least, for a wall to stand as a fin
FIN_KEEP = 4.0              # units a fin's held top stops short of the room beyond's stand area
ROCK_FALL = 2.0             # units a unit a fin falls back toward the room beyond (bake/mountain/field.py ROCK_FALL)
FIN_CRAG = 1.5              # units of the crags' noise on a fin's held top (no level crest)


class Side(ms.State):
    def values(self):
        """What the side holds, for a key: its window's room names as one text, since the bytes of an array of objects are addresses."""
        return {name: "\n".join(value.ravel()) if isinstance(value, np.ndarray) and value.dtype.hasobject else value
                for name, value in vars(self).items()}


def strong(f):
    if f.get("cut_rim"):
        # a rim beside a walk the feature catalogue asks to be cut (tools/land_features.py), sure and high enough
        return float(f.get("height", 0)) >= HEIGHT_LEAST and f.get("way") == "up" and f.get("trust", "sure") == "sure"
    return (f.get("kind") in KINDS and float(f.get("height", 0)) >= HEIGHT_LEAST and not f.get("walked")
            and str(f.get("source", "")).split("/")[0] in SOURCES and f.get("way") in ("up", "down"))


def fin_lift(o, hgt, depth, gap):
    """A wall's height over the floor at `o` units past its foot line (0 before it), as laid: held at `hgt` for `depth`, then falling
    back at BACK a unit; with a room's stand area `gap` units past the foot (a fin: gap >= FIN_GAP, else None for none), held for
    the gap less FIN_KEEP at most and falling back at ROCK_FALL. Pure."""
    o = np.asarray(o, dtype=np.float64)
    if gap is None:
        return np.maximum(hgt - BACK * np.maximum(o - depth, 0.0), 0.0)
    held = max(min(depth, gap - FIN_KEEP), 0.0)
    return np.maximum(hgt - ROCK_FALL * np.maximum(o - held, 0.0), 0.0)


def candidates(side_facts, inputs, box, massif_rooms=(), settled=()):
    """A window per strong side (global fine points: the side's cells and the land beyond it), the arrays the tiles fill (as
    massifs.prepare(); massifs.stash() fills them). `settled`: the settlements' own cells (settled_ground.cells())."""
    if env("PF_WORD_CLIFFS", "on") == "off":
        return []
    rect_of = {str(s["id"]): tuple(s["rect"]) for s in inputs["specs"]}
    by_cell = collections.defaultdict(list)
    for rid_, r_ in rect_of.items():
        by_cell[(int(math.floor(r_[0] + r_[2] / 2)), int(math.floor(r_[1] + r_[3] / 2)))].append(rid_)
    step = {"n": (0, 1), "s": (0, -1), "e": (1, 0), "w": (-1, 0)}
    out = []
    for rid in sorted(side_facts, key=lambda r: int(r) if str(r).isdigit() else 0):
        if rid in massif_rooms or rid not in rect_of:
            continue
        for L, f in sorted(side_facts[rid].items()):
            if not strong(f):
                continue
            # the room across the side states the same wall from its own side (its drop, our rise): the lower room's rise is cut
            if f["way"] == "down":
                r_ = rect_of[rid]
                c_ = (int(math.floor(r_[0] + r_[2] / 2)) + step[L][0], int(math.floor(r_[1] + r_[3] / 2)) + step[L][1])
                if any(strong(side_facts.get(o, {}).get(ms.OPP[L], {})) and side_facts[o][ms.OPP[L]]["way"] == "up"
                       and ms.shared_side(r_, rect_of[o]) == L for o in by_cell.get(c_, ())):
                    continue
            x0, y0, w, h = rect_of[rid]
            hgt = float(f["height"])
            reach = (held_of(f) + BACK_REACH + LOOK + 4.0) / 16.0
            pad = max(END * (w if L in "ns" else h), END_SLOPE * hgt / 16.0, 0.25) + 0.1
            if L == "n":
                cx0, cx1, cy0, cy1 = x0 - pad, x0 + w + pad, y0 + h - 0.45, y0 + h + reach
            elif L == "s":
                cx0, cx1, cy0, cy1 = x0 - pad, x0 + w + pad, y0 - reach, y0 + 0.45
            elif L == "e":
                cx0, cx1, cy0, cy1 = x0 + w - 0.45, x0 + w + reach, y0 - pad, y0 + h + pad
            else:
                cx0, cx1, cy0, cy1 = x0 - reach, x0 + 0.45, y0 - pad, y0 + h + pad
            i0 = int(math.floor((cx0 - box["west"] + 0.5) * FINE))
            i1 = int(math.ceil((cx1 - box["west"] + 0.5) * FINE))
            j0 = int(math.floor((box["north"] + 0.5 - cy1) * FINE))
            j1 = int(math.ceil((box["north"] + 0.5 - cy0) * FINE))
            st = Side()
            st.rid, st.side, st.fact, st.box = rid, L, f, box
            st.win = (j0, j1, i0, i1)
            shape = (j1 - j0, i1 - i0)
            st.owner = np.full(shape, "", object)
            st.keep = np.zeros(shape, bool)
            st.decks = np.zeros(shape, bool)
            jj, ii = np.mgrid[j0:j1, i0:i1]
            st.settled = cells_mask(settled, east_cells(box, ii), north_cells(box, jj), np.full(shape, -1))
            st.door = np.zeros(shape, bool)        # the portals' door openings (in keep; not a walk for WALK_SHARE)
            st.seen = np.zeros(shape, bool)
            st.planes, st.info = {}, {}
            out.append(st)
    return out


def blade_mask(f, drop=BLADE_DROP, width=BLADE_WIDTH):
    """The points of thin strips, as shape_checks.blade_points() finds them (along a row or a column the land within `width` points
    falls more than `drop` on both sides), as a mask of the window."""
    rows, columns = f.shape
    m = width
    out = np.zeros(f.shape, bool)
    if rows <= 2 * m or columns <= 2 * m:
        return out
    c = f[m:rows - m, m:columns - m]
    best = np.zeros(c.shape)
    for dy, dx in ((0, 1), (1, 0)):
        left = np.full(c.shape, np.inf)
        right = np.full(c.shape, np.inf)
        for k in range(1, width + 1):
            left = np.minimum(left, f[m - k * dy:rows - m - k * dy, m - k * dx:columns - m - k * dx])
            right = np.minimum(right, f[m + k * dy:rows - m + k * dy, m + k * dx:columns - m + k * dx])
        best = np.maximum(best, np.minimum(c - left, c - right))
    out[m:rows - m, m:columns - m] = best > drop
    return out


def grid_lines(info, ex, ny):
    """The points within GRID_KEEP of the straight line between the middles of two rooms joined by a walked compass exit."""
    out = np.zeros(ex.shape, bool)
    # a line whose box, GRID_KEEP and a hair round it, misses the window's adds no point (BAKE.10: the same mask, fewer passes)
    reach = GRID_KEEP / FINE + 1e-6
    x_lo, x_hi, y_lo, y_hi = float(ex.min()) - reach, float(ex.max()) + reach, float(ny.min()) - reach, float(ny.max()) + reach
    for a, ra in info.items():
        for d, ts, fl in ra.get("exits", []):
            if d not in ms.COMPASS or not exit_rule.is_exit(fl):
                continue
            for b in ts:
                rb = info.get(b)
                if rb is None:
                    continue
                ax, ay, bx, by = ra["cx"], ra["cy"], rb["cx"], rb["cy"]
                vx, vy = bx - ax, by - ay
                n2 = vx * vx + vy * vy
                if n2 == 0:
                    continue
                if max(ax, bx) < x_lo or min(ax, bx) > x_hi or max(ay, by) < y_lo or min(ay, by) > y_hi:
                    continue
                t = np.clip(((ex - ax) * vx + (ny - ay) * vy) / n2, 0.0, 1.0)
                out |= np.hypot(ex - ax - t * vx, ny - ay - t * vy) * FINE <= GRID_KEEP
    return out


def _corridor_boxes(corridors):
    """(min x, max x, min y, max y, has points) of every corridor's centre line, as arrays, made once per corridors list (bake-speed 4c:
    corridor_lines() tested every corridor of the map in Python for each of ~1400 windows, 44 M max() calls a stage)."""
    n = len(corridors)
    boxes = [np.zeros(n) for _ in range(4)] + [np.zeros(n, bool)]
    for k, row in enumerate(corridors):
        flat = row[8]
        xs, ys = flat[0::3], flat[1::3]
        if xs:
            boxes[0][k], boxes[1][k], boxes[2][k], boxes[3][k], boxes[4][k] = min(xs), max(xs), min(ys), max(ys), True
    return boxes


def corridor_lines(corridors, win, box, bounds=None):
    """The points of the window within GRID_KEEP (or the corridor's half width and a point) of the world's corridors' centre lines
    (corridors.bin: shape_checks' grid_walked_cliffs walks them)."""
    j0, j1, i0, i1 = win
    jj, ii = np.mgrid[j0:j1, i0:i1]
    ex = east_cells(box, ii)
    ny = north_cells(box, jj)
    x_lo, x_hi, y_lo, y_hi = ex.min() - 1, ex.max() + 1, ny.min() - 1, ny.max() + 1
    out = np.zeros(ex.shape, bool)
    lo_x, hi_x, lo_y, hi_y, have = bounds if bounds is not None else _corridor_boxes(corridors)
    meets = have & ~((hi_x < x_lo) | (lo_x > x_hi) | (hi_y < y_lo) | (lo_y > y_hi))
    for k in np.flatnonzero(meets):         # the corridors whose box meets the window, in their order (the loop's own test, made once)
        row = corridors[k]
        width, flat = row[2], row[8]
        xs, ys = flat[0::3], flat[1::3]
        reach = max(GRID_KEEP, float(width) / 2.0 / UNIT + 1.0) / FINE
        # a segment whose box, the reach and a hair round it, misses the window's adds no point (BAKE.10: the same mask, fewer passes)
        far = reach + 1e-6
        wx0, wx1, wy0, wy1 = x_lo + 1 - far, x_hi - 1 + far, y_lo + 1 - far, y_hi - 1 + far
        for (ax, ay), (bx, by) in zip(zip(xs[:-1], ys[:-1]), zip(xs[1:], ys[1:])):
            if max(ax, bx) < wx0 or min(ax, bx) > wx1 or max(ay, by) < wy0 or min(ay, by) > wy1:
                continue
            vx, vy = bx - ax, by - ay
            n2 = vx * vx + vy * vy
            t = np.clip(((ex - ax) * vx + (ny - ay) * vy) / n2, 0.0, 1.0) if n2 > 0 else 0.0
            out |= np.hypot(ex - ax - t * vx, ny - ay - t * vy) <= reach
    return out


def depth_of(hgt):
    return float(np.clip(6.0 + hgt, *DEPTH))


def held_of(f):
    """How far past the foot line a fact's wall holds its height: its own `held` where the hand says (a ledge's open side falling away
    several cells, tools/side_facts.py ledge_facts(); FEAT.91 package 9), else depth_of() its height."""
    return float(f["held"]) if f.get("held") else depth_of(float(f["height"]))


def lay(st, h):
    """One side on its window of the land `h` (float32): the new land, the cut bits (as massifs.lay()), and a report row. The foot on the
    natural face line, its bays shallowed (face_line.SHARES) where the whole line would stand a bay's tip as a blade."""
    for share in ms.face_line.SHARES:
        new, bits, row = lay_on(st, h, share)
        if new is not None or "blade" not in row.get("skipped", ""):
            break
    if new is not None and share < 1.0:
        row["line_share"] = share
    return new, bits, row


def lay_on(st, h, share):
    """lay() with the foot line at `share` of the natural face line."""
    rid, L, f = st.rid, st.side, st.fact
    row = {"room": rid, "side": L, "way": f["way"], "height": float(f["height"]), "kind": f.get("kind"), "source": f.get("source"),
           "quote": str(f.get("quote", ""))[:120]}
    if rid not in st.planes or rid not in st.info:
        row["skipped"] = "the room was not solved"
        return None, None, row
    info = st.info
    r = info[rid]
    across = sorted(oid for oid, o in info.items() if oid != rid and o.get("kind") != "bridge" and ms.shared_side(r["rect"], o["rect"]) == L)
    if across:
        row["across"] = across
        # a side between two rooms joined by up or down is the steps' (FEAT.74, tools/massifs.py): their cut, not ours
        for oid in across:
            for x, y in ((rid, oid), (oid, rid)):
                if any(d in ("up", "down") and y in ts for d, ts, _fl in info.get(x, {}).get("exits", [])):
                    row["skipped"] = "an up/down step's side: %s" % oid
                    return None, None, row
    box = st.box
    j0, j1, i0, i1 = st.win
    H, W = h.shape
    hd = h.astype(np.float64)
    jj, ii = np.mgrid[j0:j1, i0:i1]
    ex = east_cells(box, ii)
    ny = north_cells(box, jj)
    x0, y0, w, hh = r["rect"]
    if L in "ns":
        along = (ex - x0) / w
        out = ((y0 - ny) if L == "s" else (ny - (y0 + hh))) * 16.0
        run = w * 16.0
    else:
        along = (ny - y0) / hh
        out = ((x0 - ex) if L == "w" else (ex - (x0 + w))) * 16.0
        run = hh * 16.0
    o = out + FOOT_IN - ms.face_line.toward(ex * 16.0, ny * 16.0, L, share)   # 0 on the foot line (the natural face line), > 0 beyond it
    f0, gx, gy = st.planes[rid]
    # the floor at the side: the room's plane where the side is, clamped to the rect
    if L in "ns":
        px, py = np.clip(ex, x0, x0 + w), np.full_like(ex, y0 if L == "s" else y0 + hh)
    else:
        px, py = np.full_like(ex, x0 if L == "w" else x0 + w), np.clip(ny, y0, y0 + hh)
    base = f0 + gx * (px - r["cx"]) * 16.0 + gy * (py - r["cy"]) * 16.0
    hgt = float(f["height"])
    up = f["way"] == "up"
    depth = held_of(f)
    e_ = max(END * run, END_SLOPE * hgt, 4.0) / run
    taper = ms.smoothstep(-e_, 0.0, along) * (1.0 - ms.smoothstep(1.0, 1.0 + e_, along))
    lift = fin_lift(o, hgt, depth, None) * taper
    target = np.maximum(hd, base + lift) if up else np.minimum(hd, base - lift)
    stand = st.owner != ""
    own = st.owner == rid
    # the probe (as planes_faces.py's): the land a few units past the foot line, and the floor's strip just inside the side, in world
    # points; measured again on the final land (shape_checks.side_facts_final())
    pj, pi = np.nonzero((o >= 3.0) & (o <= 6.0) & (along >= 0.2) & (along <= 0.8))
    ij, ii_ = np.nonzero((o >= -6.0) & (o <= -2.5) & (along >= 0.2) & (along <= 0.8))
    row["_probe"] = [int(v) for v in np.stack([pj + j0, pi + i0], 1).ravel()]
    row["_inner"] = [int(v) for v in np.stack([ij + j0, ii_ + i0], 1).ravel()]
    # a room beyond within the held depth (and LOOK past it) not over the top (under the foot): the side is the layout's, not a wall's
    beyond = (along >= 0.15) & (along <= 0.85) & (o >= 0.0) & (o <= depth + LOOK) & stand & ~own
    mid = float(np.median(base[(along >= 0.2) & (along <= 0.8)]))
    # A wall the words raise on a side whose rooms beyond all stand lower (the floors' order put the room across under the foot:
    # 15248 Crevice in the Pass, "The walls, east and west, are jagged and are too treacherous to climb", over 15167 west, 7 units
    # down; MAPEDIT.107): no wall can rise there without burying that room's slope, and skipping the side left a walkable 45-degree
    # bank between the two. The words' wall is the step down to them instead: the side is laid as a drop of that step, a sheer face
    # on the foot line, unclimbable from either room (TURN_LEAST or more; a smaller step stays the floors' slope).
    if up:
        lows = {}
        for oid in set(st.owner[beyond].tolist()):
            lows[oid] = float(np.median(hd[st.owner == oid]))
        if lows and all(v <= mid - TURN_LEAST for v in lows.values()):
            hgt = mid - max(lows.values())
            up = False
            row["turned"] = {"down_to": sorted(lows), "step": round(hgt, 2)}
            depth = depth_of(hgt)
            e_ = max(END * run, END_SLOPE * hgt, 4.0) / run
            taper = ms.smoothstep(-e_, 0.0, along) * (1.0 - ms.smoothstep(1.0, 1.0 + e_, along))
            back = np.maximum(o - depth, 0.0)
            lift = np.maximum(hgt - BACK * back, 0.0) * taper
            target = np.minimum(hd, base - lift)
            beyond = (along >= 0.15) & (along <= 0.85) & (o >= 0.0) & (o <= depth + LOOK) & stand & ~own
    # the rooms across (sharing the side) standing over the top (under the foot) by ACROSS_SHARE of the height: the floors' order
    # (tools/room_planes.py, an agreed wall) put them there, the cut goes between, and what stands behind them is theirs
    over = {}
    for oid in across:
        mo = st.owner == oid
        if not mo.any():
            continue
        f_o = float(np.median(hd[mo]))
        if (f_o >= mid + ACROSS_SHARE * hgt) if up else (f_o <= mid - ACROSS_SHARE * hgt):
            over[oid] = (f_o, float(o[mo & (along >= 0.15) & (along <= 0.85)].min()) if (mo & (along >= 0.15) & (along <= 0.85)).any() else 0.0)
    near_end = min((v[1] for v in over.values()), default=None)       # the strip between the foot line and the room across
    if near_end is not None:
        beyond &= o < near_end
        row["over_the_top"] = sorted(over)
        # the land laid beyond reaches the room across's floor, no higher (lower): no bank over it beside its stand area
        cap = min(v[0] for v in over.values()) if up else max(v[0] for v in over.values())
        target = np.maximum(hd, np.minimum(base + lift, cap)) if up else np.minimum(hd, np.maximum(base - lift, cap))
    there = []
    for oid in sorted(set(st.owner[beyond].tolist())):
        if oid in over:
            continue
        f_o = float(np.median(hd[st.owner == oid]))
        if (f_o < mid + 0.7 * hgt) if up else (f_o > mid - 0.7 * hgt):
            there.append(oid)
    fin_gap = None
    if there:
        # a room beyond not over the top: with room for it (FIN_GAP between the foot line and its stand area) the wall is a fin, held
        # short of it and falling back toward it (the cone keeps its stand area); else the side is the layout's
        theirs = beyond & np.isin(st.owner, there)
        gap = float(o[theirs].min()) if theirs.any() else 0.0
        if not up or gap < FIN_GAP:
            row["skipped"] = "a room stands beyond: %s" % ",".join(there)
            row["fin_gap"] = round(gap, 1)
            return None, None, row
        row["fin"] = {"beyond": there, "gap": round(gap, 1)}
        fin_gap = gap
        from bake.mountain.field import crags          # the one source of broken rock (x east, z south)
        crag = FIN_CRAG * crags(ex * 16.0, -ny * 16.0)
        lift = (fin_lift(o, hgt, depth, gap) + crag * (o >= 0.0)) * taper
        target = np.maximum(hd, base + lift)
    st.keep = st.keep | grid_lines(info, ex, ny)
    held = (along >= 0.2) & (along <= 0.8) & (o >= 0.0) & (o <= depth)
    if near_end is not None:
        held &= (o < near_end) & ~stand          # the room across's own walks are its land, not the wall's
    if fin_gap is not None:
        held &= o < fin_gap - FIN_KEEP           # a fin's held top, short of the room beyond (whose walks are its own)
    if held.any() and float(st.decks[held].mean()) > WALK_SHARE:
        row["skipped"] = "a deck up a tree beyond"
        return None, None, row
    if held.any() and float(st.settled[held].mean()) > WALK_SHARE:
        row["skipped"] = "a settlement's own ground beyond"
        return None, None, row
    st.keep = st.keep | st.decks | st.settled
    walks = st.keep & ~st.door
    hand_wall = str(st.fact.get("basis", "")).startswith(("set_in", "ledge", "sides_hand"))
    if held.any() and float(walks[held].mean()) > WALK_SHARE and not hand_wall:
        row["skipped"] = "a walk or water beyond"
        row["walk_share"] = round(float(walks[held].mean()), 2)
        return None, None, row
    # the cone off every other room's stand area
    for oid in sorted({x for x in set(st.owner[stand].tolist()) if x != rid}):
        mo = st.owner == oid
        f_o = float(np.median(hd[mo]))
        d_o = ms.dist_points(mo, CONE_REACH + 1) * UNIT
        near = d_o < CONE_REACH * UNIT
        if up:
            target = np.where(near, np.minimum(target, np.maximum(f_o + CONE * d_o, hd)), target)
        else:
            target = np.where(near, np.maximum(target, np.minimum(f_o - CONE * d_o, hd)), target)
    wgt = ms.smoothstep(0.0, float(EASE), ms.dist_points(st.keep | ~st.seen, EASE + 1))
    wgt = np.where(stand, 0.0, wgt)
    wgt = wgt * (1.0 - ms.smoothstep(depth + BACK_REACH - 6.0, depth + BACK_REACH, o))
    wgt = np.where((o >= 0.0) & (along >= -e_) & (along <= 1.0 + e_), wgt, 0.0)
    new = hd * (1.0 - wgt) + target * wgt
    blades = int((blade_mask(new) & ~blade_mask(hd)).sum())
    if blades and hand_wall:
        from bake.surface.surface_blades import unblade
        new = unblade(new, st.keep | stand, BLADE_DROP, BLADE_WIDTH).astype(new.dtype)
        blades = int((blade_mask(new) & ~blade_mask(hd)).sum())
    if blades:
        row["skipped"] = "it would make a blade"
        row["blade_points"] = blades
        return None, None, row
    # the cuts: every edge the foot line crosses, the step CUT_LEAST or more, neither point kept
    bits = np.zeros((H, W), np.uint8)
    edges, middle_edges, middle_cut = 0, 0, 0
    for (da, db, bit, shift) in ((0, 1, 1, 2), (1, 0, 2, 5)):
        op, oq = o[:H - da, :W - db], o[da:, db:]
        cross = (op >= 0.0) != (oq >= 0.0)
        am = 0.5 * (along[:H - da, :W - db] + along[da:, db:])
        mid = cross & (am >= 0.2) & (am <= 0.8)
        middle_edges += int(mid.sum())
        cand = cross & ~(st.keep[:H - da, :W - db] | st.keep[da:, db:]) & st.seen[:H - da, :W - db] & st.seen[da:, db:]
        cand &= np.abs(new[:H - da, :W - db] - new[da:, db:]) >= CUT_LEAST
        js, is_ = np.nonzero(cand)
        for j, i in zip(js.tolist(), is_.tolist()):
            fr = float(op[j, i] / (op[j, i] - oq[j, i]))
            q = int(np.clip(math.floor(float(np.clip(fr, 0.0, 0.999)) * land_codecs.Q_STEPS), 0, land_codecs.Q_STEPS - 1))
            bits[j, i] |= bit | (q << shift)
            edges += 1
            middle_cut += int(mid[j, i])
    moved = np.abs(new - hd)
    row.update({"floor_at_side": round(float(np.median(base[(along >= 0.2) & (along <= 0.8) & (np.abs(o) < 4)])), 2) if
                ((along >= 0.2) & (along <= 0.8) & (np.abs(o) < 4)).any() else None,
                "cut_edges": edges, "middle_share_cut": round(middle_cut / middle_edges, 2) if middle_edges else 0.0,
                "moved_points": int((moved > 0.05).sum()), "moved_most": round(float(moved.max()), 2)})
    if not edges:
        row["skipped"] = "no step of %.1f across the foot line (kept, a walk, water or a cone)" % CUT_LEAST
    return new.astype(np.float32), bits, row



def report_path():
    """Where apply() writes word_cliffs.json (the sides, cut or skipped and why): a report nothing reads back, so not in the world
    folder (whose files are the world pack's, bake/shared/manifest.py pack_files('world')) but the bake's reports (store_paths.reports())."""
    from bake.shared import paths as store_paths
    return os.path.join(store_paths.reports("world-bake"), "word_cliffs.json")


def write_report(path, rows):
    """The run's report (report_path(): outside the world folder, not a bake output)."""
    with open(path, "w") as handle:
        json.dump({"tool": "tools/word_cliffs.py", "sides": rows}, handle, indent=1)
        handle.write("\n")


def apply(sides, world, say=print):
    """Every strong side on the world folder's land, in place. `world`: the planes stage's folder (bake/planes/stage_folder.py StageFolder)."""
    from bake.shared.world_io import read_raster
    if world.exists("word_cliffs.json"):                # where the report was written until 2026-10-22
        world.remove("word_cliffs.json")
    if not sides:
        return {"sides": 0}
    path = report_path()
    from bake.planes import planes_faces as pf
    meta = world.load("world.json")
    fine = np.array(load_fine(world)).astype(np.float32)
    cspec = meta["surface"]["cuts"]
    cuts = read_raster(world, cspec).copy()
    rspec = meta["surface"]["rock"]
    rock = read_raster(world, rspec, np.uint8, 2).copy()
    heights = world.load("heights.json")
    # the world's water, the sea's included (the tiles' keep holds only their own reaches): kept as it is, a point round it too
    wet = water_surface(world, fine) > fine + 0.05
    if world.exists("sea_mask.json"):
        sm = world.load("sea_mask.json")
        sea = read_raster(world, sm) > 0
        k = fine.shape[0] // sm["height"]
        wet |= np.repeat(np.repeat(sea, k, 0), k, 1)[:fine.shape[0], :fine.shape[1]]
    cores = [(str(k), tuple(int(v) for v in r["core"])) for k, r in heights["rooms"].items() if len(r.get("core") or ()) == 4]
    decks = aloft_deck.deck_cells(heights.get("fixed") or {})
    surface = surface_of(world)
    corridors = surface["corridor_rows"] if surface else []
    bounds = _corridor_boxes(corridors)
    rows = []
    counts = collections.Counter()

    def compute(st):
        j0, j1, i0, i1 = st.win
        if max(j0, 0) != j0 or max(i0, 0) != i0 or j1 > fine.shape[0] or i1 > fine.shape[1]:
            return None
        st.keep = st.keep | (ms.dist_points(wet[j0:j1, i0:i1], 2) <= 1) | corridor_lines(corridors, st.win, st.box, bounds)
        for oid, (c0, c1, d0, d1) in cores:
            if c1 > i0 and c0 < i1 and d1 > j0 and d0 < j1:
                sub = st.owner[max(d0 - j0, 0):d1 - j0, max(c0 - i0, 0):c1 - i0]
                sub[sub == ""] = oid
        jj, ii = np.mgrid[j0:j1, i0:i1]
        st.decks = cells_mask(decks, east_cells(st.box, ii), north_cells(st.box, jj), np.where(st.owner == "", -1, 0))
        before = fine[j0:j1, i0:i1].copy()
        new, bits, row = lay(st, fine[j0:j1, i0:i1])
        touched = None if np.array_equal(fine[j0:j1, i0:i1], before, equal_nan=True) else fine[j0:j1, i0:i1].copy()
        return new, bits, row, touched

    def commit(st, laid):
        if laid is None:
            rows.append({"room": st.rid, "side": st.side, "skipped": "the window leaves the map"})
            counts["skipped"] += 1
            return
        j0, j1, i0, i1 = st.win
        new, bits, row, touched = laid
        if touched is not None:
            land_mask.lay_window(fine, st.win, touched)
        rows.append(row)
        if new is None or "skipped" in row:
            counts["skipped"] += 1
            return
        counts["across"] += int(bool(row.get("across")))
        counts["turned"] += int(bool(row.get("turned")))
        sub = cuts[j0:j1, i0:i1]
        sub[bits > 0] = 0
        sub |= bits
        land_mask.write(fine, new, win=st.win, keep=st.keep | (st.owner != ""), cuts=cuts, own_only=True)
        ms.rock_texels(fine, rock, st.win)
        counts["cut"] += 1
        counts["edges"] += row["cut_edges"]
        if row["middle_share_cut"] >= CUT_SIDE_SHARE:
            hrow = heights["rooms"].get(st.rid)
            if hrow is not None and len(str(hrow.get("sides", ""))) == 4:
                side_record.set_letter(hrow, st.side, side_record.CLIFF_LETTER)
                counts["letters_c"] += 1
    from bake.shared import piece_runner
    piece_runner.in_order("word_cliffs", sides, lambda st: {"fine": st.win}, compute, commit, {"fine": fine})
    world.keep_fine(fine)
    world.put_raster(cspec["file"], cuts, 6)
    world.put_raster(rspec["file"], rock, 6)
    world.dump("heights.json", heights)
    probes = []
    for row in rows:
        pr, inn = row.pop("_probe", None), row.pop("_inner", None)
        if pr:
            probes.append({"room": row["room"], "side": row["side"], "way": row["way"], "height": row["height"], "angle": None,
                           "source": "word_cliffs/" + str(row.get("source")), "floor_at_side": row.get("floor_at_side"),
                           "got": None, "met": None, "probe": pr, "inner": inn, "cut": "skipped" not in row})
    write_report(path, rows)
    world.dump("world.json", meta, indent="\t", ensure_ascii=False)
    why = collections.Counter(str(r["skipped"]).split(":")[0] for r in rows if "skipped" in r)
    say("word cliffs: %d strong sides, %d cut (%d with a room across, %d edges, %d letters C), skipped %s" % (
        len(sides), counts["cut"], counts["across"], counts["edges"], counts["letters_c"], json.dumps(dict(why), sort_keys=True)))
    return {"sides": len(sides), "cut": counts["cut"], "edges": counts["edges"], "letters_c": counts["letters_c"], "skipped": dict(why),
            "probes": probes}
