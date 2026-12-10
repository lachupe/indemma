"""The surface's window: rasterising the constraints of one tile, the tiles' windows and weights.

Moved verbatim from tools/surface_bake.py (docs/tasks/optimize/PLAN.md B5), which re-exports every name."""
from __future__ import annotations

import collections
import math

import numpy as np

from bake.shared import ctx
from bake.shared.ctx import point_cell
from bake.shared.grid import FINE
from bake.shared.noise import smoothstep, value_noise
from bake.surface.surface_cuts import DOOR_LEAN, DOOR_WANDER, clearance, make_cut
from bake.shared.surface_math import bilinear, blur, max_filter, circle_extreme, detail_of, east_units, north_units
from bake.surface.surface_plates import centre_points, plate_plane, plate_sd
from bake.shared.surface_recipe import BLEND_WANDER, BLEND_WAVE, PLATE_CLEAR, SUMMIT_TOP, UNIT


# =============================================================================================================================
# The window: rasterising the constraints of one tile
# =============================================================================================================================
def window_B(C, y0, y1, x0, x1):
    h = C.up_land.block(y0, y1, x0, x1)
    wet = C.up_water.block(y0, y1, x0, x1)
    east = east_units(C.box, np.arange(x0, x1))[None, :]
    north = north_units(C.box, np.arange(y0, y1))[:, None]
    mountain = getattr(C, "mountain", None)
    det = C.detail * detail_of(h, wet, east, north, mountain.block(y0, y1, x0, x1) if mountain is not None else None)
    return h + det, wet, det


def tension_window(C, y0, y1, x0, x1, wet):
    I, J = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
    wx = (value_noise(I / 11.0 + 3.1, J / 11.0 + 7.7) - 0.5) * 10.0
    wy = (value_noise(I / 11.0 + 9.3, J / 11.0 + 1.9) - 0.5) * 10.0
    # a point's cell, after the warp (a point is 1/8 cell)
    cx = np.floor((I + wx + 0.5) / FINE).astype(np.int64)
    cy = np.floor((J + wy + 0.5) / FINE).astype(np.int64)
    cx = np.clip(cx, 0, C.Tcell.shape[1] - 1)
    cy = np.clip(cy, 0, C.Tcell.shape[0] - 1)
    T = blur(C.Tcell[cy, cx].astype(np.float64), 5)
    T = T + (0.8 - T) * smoothstep(0.35, 0.8, wet)
    return np.clip(T, 0.2, 0.85)


def river_distance(C, X, Y, y0, x0):
    """Distance (units) from window points to the hand river courses near the window; inf when none."""
    out = np.full(X.shape, np.inf)
    for rv in C.rivers:
        bx0, by0, bx1, by1 = rv["bbox"]
        if bx1 < x0 + X.min() - 4 or bx0 > x0 + X.max() + 4 or by1 < y0 + Y.min() - 4 or by0 > y0 + Y.max() + 4:
            continue
        path = rv["dense"]
        P = np.stack([X.ravel() + x0, Y.ravel() + y0], 1).astype(np.float64)
        d = np.full(len(P), np.inf)
        for s in range(0, len(path), 400):
            part = path[s:s + 400]
            d = np.minimum(d, np.hypot(P[:, None, 0] - part[None, :, 0], P[:, None, 1] - part[None, :, 1]).min(1))
        out = np.minimum(out, d.reshape(X.shape) * UNIT)
    return out


def strip_coords(p0, p1, X, Y):
    """For a strip from p0 to p1 (points): along parameter s (0..1) and the perpendicular distance (units) of the points (X, Y)."""
    ax, ay = p1[0] - p0[0], p1[1] - p0[1]
    L2 = ax * ax + ay * ay
    s = ((X - p0[0]) * ax + (Y - p0[1]) * ay) / max(L2, 1e-9)
    px, py = p0[0] + np.clip(s, 0, 1) * ax, p0[1] + np.clip(s, 0, 1) * ay
    return s, np.hypot(X - px, Y - py) * UNIT


