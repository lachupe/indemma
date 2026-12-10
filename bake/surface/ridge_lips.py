"""The lip of a coarse ridge or cliff (FEAT.67, the user 2026-11-05: "make sure there is a drop -- some earthy sharp edge, lip or overhang on top -- and it is
visually impossible to get up there"): just under each room's strip's crest, across the strip, a near-vertical step of LIP_STEP units facing the room (a
cut of cuts.bin, the same mechanism as the cliff cuts: the client draws the face), the crest side held at the crest and the room side LIP_STEP under it.

The heightmap cannot overhang, so the overhang is the pieces': bake/side_bodies.lay_lip() stands tall crags just behind the lip whose visible bulk
reaches over it (a piece has a yaw only, no tilt).

A lip stretch exists only where the land lifts there (a base well under the crest), is dry (no water within LIP_WATER_AT), off every plate (PLATE_CLEAR),
and where the strip's own slope guard leaves the crest (the clear rects of the strip are further than the lift); else it is not cut.
`lip_lines()` is the geometry alone (points and the strip record), `lip_cuts()` filters it by the context's land and makes the cuts."""
from __future__ import annotations

import zlib

import numpy as np

from bake.shared.ctx import point_cell
from bake.shared.noise import value_noise
from bake.surface.surface_cuts import clearance, make_cut
from bake.shared.surface_math import ang_dir
from bake.surface.surface_plates import bases_at, wet_at
from bake.shared.surface_recipe import PLATE_CLEAR, UNIT
from bake.surface.surface_window import CAP_REACH, CREST_AT, SLOPE
from bake.coarse_plan.ridge_raise import RAISE

LIP_STEP = 3.0            # units: the face's height (2-4)
LIP_AT = 0.8              # the lip stands this far along the strip toward its crest (share of the strip's crest_at)
LIP_HALF = 7.0            # units: the lip runs this far either way across the strip from the room's axis (rooms are 16 apart: neighbours' lips meet)
LIP_SAMPLES = 25
LIP_LEAST = 8             # samples: a stretch shorter than this (about 4.5 units) is no lip
LIP_MIN_ALONG = 10.0      # units from the room's middle: never a lip in the room or at its side
LIP_WATER_AT = 4.0        # units along the strip either way of a sample where no water may lie
LIP_LIFT = 1.0            # units: the base lies this far under the lower side (top - LIP_STEP) or the strip lifts too little to hold a step
LIP_TIER = 1.0            # units: a stretch ends where the land's top along it leaves its lowest by more than this (the cut holds one top)
LIP_SEARCH = 2.0          # units: a lip sample looks this far further out along the strip at a time for land that holds the step
LIP_END = 4.0             # units: ... up to this short of the strip's far end
LIP_JUMP = 3.0            # units: a stretch ends where two neighbouring samples' places along the strip differ by more


def lip_lines(ridges, plates, why=None):
    """[{id, ridge, room, pts (LIP_SAMPLES, 2) in points (i, j), nlow (toward the room, in points), crest, dir (east, north), along, avoid, prom}] of every
    coarse ridge/escarpment room strip with a crest. `why` (a dict) counts the strips left out: no plate or crest, too short."""
    why = {} if why is None else why
    out = []
    for ridge in ridges:
        if not ridge.get("coarse"):
            continue
        ex, ny = ang_dir(float(ridge.get("toward", 180)))
        for rid in ridge["rooms"]:
            p = plates.get(rid)
            crest = (ridge.get("crests") or {}).get(rid, ridge.get("crest"))
            if p is None or crest is None:
                why["no plate or crest"] = why.get("no plate or crest", 0) + 1
                continue
            length = float((ridge.get("lengths") or {}).get(rid, ridge.get("cells", 3))) * 16.0 + float((ridge.get("wander") or {}).get(rid, 0.0))
            along = length * LIP_AT * float(ridge.get("crest_at") or CREST_AT)
            if along < LIP_MIN_ALONG:
                why["strip too short"] = why.get("strip too short", 0) + 1
                continue
            t = np.linspace(-LIP_HALF, LIP_HALF, LIP_SAMPLES)
            seed = (zlib.crc32((str(ridge["id"]) + str(rid)).encode()) % 997) * 0.37
            wob = (value_noise(t / 5.0 + seed, np.full(LIP_SAMPLES, seed * 0.13)) - 0.5) * 1.6       # the lip wanders along the strip, never a ruled line
            ln = {"id": "%s/%s" % (ridge["id"], rid), "ridge": ridge["id"], "room": rid, "nlow": (-ex, ny), "crest": float(crest), "dir": (ex, ny),
                  "ci": p["ci"], "cj": p["cj"], "t": t, "d": along + wob, "far": length - LIP_END,
                  "avoid": (ridge.get("avoid") or {}).get(rid, ()), "caps": (ridge.get("caps") or {}).get(rid, ()),
                  "prom": float((ridge.get("proms") or {}).get(rid, 0.0))}
            ln["pts"], ln["off"] = line_at(ln, ln["d"])
            out.append(ln)
    return out


