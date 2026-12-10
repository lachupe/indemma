"""The surface's cuts: cliffs that wander off the cell lines (surface.md 2.4), portal faces and doors.

Moved verbatim from tools/surface_bake.py (docs/tasks/optimize/PLAN.md B5), which re-exports every name."""
from __future__ import annotations

import math

import numpy as np

from bake.shared import exit_rule
from bake.shared import land_codecs
from bake.shared.ctx import pt_of
from bake.shared.noise import value_noise
from bake.shared.grid import rects_meet
from bake.surface.surface_plates import base_at, bases_at, plate_sd, radius_at, wet_at
from bake.shared.surface_recipe import CUT_GRADE, CUT_OFF_LINE, FACE_DEEP, FACE_ICONS, FACE_SAMPLE, FACE_TOP, PLATE_CLEAR, STEEP_CUT, UNIT
from bake.shared import vocab  # noqa: E402


# =============================================================================================================================
# Cuts: cliffs that wander off the cell lines (surface.md 2.4)
# =============================================================================================================================
SIDE_VEC = {"n": (0.0, 1.0), "e": (1.0, 0.0), "s": (0.0, -1.0), "w": (-1.0, 0.0)}
SIDE_NAME_OF = vocab.names(4)
SIDE_NAME = vocab.names(4)
SIDE_BEARINGS = {"e": (7, 0, 1), "n": (1, 2, 3), "w": (3, 4, 5), "s": (5, 6, 7)}


def lattice_edges(poly):
    """The grid edges a polyline separates: horizontal ones (j, i) = points (j, i)-(j, i+1) and vertical ones (j, i) = (j, i)-(j+1, i), exactly
    (every crossing of a grid line, at a non-vertex place)."""
    hs, vs = [], []
    for p, q in zip(poly[:-1], poly[1:]):
        px, py, qx, qy = float(p[0]), float(p[1]), float(q[0]), float(q[1])
        if py != qy:
            lo, hi = (py, qy) if py < qy else (qy, py)
            js = np.arange(math.ceil(lo), math.floor(hi) + 1)
            if len(js):
                x = px + (js - py) / (qy - py) * (qx - px)
                hs.append(np.stack([js, np.floor(x).astype(np.int64)], 1))
        if px != qx:
            lo, hi = (px, qx) if px < qx else (qx, px)
            is_ = np.arange(math.ceil(lo), math.floor(hi) + 1)
            if len(is_):
                y = py + (is_ - px) / (qx - px) * (qy - py)
                vs.append(np.stack([np.floor(y).astype(np.int64), is_], 1))
    h = np.concatenate(hs) if hs else np.zeros((0, 2), np.int64)
    v = np.concatenate(vs) if vs else np.zeros((0, 2), np.int64)
    return h, v


def edge_fractions(poly):
    """Where along each grid edge lattice_edges() lists the polyline crosses it: (fractions of the horizontal edges, of the vertical ones),
    0..1 from the edge's west or north point, in the same order."""
    hs, vs = [], []
    for p, q in zip(poly[:-1], poly[1:]):
        px, py, qx, qy = float(p[0]), float(p[1]), float(q[0]), float(q[1])
        if py != qy:
            lo, hi = (py, qy) if py < qy else (qy, py)
            js = np.arange(math.ceil(lo), math.floor(hi) + 1)
            if len(js):
                x = px + (js - py) / (qy - py) * (qx - px)
                hs.append(x - np.floor(x))
        if px != qx:
            lo, hi = (px, qx) if px < qx else (qx, px)
            is_ = np.arange(math.ceil(lo), math.floor(hi) + 1)
            if len(is_):
                y = py + (is_ - px) / (qx - px) * (qy - py)
                vs.append(y - np.floor(y))
    return (np.concatenate(hs) if hs else np.zeros(0)), (np.concatenate(vs) if vs else np.zeros(0))