def raster_plates(C, win, idx, B, wet):
    y0, y1, x0, x1 = win
    H, W = y1 - y0, x1 - x0
    owner = np.full((H, W), -1, np.int32)
    value = np.full((H, W), np.nan, np.float64)
    dist_c = np.full((H, W), np.inf)
    rank_c = np.full((H, W), -1, np.int64)
    sdmin = np.full((H, W), np.inf)
    near_v = np.full((H, W), np.nan)
    rdist = None
    for k in idx:
        p = C.plates[k]
        reach = int(math.ceil(p["reach"] / UNIT)) + 1
        cx0, cy0 = p["ci"] - x0, p["cj"] - y0
        xa, xb = max(int(math.floor(cx0)) - reach, 0), min(int(math.floor(cx0)) + reach + 2, W)
        ya, yb = max(int(math.floor(cy0)) - reach, 0), min(int(math.floor(cy0)) + reach + 2, H)
        if xa >= xb or ya >= yb:
            continue
        X, Y = np.meshgrid(np.arange(xa, xb), np.arange(ya, yb))
        dx, dy = (X - cx0) * UNIT, -(Y - cy0) * UNIT
        d = np.hypot(dx, dy)
        sd = plate_sd(p, dx, dy)
        inside = sd <= 0
        if p["kind"] == "bridge":
            inside &= B[ya:yb, xa:xb] >= p["f"] - 3.0
            inside &= wet[ya:yb, xa:xb] < 0.55
            if C.rivers:
                if rdist is None:
                    XX, YY = np.meshgrid(np.arange(W), np.arange(H))
                    rdist = river_distance(C, XX, YY, y0, x0)
                inside &= rdist[ya:yb, xa:xb] > 5.0
            for w_, s_, ww_, hh_ in p.get("under") or ():
                ex_, ny_ = point_cell(X + x0, Y + y0)
                inside &= ~((ex_ >= w_) & (ex_ <= w_ + ww_) & (ny_ >= s_) & (ny_ <= s_ + hh_))
            g = p.get("gorge")
            if g:
                s, dd = strip_coords((g["p0"][0] - x0, g["p0"][1] - y0), (g["p1"][0] - x0, g["p1"][1] - y0), X, Y)
                inside &= ~((dd < g["half"]) & (s >= 0) & (s <= 1))
        else:
            # the four points round the centre are always the plate's (the stand spot reads exactly the floor)
            inside |= centre_points(X, Y, cx0, cy0)
            if not inside.any():
                inside = d == d.min()
        sub_d = dist_c[ya:yb, xa:xb]
        # the smaller room's plate wins an overlap (as the old stamping did), then the nearer centre; where both are equal the room with the
        # higher id (the one stamped later): its identity, never its place in a list, so adding or removing a room moves no other's plate
        score = d + p["w"] * p["h"] / 256.0 * 1000.0
        rank = int(p.get("order", 0))
        sub_r = rank_c[ya:yb, xa:xb]
        win_ = inside & ((score < sub_d) | ((score == sub_d) & (rank > sub_r)))
        sub_d[win_] = score[win_]
        sub_r[win_] = rank
        owner[ya:yb, xa:xb][win_] = k
        plane = plate_plane(p, dx, dy)
        value[ya:yb, xa:xb][win_] = plane[win_]
        # the nearest plate's rim for the shoulder
        sub_s = sdmin[ya:yb, xa:xb]
        better = sd < sub_s
        sub_s[better] = sd[better]
        near_v[ya:yb, xa:xb][better] = plane[better]
    return owner, value, sdmin, near_v


BAND_OFF_WALK = 2               # points round a walked corridor where no cut band holds the land (M1: the walk is not a causeway at a cut's foot)
COVER_LOOK = 14.0               # units toward the high side over which a cut's point looks for its high plate (M1)
JOIN_REACH = 4.0                # points: two cuts' ends this near are joined into one tear (M1: no wedge at a corner, none end to end)
JOIN_FLOORS = 1.5               # ... where their high floors are within this (one face, not a top meeting a foot)