def line_at(ln, d):
    """(pts in points (i, j), off in east / north units from the room's middle) of lip line `ln`'s samples at `d` units out along the strip."""
    ex, ny = ln["dir"]
    t = ln["t"]
    ux = ex * d + (-ny) * t
    uy = ny * d + ex * t
    return np.stack([ln["ci"] + ux / UNIT, ln["cj"] - uy / UNIT], 1), np.stack([ux, uy], 1)


def count(why, key, n=1):
    if n:
        why[key] = why.get(key, 0) + int(n)


def why_text(why):
    """One line of `why` (lip_cuts()): the strips, how many were cut, and what dropped the rest (samples by the first guard each failed)."""
    keys = ["strips", "cut", "no plate or crest", "strip too short", "lift", "prominence", "water", "plate", "clear rect", "no stretch long enough"]
    return ", ".join("%s %d" % (k, why[k]) for k in keys if why.get(k)) or "no strips"


def land_top(ln, base):
    """(top, held) per sample of lip line `ln`: the height the strip's land reaches there, as surface_window.raster_areas lifts it (the crest, but
    never more than SLOPE times the gap to a clear rect -- a mapped room's plate and skirt, an exit's gap -- nor over a room's cap), and whether a
    rect or a cap held it under the crest. The lip is cut at that height, so it stands wherever the land rises, beyond the ways' own clear ground,
    not only where the full crest is reached (bake 8 cut 38 of 449 strips: the clear rects dropped 8,349 samples)."""
    px, py = ln["off"][:, 0] / 16.0, ln["off"][:, 1] / 16.0
    lift = np.maximum(ln["crest"] - base, 0.0)
    limit = np.full(len(base), np.inf)
    if len(ln["avoid"]):
        # every rect at once, samples down and rects across (bake-speed 4c: the same values, a minimum is exact in any order)
        a0, b0, a1, b1 = (np.asarray(v, np.float64)[None, :] for v in zip(*ln["avoid"]))
        x, y = px[:, None], py[:, None]
        gap = np.hypot(np.maximum(np.maximum(a0 - x, x - a1), 0.0), np.maximum(np.maximum(b0 - y, y - b1), 0.0)) * 16.0
        limit = np.minimum(limit, (SLOPE * gap).min(axis=1))
    for dx, dy, floor in ln.get("caps") or ():
        cap = floor + RAISE[1] + SLOPE * np.maximum(np.maximum(np.abs(px - dx), np.abs(py - dy)) * 16.0 - CAP_REACH, 0.0)
        limit = np.minimum(limit, np.maximum(cap - base, 0.0))
    return base + np.minimum(lift, limit), limit < lift


def stretches(ok, top, d=None):
    """[(k, e)]: the runs of `ok` samples, each split where the land's top along it spreads by more than LIP_TIER or (`d`, the samples' places
    along the strip) two neighbours lie more than LIP_JUMP apart."""
    out, k, n = [], 0, len(ok)
    d = np.zeros(n) if d is None else d
    while k < n:
        if not ok[k]:
            k += 1
            continue
        e = k + 1
        while e < n and ok[e] and max(top[k:e + 1]) - min(top[k:e + 1]) <= LIP_TIER and abs(d[e] - d[e - 1]) <= LIP_JUMP:
            e += 1
        out.append((k, e))
        k = e
    return out