def cut_fractions(C, cutbits):
    """cuts.bin's bits 2-4 and 5-7 (review 2026-10-18 point 26): where along the edge to the east / to the south of a point the cut's line
    crosses it, q / 8 + 1/16, for the client to split the quad on the cut's own curve (GroundHeight.split_height()). In place."""
    rows, cols = cutbits.shape
    for c in C.cuts:
        if "hf" not in c or len(c["hf"]) != len(c["h"]) or len(c["vf"]) != len(c["v"]):
            continue
        for edges, fr, (bit, shift) in ((c["h"], c["hf"], land_codecs.CUT_EDGES[0]), (c["v"], c["vf"], land_codecs.CUT_EDGES[1])):
            if not len(edges):
                continue
            j, i = edges[:, 0], edges[:, 1]
            ok = (j >= 0) & (j < rows) & (i >= 0) & (i < cols)
            j, i, f = j[ok], i[ok], np.asarray(fr)[ok]
            on = (cutbits[j, i] & bit) != 0
            q = np.clip(np.floor(f[on] * land_codecs.Q_STEPS), 0, land_codecs.Q_STEPS - 1).astype(np.uint8)
            cutbits[j[on], i[on]] = land_codecs.set_crossing(cutbits[j[on], i[on]], shift, q)
    return cutbits


def make_cut(poly, nlow, f_hi, f_lo, top=True, foot=True, **extra):
    poly = np.asarray(poly, np.float64)
    h, v = lattice_edges(poly)
    hf, vf = edge_fractions(poly)
    c = {"poly": poly.astype(np.float32), "hf": hf.astype(np.float32), "vf": vf.astype(np.float32), "nlow": tuple(float(x) for x in nlow), "f_hi": float(f_hi), "f_lo": float(f_lo), "top": bool(top), "foot": bool(foot),
         "h": h, "v": v, "bbox": (float(poly[:, 0].min()) - 3, float(poly[:, 1].min()) - 3, float(poly[:, 0].max()) + 3, float(poly[:, 1].max()) + 3)}
    c.update(extra)
    return c


def clearance(plates_near, pts):
    """Smallest signed rim distance (units) of path points to the plates in `plates_near`."""
    out = np.full(len(pts), np.inf)
    for p in plates_near:
        dx = (pts[:, 0] - p["ci"]) * UNIT
        dy = -(pts[:, 1] - p["cj"]) * UNIT
        out = np.minimum(out, plate_sd(p, dx, dy))
    return out


CUT_NARROW_SPREAD = 0.8         # units: a cut line whose offsets spread less than this along the side stands straight
CUT_NARROW_WANDER = 3.0         # units either way such a line meanders across its cell line (about face_line.WANDER)
CUT_NARROW_LENGTH = 12.0        # units along the side a meander and back: more than one over a cut's drawn middle (10 units)