def cut_cover(cuts, plate_by_id):
    """M1 (TERRAIN-METHOD 5.6, the top band): the stretch of each cut its high room's plate stands behind. Past it, toward the side's
    corners, the top band held a strip 1-2 points wide at the high floor with the tear before it and land pulled toward the lower rooms
    behind it: a blade (86% of the cut blades lay on a top side). c["cover"] (bool a vertex): whether the line from the vertex toward
    the high side meets the plate within COVER_LOOK. Returns the count of vertices left uncovered."""
    look = np.arange(0.0, COVER_LOOK + 0.01, 0.5) / UNIT
    left = 0
    for c in cuts:
        p = plate_by_id.get(c.get("hi")) if c.get("hi") is not None else None
        if p is None or p.get("kind") == "bridge" or not c["top"]:
            continue
        poly = c["poly"].astype(np.float64)
        nx, ny = c["nlow"]
        X = poly[:, 0][:, None] - nx * look[None, :]
        Y = poly[:, 1][:, None] - ny * look[None, :]
        inside = plate_sd(p, (X - p["ci"]) * UNIT, -(Y - p["cj"]) * UNIT) <= 0.0
        cover = inside.any(axis=1)
        if not cover.any():
            continue                                      # a plate the look misses entirely: keep the band as it was
        c["cover"] = cover
        left += int((~cover).sum())
    return left