def place_line(C, ln):
    """(pts, base, top, held, d) of lip line `ln`: each sample at the first place from its own (`d`) out along the strip, LIP_SEARCH at a time up to
    `far`, where the land it reaches (land_top()) holds the step (LIP_STEP + LIP_LIFT over the base); a sample with none keeps its own place. The
    clear ground of the rooms beside a strip holds its land down near them (trial 4: 7,983 samples), so the lip stands further out, where it rises."""
    d0 = ln["d"]
    pts, off = line_at(ln, d0)
    found = np.zeros(len(d0), bool)
    out = None
    for s in np.arange(0.0, max(ln["far"] - float(np.min(d0)), 0.0) + 1e-6, LIP_SEARCH):
        d = np.minimum(d0 + s, max(ln["far"], float(np.max(d0))))
        p, o = line_at(ln, d)
        # only the samples not yet placed are read (each sample's own: the same values; bake-speed 4c), all at once
        at = np.arange(len(d0)) if out is None else np.flatnonzero(~found)
        base = bases_at(C, *point_cell(p[at, 0], p[at, 1]))
        top, held = land_top(dict(ln, off=o[at]), base)
        good = top - base >= LIP_STEP + LIP_LIFT
        if out is None:
            out = [p.copy(), base, top, held, d.copy()]
        for arr, new in zip(out, (p[at], base, top, held, d[at])):
            arr[at[good]] = new[good]
        found[at[good]] = True
        if found.all():
            break
    return tuple(out)


def lip_cuts(C, ridges, plates, why=None, workers=1, memo=None):
    """(cuts, records): the lip stretches of `ridges` that pass the guards, as cuts (make_cut) and as records for the pieces (world units, y north):
    {"id", "room", "ridge", "a": [x, y], "b": [x, y], "n": [nx, ny] (outward, onto the crest side), "crest", "step"}. `why` (a dict) counts what each
    guard dropped (samples by the first guard they failed, strips with no stretch of LIP_LEAST), for the bake's log (why_text()). Each line is
    independent: with `workers` > 1 and `C` the fork context, the lines run in the pool (bake/shared/ctx.py pmap_shared), in the same order."""
    from bake.shared import ctx
    why = {} if why is None else why
    lines = lip_lines(ridges, plates, why)

    def build(part):
        if workers > 1 and C is ctx.fork_context():
            return ctx.pmap_shared(_line_job, part, workers)
        return [line_cuts(C, ln) for ln in part]
    # `memo(lines, build)`: each line's (cuts, records, why) read back as a piece where its stamp is the same (surface_bake.by_piece())
    parts = memo(lines, build) if memo is not None else build(lines)
    cuts, recs = [], []
    for line_cut, line_recs, line_why in parts:
        cuts.extend(line_cut)
        recs.extend(line_recs)
        for key, n in line_why.items():
            count(why, key, n)
    return cuts, recs


def _line_job(C, shared, ln):
    return line_cuts(C, ln)


def line_cuts(C, ln):
    """(cuts, records, why) of one lip line `ln` (lip_cuts())."""
    why, cuts, recs = {}, [], []
    count(why, "strips")
    pts, base, top, held, d = place_line(C, ln)
    n = len(pts)
    xs, ys = zip(*(point_cell(float(i), float(j)) for i, j in pts))
    ok = top - base >= LIP_STEP + LIP_LIFT
    count(why, "lift", (~ok & ~held).sum())
    count(why, "clear rect", (~ok & held).sum())
    prom = base + ln["prom"] <= ln["crest"]
    count(why, "prominence", (ok & ~prom).sum())
    ok &= prom
    ex, ny = ln["dir"]
    for k in range(n):
        if not ok[k]:
            continue
        for s in (-LIP_WATER_AT, 0.0, LIP_WATER_AT):
            if wet_at(C, xs[k] + ex * s / 16.0, ys[k] + ny * s / 16.0) > 0.05:
                ok[k] = False
                count(why, "water")
                break
    if ok.any():
        near = [C.plate_by_id[q] for q in C.index.near(float(np.mean(xs)), float(np.mean(ys)), 2) if q in C.plate_by_id]
        if near:
            clear = clearance(near, pts) >= PLATE_CLEAR
            count(why, "plate", (ok & ~clear).sum())
            ok &= clear
    for k, e in stretches(ok, top, d):
        if e - k < LIP_LEAST:
            continue
        hi = float(np.min(top[k:e]))
        cuts.append(make_cut(pts[k:e], ln["nlow"], hi, hi - LIP_STEP, top=True, foot=True, key=("lip", ln["id"], k), room=ln["room"], other=None,
                             side=None, hi=None, drop=LIP_STEP, land=True, room_side_low=True, why="lip", face=None, sample=None))
        recs.append({"id": "%s#%d" % (ln["id"], k), "room": ln["room"], "ridge": ln["ridge"], "a": [round(xs[k] * 16.0, 2), round(ys[k] * 16.0, 2)],
                     "b": [round(xs[e - 1] * 16.0, 2), round(ys[e - 1] * 16.0, 2)], "n": [round(ex, 4), round(ny, 4)], "crest": round(hi, 2),
                     "step": LIP_STEP})
    count(why, "cut" if recs else "no stretch long enough")
    return cuts, recs, why