def side_line(r, plates, letter, idx, hi_is_here, other_plate, at_side=False):
    """The wandering line of a cut along side `letter` of room r: pushed toward the low plate's rim inside the clear gap between the two
    plates, never on the cell line unless the plates leave no room, ending in tapers. Returns (polyline in points, normal toward the low side)."""
    p = plates[r["id"]]
    ex, ny = SIDE_VEC[letter]
    half_len = (r["h"] if ex else r["w"]) / 2.0
    dist_line = (r["w"] if ex else r["h"]) / 2.0
    hv = int(r["id"]) * 13 + idx
    taper = 3.0
    samples = np.linspace(-half_len + taper, half_len - taper, 60)
    # two octaves, so the line wanders across the whole clear gap and bends along it: a cliff runs on no cell line and parallel to
    # none (root C, review 2026-10-18 point 5; the user: nothing natural sits on a cell line)
    wander = (value_noise(samples / 6.0 + hv * 0.31, np.full(60, hv * 0.17)) - 0.5) * 1.4 \
        + (value_noise(samples / 2.7 + hv * 0.53, np.full(60, hv * 0.29 + 4.1)) - 0.5) * 0.6
    sgn = 1.0 if hi_is_here else -1.0
    ang = math.degrees(math.atan2(ny, ex))

    def rim(pl, toward):
        return float(max(radius_at(pl, math.radians(toward + dd)) for dd in (-30, 0, 30)))
    hi_pl, lo_pl = (p, other_plate) if hi_is_here else (other_plate, p)
    half_hi = (hi_pl["w"] if ex else hi_pl["h"]) / 2.0 if hi_pl is not None else 8.0
    half_lo = (lo_pl["w"] if ex else lo_pl["h"]) / 2.0 if lo_pl is not None else 8.0
    r_hi = rim(hi_pl, ang if hi_is_here else ang + 180) if hi_pl is not None else 0.0
    r_lo = rim(lo_pl, ang + 180 if hi_is_here else ang) if lo_pl is not None else 0.0
    s_max = half_lo - r_lo - PLATE_CLEAR
    s_min = -(half_hi - r_hi - PLATE_CLEAR)
    if s_max < s_min:
        s_max = s_min = (s_max + s_min) / 2.0
    s_min = max(s_min, 1.8) if s_max >= 2.3 else s_min
    if s_max - s_min < 0.6 and s_max < 1.8:
        s_min = s_max = max(s_max, 1.0) if s_max > -1.0 else s_max
    off = s_min + (s_max - s_min) * np.clip(0.55 + 0.45 * wander, 0.05, 0.95)
    # Per sample the clear gap is wider than at the middle (the plates are round; toward the side's ends they are far): the line
    # wanders over the gap there is at each place, so it bends off the cell line wherever the plates leave room (root C).
    along_v = np.array([-ny, ex])
    cand = np.arange(-7.0, 7.01, 0.25)
    pe = ex * (dist_line + sgn * cand[None, :]) + along_v[0] * samples[:, None]
    pn = ny * (dist_line + sgn * cand[None, :]) + along_v[1] * samples[:, None]
    ok = np.ones(pe.shape, bool)
    for q in (hi_pl, lo_pl):
        if q is None or q.get("kind") == "bridge":
            continue
        dx = pe - (q["ci"] - p["ci"]) * UNIT
        dy = pn + (q["cj"] - p["cj"]) * UNIT
        ok &= plate_sd(q, dx, dy) >= PLATE_CLEAR
    if not at_side and ok.any(axis=1).all():
        lo_o = np.array([cand[np.flatnonzero(row)].min() for row in ok])
        hi_o = np.array([cand[np.flatnonzero(row)].max() for row in ok])
        # the contiguous stretch round the middle's own offset
        lo_o = np.minimum(np.maximum(lo_o, -6.0), off)
        hi_o = np.maximum(np.minimum(hi_o, 6.0), off)
        k = 5
        lo_s = np.convolve(np.pad(lo_o, k, mode="edge"), np.ones(2 * k + 1) / (2 * k + 1), "valid")
        hi_s = np.convolve(np.pad(hi_o, k, mode="edge"), np.ones(2 * k + 1) / (2 * k + 1), "valid")
        lo_s, hi_s = np.maximum(lo_s, lo_o), np.minimum(hi_s, hi_o)
        lo_s, hi_s = np.minimum(lo_s, hi_s), np.maximum(lo_s, hi_s)
        # off the cell line by CUT_OFF_LINE where the gap allows (into the low room first, else into the high one): the line wanders in the
        # band beside the cell line, never along it
        lo_t, hi_t = lo_s.copy(), hi_s.copy()
        low_side = hi_s >= CUT_OFF_LINE + 0.5
        high_side = ~low_side & (lo_s <= -(CUT_OFF_LINE + 0.5))
        lo_t = np.where(low_side, np.maximum(lo_s, CUT_OFF_LINE), lo_t)
        hi_t = np.where(high_side, np.minimum(hi_s, -CUT_OFF_LINE), hi_t)
        target = lo_t + (hi_t - lo_t) * np.clip(0.5 + 0.5 * wander, 0.08, 0.92)
        sm = np.convolve(np.pad(target, 3, mode="edge"), np.ones(7) / 7.0, "valid")
        off = np.clip(sm, lo_o, hi_o)
    if not at_side and float(off.max() - off.min()) < CUT_NARROW_SPREAD:
        # The plates leave no room to wander (a narrow gap between two stand areas, 119072/119109 on the combined trial of 2026-10-25): the
        # line meanders across the cell line all the same, CUT_NARROW_WANDER either way, a cycle in CUT_NARROW_LENGTH units, so it
        # crosses the line at a slope and keeps the same two fine points for a few at the most, never a cell's side (bake/straight_faces.py);
        # it reaches at most that far into the plates' clear margin, never their stand areas' middles.
        phase = (hv % 97) * 0.37
        off = off + CUT_NARROW_WANDER * np.sin(2.0 * math.pi * samples / CUT_NARROW_LENGTH + phase)
    if at_side:
        # A portal's face stands at the side, where its model's front is (PortalIcon's mouth at the footprint's edge), wandering a little either way.
        # Inside the room by 0 to 1.2 units, clear of its plate, which leaves PORTAL_ROOM there.
        off = 0.6 + 0.6 * wander
    along = np.array([-ny, ex])
    e_u = ex * (dist_line + sgn * off) + along[0] * samples
    n_u = ny * (dist_line + sgn * off) + along[1] * samples
    poly = np.stack([p["ci"] + e_u / UNIT, p["cj"] - n_u / UNIT], 1)
    return poly, np.array([ex * sgn, -ny * sgn])