def cut_joins(cuts, plate_by_id, index):
    """M1 (TERRAIN-METHOD 5.6, cuts that meet): 782 pairs of cuts came within 4 points of each other, made per side and never merged, so a
    corner was two half-faces with a wedge between them. Two cuts' ends within JOIN_REACH points, their high floors within JOIN_FLOORS, are
    joined by a short tear of their own (no bands), kept PLATE_CLEAR off every plate near it."""
    ends = []
    for k, c in enumerate(cuts):
        poly = c["poly"]
        if len(poly) < 2:
            continue
        ends.append((k, 0, float(poly[0, 0]), float(poly[0, 1])))
        ends.append((k, 1, float(poly[-1, 0]), float(poly[-1, 1])))
    if len(ends) < 2:
        return []
    E = np.array([[e[2], e[3]] for e in ends])
    owner = np.array([e[0] for e in ends])
    cell = collections.defaultdict(list)
    for n, (x, y) in enumerate(E):
        cell[(int(x // JOIN_REACH), int(y // JOIN_REACH))].append(n)
    joins, done = [], set()
    for n, (x, y) in enumerate(E):
        gx, gy = int(x // JOIN_REACH), int(y // JOIN_REACH)
        best, best_d = None, JOIN_REACH
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for m in cell.get((gx + dx, gy + dy), ()):
                    if owner[m] == owner[n]:
                        continue
                    d = math.hypot(E[m, 0] - x, E[m, 1] - y)
                    if d < best_d:
                        best, best_d = m, d
        if best is None or best_d < 0.25:
            continue
        a, b = cuts[owner[n]], cuts[owner[best]]
        pair = tuple(sorted((int(owner[n]), int(owner[best]))))
        if pair in done or abs(a["f_hi"] - b["f_hi"]) > JOIN_FLOORS:
            continue
        done.add(pair)
        line = np.linspace(E[n], E[best], max(int(math.ceil(best_d / 0.25)) + 1, 2))
        cx, cy = point_cell(float(line[:, 0].mean()), float(line[:, 1].mean()))
        near = [plate_by_id[q] for q in index.near(cx, cy, 1) if q in plate_by_id]
        if near and (clearance(near, line) < PLATE_CLEAR).any():
            continue
        nl = np.array(a["nlow"]) + np.array(b["nlow"])
        nl = nl / max(float(np.hypot(*nl)), 1e-9) if np.hypot(*nl) > 1e-6 else np.array(a["nlow"])
        joins.append(make_cut(line, nl, max(a["f_hi"], b["f_hi"]), min(a["f_lo"], b["f_lo"]), top=False, foot=False,
                              key=("join",) + pair, room=None, other=None, side=None, hi=None, drop=abs(a["f_hi"] - b["f_lo"]), land=False,
                              room_side_low=False, why="join", face=None, sample=None))
    return joins


def raster_corridors(C, win, idx, owner):
    y0, y1, x0, x1 = win
    H, W = y1 - y0, x1 - x0
    target = np.full((H, W), np.nan)
    centre = np.zeros((H, W), bool)
    dist = np.full((H, W), np.inf)
    for k in idx:
        rec = C.corridors[k]
        seg = rec["seg"].astype(np.float64) - np.array([x0, y0])
        prof = rec["prof"]
        halfw = rec["width"] / 2.0 / UNIT + 0.25
        xa, xb = max(int(seg[:, 0].min() - halfw - 2), 0), min(int(seg[:, 0].max() + halfw + 3), W)
        ya, yb = max(int(seg[:, 1].min() - halfw - 2), 0), min(int(seg[:, 1].max() + halfw + 3), H)
        if xa >= xb or ya >= yb:
            continue
        X, Y = np.meshgrid(np.arange(xa, xb), np.arange(ya, yb))
        thin = np.arange(0, len(seg), 2) if len(seg) > 8 else np.arange(len(seg))
        Px, Py = X.ravel().astype(np.float64), Y.ravel().astype(np.float64)
        dd = np.hypot(Px[:, None] - seg[thin][None, :, 0], Py[:, None] - seg[thin][None, :, 1])
        kk = dd.argmin(1)
        dm = dd[np.arange(len(Px)), kk].reshape(X.shape)
        val = prof[thin][kk].reshape(X.shape)
        ok = (dm <= halfw) & (owner[ya:yb, xa:xb] < 0)
        sub_t, sub_d = target[ya:yb, xa:xb], dist[ya:yb, xa:xb]
        take = ok & (dm < sub_d)
        sub_t[take] = val[take]
        sub_d[take] = dm[take]
        centre[ya:yb, xa:xb] |= take & (dm <= 0.6)
    return target, centre


def raster_cuts(C, win, idx, owner, corridor_target, B):
    """Cut edge flags and the soft top/foot targets (point-wise: weight 20) of the cuts in the window."""
    y0, y1, x0, x1 = win
    H, W = y1 - y0, x1 - x0
    ch = np.zeros((H, W - 1), bool)
    cv = np.zeros((H - 1, W), bool)
    tw = np.zeros((H, W))
    tt = np.zeros((H, W))
    td = np.full((H, W), np.inf)                             # the distance of the cut whose target a point holds (M1: the nearest wins)
    # M1 (TERRAIN-METHOD 5.6): no band within BAND_OFF_WALK points of a walked corridor (the walk's causeway beside a foot band)
    cor_near = None
    if (~np.isnan(corridor_target)).any():
        cor_near = circle_extreme((~np.isnan(corridor_target)).astype(np.float64), BAND_OFF_WALK, True) > 0
    for k in idx:
        c = C.cuts[k]
        h, v = c["h"], c["v"]
        if len(h):
            j, i = h[:, 0] - y0, h[:, 1] - x0
            ok = (j >= 0) & (j < H) & (i >= 0) & (i < W - 1)
            ch[j[ok], i[ok]] = True
        if len(v):
            j, i = v[:, 0] - y0, v[:, 1] - x0
            ok = (j >= 0) & (j < H - 1) & (i >= 0) & (i < W)
            cv[j[ok], i[ok]] = True
        poly = c["poly"].astype(np.float64) - np.array([x0, y0])
        xa, xb = max(int(poly[:, 0].min() - 3), 0), min(int(poly[:, 0].max() + 4), W)
        ya, yb = max(int(poly[:, 1].min() - 3), 0), min(int(poly[:, 1].max() + 4), H)
        if xa >= xb or ya >= yb:
            continue
        X, Y = np.meshgrid(np.arange(xa, xb), np.arange(ya, yb))
        Px, Py = X.ravel().astype(np.float64), Y.ravel().astype(np.float64)
        dd = np.hypot(Px[:, None] - poly[None, :, 0], Py[:, None] - poly[None, :, 1])
        kk = dd.argmin(1)
        dm = dd[np.arange(len(Px)), kk]
        rel_x, rel_y = Px - poly[kk, 0], Py - poly[kk, 1]
        side = rel_x * c["nlow"][0] + rel_y * c["nlow"][1]
        sel = (dm <= 1.7) & (owner[Y.ravel(), X.ravel()] < 0)
        if cor_near is not None:
            sel &= ~cor_near[Y.ravel(), X.ravel()]
        top = sel & (side < 0) & c["top"]
        if c.get("cover") is not None:
            top &= c["cover"][kk]
        foot = sel & (side >= 0) & c["foot"]
        s = (Px + x0) * 0.7 + (Py + y0) * 0.9
        rid = str(c.get("room"))
        n = (value_noise(s / 3.0, np.full(len(Px), 5.0 + (int(rid) % 997 if rid.isdigit() else 0) * 0.01)) - 0.5) * 1.6
        vals = np.where(top, c["f_hi"] - 0.5 + n, np.where(foot, c["f_lo"] + 0.3, np.nan))
        ok = ~np.isnan(vals) & (dm < td[Y.ravel(), X.ravel()])
        tw[Y.ravel()[ok], X.ravel()[ok]] = 20.0
        tt[Y.ravel()[ok], X.ravel()[ok]] = vals[ok]
        td[Y.ravel()[ok], X.ravel()[ok]] = dm[ok]
    # a cut never crosses a corridor: the edges round a corridor's points are not cut
    if (~np.isnan(corridor_target)).any():
        cor = ~np.isnan(corridor_target)
        ch &= ~(cor[:, :-1] | cor[:, 1:])
        cv &= ~(cor[:-1, :] | cor[1:, :])
    return ch, cv, tw, tt


SLOPE = 1.0                     # a coarse body's walls lean back at most this (rise per run: 45 degrees), on every side
CAP_REACH = 40.0                # units from a mapped room's middle within which a coarse crest stands at most RAISE[1] over that room's floor (two cells from its side)
CREST_AT = 0.7                  # a coarse ridge reaches its crest this far along its strip (0..1) and holds it to the strip's end: a ridge, not a ramp
LIFT_LEAST = 0.5                # units: a coarse body (area `lifts`) reaches only where its level is this far over the base land


def raster_areas(C, win, idx, B, modes=False):
    """The areas' soft weights and targets in a window; with `modes` also a bool mask of the points a `max` area (a ridge: it raises the land) reaches."""
    y0, y1, x0, x1 = win
    H, W = y1 - y0, x1 - x0
    sw = np.zeros((H, W))
    st = np.zeros((H, W))
    raises = np.zeros((H, W), bool)
    coarse = np.zeros((H, W), bool)        # points a coarse strip holds: where two meet the higher wins (their union, so no step between them)
    for k in idx:
        a = C.areas[k]
        bx0, by0, bx1, by1 = a["bbox"]
        xa, xb = max(int(bx0 - x0), 0), min(int(bx1 - x0) + 1, W)
        ya, yb = max(int(by0 - y0), 0), min(int(by1 - y0) + 1, H)
        if xa >= xb or ya >= yb:
            continue
        X, Y = np.meshgrid(np.arange(xa, xb), np.arange(ya, yb))
        gx, gy = X + x0, Y + y0
        if a["kind"] == "disc":
            ci, cj, reach_u, = a["geom"][0], a["geom"][1], a["geom"][2]
            r0, slope, reach = a["disc"]
            dd = np.hypot(gx - ci, gy - cj) * UNIT
            inner = reach - dd
            w = a["weight"] * np.clip(inner / max(a["fade"], 1e-6), 0.0, 1.0)
            base = B[ya:yb, xa:xb]
            tgt = np.minimum(base, a["level"] + slope * np.maximum(dd - r0, 0.0))
            sub_w, sub_t = sw[ya:yb, xa:xb], st[ya:yb, xa:xb]
            take = (w > 0) & (sub_w == 0)
            sub_w[take] = w[take]
            sub_t[take] = tgt[take]
            continue
        if a["kind"] == "niche":
            # a door's niche (door_area()): its floor at the level within its half width (wandering) and depth, its cheeks and back leaning
            # back from it to the face's top; from the side (along 0) into the footprint (along > 0)
            ci, cj, ex, ny, half, deep = a["geom"]
            along = ((gx - ci) * ex - (gy - cj) * ny) * UNIT
            across = np.abs((gx - ci) * ny + (gy - cj) * ex) * UNIT
            wander = DOOR_WANDER * 2.0 * (value_noise(gx / 2.7 + 9.3, gy / 2.7 + 27.1) - 0.5)
            out = np.maximum(across - (half + wander), along - deep)
            lift = a.get("lean", DOOR_LEAN) * np.maximum(out, 0.0)
            inner = np.where(along >= -1.0, a["rise"] - lift, -1.0)
            w = a["weight"] * np.clip(inner / max(a["fade"], 1e-6), 0.0, 1.0)
            tgt = np.minimum(B[ya:yb, xa:xb], a["level"] + lift)
            sub_w, sub_t = sw[ya:yb, xa:xb], st[ya:yb, xa:xb]
            take = (w > 0) & ((w >= sub_w) | (sub_w == 0))
            sub_w[take] = w[take]
            sub_t[take] = tgt[take]
            continue
        if a["kind"] == "rect":
            ci, cj, hx, hy = a["geom"]
            inner = np.minimum(hx - np.abs(gx - ci) * UNIT, hy - np.abs(gy - cj) * UNIT)
            if a.get("wander"):
                # a natural hollow (a chasm's bed): its edge wanders by up to `wander` units either way, never on a straight line
                inner = inner + a["wander"] * 2.0 * (value_noise(gx / 3.1 + 4.7, gy / 3.1 + 13.9) - 0.5)
            u = np.ones(X.shape)
        else:
            i0, j0, i1, j1, hw = a["geom"]
            s, dd = strip_coords((i0, j0), (i1, j1), gx, gy)
            inner = hw - dd
            inner = np.where((s < 0) | (s > 1), -1.0, inner)
            u = np.ones(X.shape)
            if a["taper"]:
                u = 1.0 - smoothstep(a["taper"], 1.0, np.abs(2 * np.clip(s, 0, 1) - 1))
        w = a["weight"] * np.clip(inner / max(a["fade"], 1e-6), 0.0, 1.0)
        base = B[ya:yb, xa:xb]
        lvl = a["level"]
        if a.get("lifts") and a.get("crest") is not None and a["kind"] == "strip":
            # FEAT.67: a coarse strip's falloff profile (no fins): the land rises from the room to the crest; its lift never exceeds the slope
            # up from the strip's toe (`toe` outside its footprint), from any mapped room's plate and skirt, from an exit's gap, and near a room
            # it stands at most RAISE[1] over that room's floor (two cells out, then the cap rises at the same slope)
            ramp = smoothstep(0.0, 1.0, np.clip(s / (a.get("crest_at") or CREST_AT), 0, 1))
            crest = a["crest"]
            if a.get("prom"):
                # a ridge reads as one: its crest stands at least `prom` over the highest local ground within the strip's width, not only over the base
                ground = max_filter(base, int(math.ceil(a["geom"][4] / UNIT)))
                crest = np.maximum(crest, ground + a["prom"])
            lvl = lvl + (crest - lvl) * ramp
            toe = a.get("toe", 0.0)
            lift = np.minimum(np.maximum(lvl - base, 0.0), SLOPE * np.maximum(a["geom"][4] - dd + toe, 0.0))
            # a rect lowers the lift only within the highest lift's reach of it (SLOPE * gap under it): each is read only there, two points
            # over (beyond, its SLOPE * gap stands over every lift and the minimum keeps the lift: the same values; bake-speed 4c)
            top = float(np.nanmax(lift)) if lift.size and not np.isnan(lift).all() else 0.0
            reach = int(math.ceil(max(top, 0.0) / (SLOPE * UNIT))) + 2
            for r0, r1, r2, r3 in a.get("avoid") or ():
                ca, cb = max(int(math.floor(r0)) - reach - x0 - xa, 0), min(int(math.ceil(r2)) + reach + 1 - x0 - xa, xb - xa)
                ra, rb = max(int(math.floor(r1)) - reach - y0 - ya, 0), min(int(math.ceil(r3)) + reach + 1 - y0 - ya, yb - ya)
                if ca >= cb or ra >= rb:
                    continue
                sx, sy = gx[ra:rb, ca:cb], gy[ra:rb, ca:cb]
                gap = np.hypot(np.maximum(np.maximum(r0 - sx, sx - r2), 0.0), np.maximum(np.maximum(r1 - sy, sy - r3), 0.0)) * UNIT
                lift[ra:rb, ca:cb] = np.minimum(lift[ra:rb, ca:cb], SLOPE * gap)
            for ci, cj, floor in a.get("caps") or ():
                cap = floor + toe + SLOPE * np.maximum(np.maximum(np.abs(gx - ci), np.abs(gy - cj)) * UNIT - CAP_REACH, 0.0)
                lift = np.minimum(lift, np.maximum(cap - base, 0.0))
            w = a["weight"] * np.clip((a["geom"][4] - dd + toe) / max(a["fade"], 1e-6), 0.0, 1.0)
            w = np.where(lift > LIFT_LEAST, w, 0.0)
            sub_w, sub_t = sw[ya:yb, xa:xb], st[ya:yb, xa:xb]
            tgt = base + lift
            sub_c = coarse[ya:yb, xa:xb]
            take = (w > 0) & np.where(sub_c, tgt > sub_t, (w >= sub_w) | (sub_w == 0))
            sub_w[take] = w[take]
            sub_t[take] = tgt[take]
            sub_c |= take
            raises[ya:yb, xa:xb] |= w > 0
            continue
        if a.get("crest") is not None and a["kind"] == "strip":
            lvl = lvl + (a["crest"] - lvl) * smoothstep(0.0, 1.0, np.clip(s, 0, 1))       # the land rises from the room to a crest behind it
        elif a.get("grade") and a["kind"] == "strip":
            lvl = lvl - a["grade"] * np.clip(s, 0, 1) * a["length"]
        tgt = np.minimum(base, lvl + (base - lvl) * (1 - u)) if a["mode"] == "min" else np.maximum(base, lvl)
        if a.get("lifts"):
            w = np.where(lvl > base + LIFT_LEAST, w, 0.0)        # a coarse body only where it lifts the land: under its crest it neither pins the land to the base (the valley round a room) nor frees it from the caps
        sub_w, sub_t = sw[ya:yb, xa:xb], st[ya:yb, xa:xb]
        take = (w > 0) & ((w >= sub_w) | (sub_w == 0))
        sub_w[take] = w[take]
        sub_t[take] = tgt[take]
        if a["mode"] != "min":
            raises[ya:yb, xa:xb] |= w > 0
    return (sw, st, raises) if modes else (sw, st)


def raster_summits(C, win, idx, B=None, rim_land=None):
    y0, y1, x0, x1 = win
    H, W = y1 - y0, x1 - x0
    sw = np.zeros((H, W))
    st = np.zeros((H, W))
    for k in idx:
        s = C.summits[k]
        X, Y = np.meshgrid(np.arange(W), np.arange(H))
        dx, dy = (X + x0 - s["ci"]) * UNIT, -(Y + y0 - s["cj"]) * UNIT
        d = np.hypot(dx, dy)
        ang = np.arctan2(dy, dx)
        R = np.full(d.shape, s["radius"])
        if s.get("steep_radius") is not None and s.get("steep_toward") is not None:
            toward = math.radians(float(s["steep_toward"]))
            share = np.clip(np.cos(ang - toward), 0.0, 1.0) ** 2
            R = R + (s["steep_radius"] - R) * share
        near = d <= R
        top = d <= SUMMIT_TOP
        if B is None:
            sw[top] = 40.0
            st[top] = s["height"]
            continue
        # the land the skirt comes down to: B on the dome's rim along each point's bearing
        ri = np.clip(np.round(s["ci"] - x0 + np.cos(ang) * R / UNIT).astype(int), 0, W - 1)
        rj = np.clip(np.round(s["cj"] - y0 - np.sin(ang) * R / UNIT).astype(int), 0, H - 1)
        # (the floors round it where rooms stand there, so the skirt comes down to them and no plate stands in a pit)
        rim = np.minimum((rim_land if rim_land is not None else B)[rj, ri], s["height"])
        t = np.clip((d - SUMMIT_TOP) / np.maximum(R - SUMMIT_TOP, 1e-6), 0.0, 1.0)
        ease = 1.0 - (1.0 - t) ** 2                       # a dome: round at the top, easing into the land at the rim
        prof = s["height"] + (rim - s["height"]) * ease
        w = np.where(top, 40.0, 12.0 * (1.0 - smoothstep(0.7, 1.0, t)))
        m = near & (w > sw)
        sw[m] = w[m]
        st[m] = prof[m]
    return sw, st


def window_of(C, ty, tx):
    return max(ty * ctx.CORE - ctx.OVERLAP, 0), min((ty + 1) * ctx.CORE + ctx.OVERLAP, C.rows), max(tx * ctx.CORE - ctx.OVERLAP, 0), min((tx + 1) * ctx.CORE + ctx.OVERLAP, C.columns)


def blend_half():
    """Points: the half width of a tile's blend ramp, OVERLAP less the wander, so that a wandered ramp stays inside the overlap (26 of 32)."""
    return ctx.OVERLAP - BLEND_WANDER


def wandered(y0, y1, x0, x1):
    """The coordinates the blend reads at the points of a window (rows v, columns u, float64): each point's own moved by a noise of up to
    BLEND_WANDER points, by its global index (one noise for the whole map, never by window), so every tile reads the same place and no
    blend line is straight (ADR 0261)."""
    J, I = np.meshgrid(np.arange(y0, y1, dtype=np.float64), np.arange(x0, x1, dtype=np.float64), indexing="ij")
    u = I + (value_noise(I / BLEND_WAVE + 3.7, J / BLEND_WAVE + 8.1) - 0.5) * 2.0 * BLEND_WANDER
    v = J + (value_noise(I / BLEND_WAVE + 11.3, J / BLEND_WAVE + 1.4) - 0.5) * 2.0 * BLEND_WANDER
    return v, u


def tile_weight(C, win, ty, tx):
    """A tile's share of the land at each point of its window (the one owner of the blend, ADR 0261): 1 in the core, easing to 0 across the
    overlaps by smoothstep ramps centred on the core's lines and read at wandered coordinates (wandered()). Along each axis the ramps of two
    neighbours are s and 1 - s at the same wandered place, so the tiles' weights sum to 1 at every point a full tiling covers; no ramp at the
    box's edge."""
    y0, y1, x0, x1 = win
    half = blend_half()
    v, u = wandered(y0, y1, x0, x1)

    def ramp(p, a, b, lo, hi):
        w = np.ones(p.shape, np.float64)
        if a > lo:
            w = w * smoothstep(-half, half, p - a + 0.5)
        if b < hi:
            w = w * smoothstep(-half, half, b - p - 0.5)
        return w
    return ramp(v, ty * ctx.CORE, (ty + 1) * ctx.CORE, 0, C.rows) * ramp(u, tx * ctx.CORE, (tx + 1) * ctx.CORE, 0, C.columns)


def objects_for_window(C, win):
    """The indices of every object kind whose bbox touches a window (through the tile index)."""
    y0, y1, x0, x1 = win
    out = {"plates": set(), "corridors": set(), "cuts": set(), "areas": set(), "summits": set(), "covers": set()}
    for ty in range(max(y0 // ctx.CORE - 1, 0), y1 // ctx.CORE + 2):
        for tx in range(max(x0 // ctx.CORE - 1, 0), x1 // ctx.CORE + 2):
            e = C.reg.get((ty, tx))
            if e:
                for kind in out:
                    out[kind].update(e[kind])
    return {k: sorted(v) for k, v in out.items()}


def bilinear_pts(arr, pts):
    return bilinear(arr, pts[:, 0], pts[:, 1])


def block_of(entry):
    c, n = entry["core"], entry["inset"]
    return c[0] - n[3], c[1] + n[1], c[2] - n[0], c[3] + n[2]