def room_cuts(C, r, rooms, plates, index, all_rect_index):
    """The cliff cuts of one room's C-lettered sides that no plain exit crosses and whose drop is over STEEP_CUT."""
    cuts = []
    i = r["id"]
    p = plates[i]
    for idx, letter in enumerate("nesw"):
        d = SIDE_NAME[letter]
        # A way out of the world on this side (a portal's door, a cave's mouth: its room is in an instance, not on the grid) facing land
        # that rises: the land is cut back to a face round the door, the door at this floor (review 14, Zaugurz at 8604 east: "the
        # portal is set INTO the face"). Only where the land rises (the room the low side): a portal over a drop keeps the land.
        # The ways in are known (docs/tasks/archive/height-field/entrances.md): only a portal's (a model of the place stands there) is cut; a plain way
        # (a crack, a path into the rock) keeps its land. Inputs made before them: any compass exit off the grid, as before.
        entrance = C.portal_sides.get((i, letter)) if C.entrances is not None else None
        if C.entrances is not None:
            portal = entrance is not None
        else:
            portal = any(direction == d and exit_rule.is_exit(flags) and targets and all(t not in rooms and t not in C.bridges and t not in C.traps for t in targets)
                         for direction, targets, flags in r["exits"])
        face = portal_face(C, r, letter, entrance) if portal and entrance is not None else None
        if r["sides"][idx] != "C" and not portal:
            continue
        walked = False
        for direction, targets, flags in r["exits"]:
            if direction == d and exit_rule.is_exit(flags) and "CLIMB" not in flags:
                for t in targets:
                    tr = rooms.get(t) or C.bridges.get(t)
                    if tr is not None and rects_meet(r["rect"], tr["rect"]):
                        walked = True
        if walked or (i, letter) in C.open_side_letters:
            continue
        ex, ny = SIDE_VEC[letter]
        ox = r["cx"] + ex * (r["w"] / 2.0 + 4.0) / 16.0
        oy = r["cy"] + ny * (r["h"] / 2.0 + 4.0) / 16.0
        o = index.at(ox, oy)
        if o is not None and o["id"] == i:
            continue
        if o is None:
            blocker = all_rect_index.at(ox, oy)
            if blocker is not None and blocker["id"] != i:
                continue                                  # a deathtrap or a bridge there: their own features
            if wet_at(C, ox, oy) >= 0.6:
                continue                                  # open water across: no bank wall
        f_here = r["f"]
        if o is not None:
            f_across, key = o["f"], ("pair",) + tuple(sorted((i, o["id"]), key=int))
        else:
            f_across = base_at(C, r["cx"] + ex * (r["w"] / 2.0 + 3.0) / 16.0, r["cy"] + ny * (r["h"] / 2.0 + 3.0) / 16.0)
            key = ("land", i, letter)
            if face is not None:
                # The land across the portal's side over its footprint, not at one point; a cave's mouth is set into a face at least FACE_TOP high.
                f_across = max(face["sample"], face["top"]) if face["raise"] else face["sample"]
        if abs(f_here - f_across) < STEEP_CUT:
            continue
        hi_is_here = f_here >= f_across
        # A cut only where the words or the map say cliff (a room's words, a climb across the side, a portal's face), or where the drop is
        # more than a steep slope can carry in the gap the two plates leave; else the land is a steep natural slope (the user, 2026-10-18,
        # 8260 Mountain Peak: "very peaky rooms", every big floor difference a vertical face round a flat-topped pillar)
        # (and a way up or down between the two rooms across the side: a climb, not a walk -- fix10 round 2, the user, 2026-10-19 at 101787:
        # "Down path supposedly does not let you just walk, you have to climb. like this whole ridge could be a little cliff")
        said = r["words"] or (o is not None and o.get("words")) or face is not None or any(
            direction == d and "CLIMB" in flags for direction, targets, flags in r["exits"]) or (o is not None and any(
            direction in ("up", "down") and o["id"] in targets for direction, targets, flags in r["exits"]))
        if not said:
            ang = math.atan2(ny, ex)
            gap = (r["w"] if ex else r["h"]) / 2.0 - radius_at(p, ang)
            op = plates.get(o["id"]) if o is not None else None
            gap += ((o["w"] if ex else o["h"]) / 2.0 - radius_at(op, ang + math.pi)) if op is not None and op.get("kind") == "blob" else 8.0
            if abs(f_here - f_across) <= CUT_GRADE * max(gap, 0.0):
                continue
        if r["sides"][idx] != "C" and (hi_is_here or o is not None):
            continue                                      # a portal side cuts only into rising land with no room across
        poly, nlow = side_line(r, plates, letter, idx, hi_is_here, plates.get(o["id"]) if o else None, at_side=face is not None)
        near = [plates[k] for k in index.near(r["cx"] + ex * 0.5, r["cy"] + ny * 0.5, 1) if k in plates]
        keep = clearance(near, poly) >= PLATE_CLEAR
        runs, start = [], None
        for k, v in enumerate(keep):
            if v and start is None:
                start = k
            elif not v and start is not None:
                runs.append((start, k))
                start = None
        if start is not None:
            runs.append((start, len(keep)))
        for a0, a1 in runs:
            if a1 - a0 < 6:
                continue
            cuts.append(make_cut(poly[a0:a1], nlow, max(f_here, f_across), min(f_here, f_across), top=not (o is None and not hi_is_here),
                                 foot=not (o is None and hi_is_here), key=key, room=i, other=o["id"] if o else None, side=letter, hi=i if hi_is_here else (o["id"] if o else None),
                                 drop=abs(f_here - f_across), land=o is None, room_side_low=not hi_is_here, why="side" if r["sides"][idx] == "C" else "portal",
                                 face=face_area(r, letter, face, f_here) if face is not None and face["raise"] and not hi_is_here and a0 == runs[0][0] else None,
                                 sample=None if face is None else round(face["sample"], 2)))
    return cuts


def portal_face(C, r, letter, entrance):
    """The face a portal's door is set into on side `letter` of room r (docs/tasks/archive/height-field/entrances.md): the land across sampled over
    the half of its footprint nearest the door (the FACE_SAMPLE quantile of B, not one point: Zaugurz's cell east of 8604 rises at its
    north and falls at its south), the face's top (the door's floor + FACE_TOP) and whether the land must be raised to it (a cave's mouth,
    FACE_ICONS: the land itself is the cliff; a hut or a gate stands on the land as it is)."""
    ex, ny = SIDE_VEC[letter]
    cells = [tuple(c) for c in entrance.get("cells") or []]
    if not cells:
        # No footprint of its own (a model inside the room): the cell across the side.
        cells = [(int(round(r["cell"][0])) + int(ex), int(round(r["cell"][1])) + int(ny))] if r["cell"][0] is not None else []
    xs, ys = [], []
    for cx, cy in cells:
        for a in np.linspace(-0.4, 0.4, 5):
            for b in np.linspace(0.05, 0.5, 4):
                # b: how far from the side towards the far edge of the cell (the near half), a: along the side
                xs.append(cx - ex * (0.5 - b) + (a if ex == 0 else 0.0))
                ys.append(cy - ny * (0.5 - b) + (a if ny == 0 else 0.0))
    samples = [float(v) for v in bases_at(C, xs, ys)] if xs else []         # (base_at() at each, read at once; bake-speed 4c)
    sample = float(np.quantile(samples, FACE_SAMPLE)) if samples else base_at(C, r["cx"] + ex * (r["w"] / 2.0 + 3.0) / 16.0, r["cy"] + ny * (r["h"] / 2.0 + 3.0) / 16.0)
    # Raised only where the land already rises across the side (the rule: a portal side facing rising land is cut back to a face); over a
    # hollow or a drop the model keeps its foot of rock (ModelFooting) and the land stays as it is.
    rising = sample >= r["f"] + STEEP_CUT
    return {"sample": sample, "top": r["f"] + FACE_TOP, "raise": entrance.get("icon") in FACE_ICONS and rising, "cells": cells}


def face_area(r, letter, face, f_here):
    """The land behind a cave's mouth raised to the face's top where it lies lower: a strip from the side into the footprint, whole at the side and
    fading back into the land as it was over FACE_DEEP (a hump, not a block: mode 'max' only raises, so the land above the cave stays as it is,
    the user's "a portal cave's footprint should not level the land above it"); its sides fade too, so its top is no straight line."""
    ex, ny = SIDE_VEC[letter]
    half_len = (r["h"] if ex else r["w"]) / 2.0
    dist = (r["w"] if ex else r["h"]) / 2.0
    i0, j0 = pt_of(r["cx"] + ex * dist / 16.0, r["cy"] + ny * dist / 16.0)
    i1, j1 = pt_of(r["cx"] + ex * (dist + FACE_DEEP) / 16.0, r["cy"] + ny * (dist + FACE_DEEP) / 16.0)
    return make_area("strip", (i0, j0, i1, j1, half_len - 1.0), face["top"], mode="max", weight=8.0, fade=3.0, crest=min(f_here, face["sample"]),
                     room=r["id"], why="portal face")


DOOR_HALF = 2.6                 # units: half the opening a portal's door keeps at the room's floor behind its side (a cave's hole, MOUTH_WIDTH 3.4 at most)
DOOR_DEEP = 4.0                 # units behind the side the opening reaches into the footprint


DOOR_LEAN = 1.6                 # how steeply (rise a unit) a door's niche's cheeks and back lean back from its floor up to the face's top
DOOR_WANDER = 0.9               # units: how far a niche's cheeks wander either way off its half width


def door_point(C, r, letter):
    """Where a portal's door stands on side `letter` of room r, in cells (x east, y north): on the side's line, along it at the middle of the
    entrance's footprint (the client stands a portal's model on its footprint's middle), not the room's: a footprint of two cells set the door
    a cell along from the niche, its front on the face's hump (7401, 71268, 8109, 8743, 2547 buried in entrances_smoke). The niche
    (door_area()) and the stage's door openings (planes_faces.door_openings()) both stand here: bake/edges/door_sites.py door_point(), the one place."""
    from bake.edges.door_sites import door_point as point
    entrance = (C.portal_sides.get((r["id"], letter)) if getattr(C, "portal_sides", None) else None) or {}
    return point((r["cx"] - r["w"] / 32.0, r["cy"] - r["h"] / 32.0, r["w"] / 16.0, r["h"] / 16.0), SIDE_NAME_OF[letter], entrance.get("cells") or [])


def door_area(C, r, letter, f_here):
    """The door's own floor behind a portal's side (the coordinator's adviser, 2026-10-17: "give a side-door cell a small plate at the room's
    floor"): a 'niche' area at the room's floor where the model's opening stands, over the face's hump (a higher weight), so the face has
    its mouth and the door is not set against a wall of land. Its cheeks either side of the door and its back lean back DOOR_LEAN up to the
    face's top and wander DOOR_WANDER (8604 High Ledge: a rect's sides stood as two tall flat cut cheeks). The coarse land is not levelled
    (that made a square shelf)."""
    from bake.edges.door_sites import DOOR_LEAN_INSIDE, out_reach
    ex, ny = SIDE_VEC[letter]
    cx, cy = door_point(C, r, letter)
    ci, cj = pt_of(cx, cy)
    # a door with no footprint of its own (bake/edges/door_sites.py out_reach()): a shallow mouth in the face, its back a wall, not a niche dug into
    # the cell past the side
    entrance = (C.portal_sides.get((r["id"], letter)) if getattr(C, "portal_sides", None) else None) or {}
    cells = entrance.get("cells") or []
    deep = min(DOOR_DEEP, out_reach(cells)[1])
    return make_area("niche", (ci, cj, ex, ny, DOOR_HALF, deep), f_here + 0.05, mode="min", weight=10.0, fade=1.5, room=r["id"], why="portal door",
                     rise=FACE_TOP, lean=DOOR_LEAN if cells else DOOR_LEAN_INSIDE)


def make_area(kind, geom, level, mode="min", weight=6.0, fade=3.0, taper=None, **extra):
    """A soft area. kind 'rect': geom (ci, cj, hx, hy) points / units half extents; kind 'strip': (i0, j0, i1, j1, half_width_units).
    mode 'min': the target is min(B, level); 'max': max(B, level). The weight fades to 0 over `fade` units at the edge."""
    if kind == "rect":
        ci, cj, hx, hy = geom
        reach = max(hx, hy) / UNIT + 3
        bbox = (ci - reach, cj - reach, ci + reach, cj + reach)
    elif kind == "niche":
        ci, cj, ex, ny, half, deep = geom
        reach = (half + deep + DOOR_WANDER + extra.get("rise", 0.0) / DOOR_LEAN) / UNIT + 3
        bbox = (ci - reach, cj - reach, ci + reach, cj + reach)
    else:
        i0, j0, i1, j1, hw = geom
        reach = (hw + extra.get("toe", 0.0)) / UNIT + 3
        bbox = (min(i0, i1) - reach, min(j0, j1) - reach, max(i0, i1) + reach, max(j0, j1) + reach)
    a = {"kind": kind, "geom": tuple(float(x) for x in geom), "level": float(level), "mode": mode, "weight": weight, "fade": fade, "taper": taper, "bbox": bbox}
    a.update(extra)
    return a
