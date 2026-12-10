"""The surface's one tile: its digest (the quick cache) and its solve (tile_job()).

Moved verbatim from tools/surface_bake.py (docs/tasks/optimize/PLAN.md B5), which re-exports every name."""
from __future__ import annotations

import hashlib
import os
import time

import numpy as np

from bake.shared import ctx
from bake.shared.noise import smoothstep
from bake.surface_blades import unblade
from bake.shared.surface_recipe import BLADE_DROP
from bake.shared.surface_math import blur, circle_extreme, nearest_value
from bake.shared.surface_recipe import COVER_OVER_COR, COVER_RISE, COVER_RISE_COR, SADDLE_BLUR, SADDLE_REACH, SADDLE_T, SADDLE_W
from bake.shared.surface_pieces import unwrap
from bake.surface_solve import quick_solve, release_solve
from bake.surface_window import raster_areas, raster_corridors, raster_cuts, raster_plates, raster_summits, tension_window, window_B


# =============================================================================================================================
# One tile
# =============================================================================================================================
VERSION = "surface-6"


def _value_bytes(value):
    # an object's whole dict as surface_resume reads a value (canonical(): a set by its members, an array by its bytes), so that a field
    # the hand list of surface-4 left out (a bridge's "along" and "under", a plate's "w"/"h"/"order"/"cls", an area's "wander") counts
    from bake.shared.surface_resume import _pickled
    return _pickled(value)


def tile_digest(C, win, idx, B, mode, wet=None, T=None):
    """A hash of everything a tile's solution depends on (SS-2): the code tile_job() runs (bake.shared.manifest.code_key(), the import graph of
    this module: every recipe constant, unblade, the rasters), its window and mode, the fork context's scalars, its land B, its wet and
    tension, and the whole of each constraint object it reads, the covers' floors, the mountain's share over it and the river courses
    near it (river_distance's own test)."""
    from bake.shared import manifest
    y0, y1, x0, x1 = win
    h = hashlib.sha256()

    def put(chunk):
        h.update(b"%d\0" % len(chunk))
        h.update(chunk)

    put(repr((VERSION, manifest.code_key("bake.surface_tile", stop=manifest.NO_BYTES), win, mode, C.detail, getattr(C, "box", None), getattr(C, "rows", None),
              getattr(C, "columns", None))).encode())
    for array in (B, wet, T):
        put(b"none" if array is None else array.dtype.str.encode() + repr(array.shape).encode() + np.ascontiguousarray(array).tobytes())
    mountain = getattr(C, "mountain", None)
    put(b"no mountain" if mountain is None else np.ascontiguousarray(mountain.share_block(y0, y1, x0, x1)).tobytes())
    for kind in ("plates", "corridors", "cuts", "areas", "summits", "covers"):
        put(kind.encode())
        objects = getattr(C, kind)
        for k in idx[kind]:
            put(_value_bytes(objects[k]))
            if kind == "covers":
                put(repr(float(C.cover_floor[k])).encode())
    if idx["plates"]:
        rivers = [rv for rv in (getattr(C, "rivers", None) or ())
                  if not (rv["bbox"][2] < x0 - 4 or rv["bbox"][0] > x1 + 3 or rv["bbox"][3] < y0 - 4 or rv["bbox"][1] > y1 + 3)]
        put(_value_bytes(rivers))
    return h.hexdigest()


def tile_job(job):
    """job: (ty, tx, (y0, y1, x0, x1) window, {kind: [indices]}, mode). Returns (ty, tx, window, h float32, ch, cv, stats, held: the core's
    held points, held_core()).
    With C.kept_tiles ({key: piece bytes}, surface_bake.solve_all()) a release tile's stats carry its inputs' `digest` and `cached`."""
    C = ctx.fork_context()                  # a pool job: the context its forked process inherited
    ty, tx, win, idx, mode = job
    y0, y1, x0, x1 = win
    H, W = y1 - y0, x1 - x0
    t_start = time.time()
    B, wet, det = window_B(C, y0, y1, x0, x1)
    T = tension_window(C, y0, y1, x0, x1, wet)
    cache_file = None
    digest = None
    kept = getattr(C, "kept_tiles", None)
    if kept is not None and mode == "release":
        # FEAT.517 B1: the tile is a piece of the store (kind surface_tile, key "ty/tx"), stamped with the hash of everything it reads
        # (tile_digest(), bake/shared/surface_pieces.py); a tile whose inputs hash the same is read back, any other is solved. A piece hash, never a tolerance or an area.
        digest = tile_digest(C, win, idx, B, mode, wet, T)
        data = unwrap(kept.get(tile_key(ty, tx)), digest)
        if data is not None:
            got = decode_tile(data)
            if got[0] == tuple(win) and got[1].shape == (H, W):
                return ty, tx, win, got[1], got[2], got[3], {"tile": [ty, tx], "points": H * W, "cached": True, "digest": digest,
                                                             "seconds": round(time.time() - t_start, 2)}, got[4]
    if getattr(C, "cache_dir", None) and mode == "quick":
        digest = tile_digest(C, win, idx, B, mode, wet, T)
        cache_file = os.path.join(C.cache_dir, "tile_%d_%d.npz" % (ty, tx))
        try:
            with np.load(cache_file) as z:
                if str(z["digest"]) == digest:
                    return ty, tx, win, z["h"], z["ch"], z["cv"], {"tile": [ty, tx], "points": H * W, "cached": True, "seconds": round(time.time() - t_start, 2)}, z["held"]
        except (OSError, ValueError, KeyError):
            pass
    owner, pvalue, sdmin, near_v = raster_plates(C, win, idx["plates"], B, wet)
    hard = owner >= 0
    cover_any = np.zeros((H, W), bool)
    for k in idx["covers"]:
        i0_, i1_, j0_, j1_ = C.covers[k]
        a_, b_, c_, d_ = max(i0_ - x0, 0), min(i1_ - x0, W), max(j0_ - y0, 0), min(j1_ - y0, H)
        if a_ < b_ and c_ < d_:
            cover_any[c_:d_, a_:b_] = True
    # Root C (review 2026-10-18 point 6): between held plates the land is a thin plate, not a membrane. A membrane pinned at small
    # discs (high T: rock, the wet of a river) makes a cone on each plate; low tension there gives a ramp or a saddle between them.
    near_plate = smoothstep(SADDLE_REACH, SADDLE_REACH * 0.4, np.where(np.isfinite(sdmin), sdmin, 1e9)) * cover_any
    T = T + (np.minimum(T, SADDLE_T) - T) * near_plate
    # ... and the land between them tends to the floors round it (a floor field: the plates' floors spread out, normalised), not to the
    # base land under the old blocks, which a story's raised floors stand far over
    pm = hard.astype(np.float64)
    pv0 = np.where(hard, pvalue, 0.0)
    fw = blur(pm, SADDLE_BLUR, 2)
    floor_field = blur(pv0, SADDLE_BLUR, 2) / np.maximum(fw, 1e-9)
    ctarget, ccentre = raster_corridors(C, win, idx["corridors"], owner)
    cor = ~np.isnan(ctarget)
    held = held_core(C, ty, tx, win, owner, ctarget)
    # the detail (swell, crest) fades to nothing at the plates and the corridors and is whole 6 units off them (surface.md 2.1), so the slope between two
    # plates is the solve's and no noise stands on a plate's rim
    dist_cor = np.full(B.shape, 8.0)
    for k in (3, 2, 1):
        dist_cor[circle_extreme(cor.astype(np.float64), k, True) > 0] = 2.0 * k
    dist_cor[cor] = 0.0
    fade = smoothstep(0.0, 6.0, np.minimum(np.maximum(sdmin, 0.0), dist_cor))
    B = B - det * (1.0 - fade)
    ch, cv, tw, tt = raster_cuts(C, win, idx["cuts"], owner, ctarget, B)
    asw, ast, araise = raster_areas(C, win, idx["areas"], B, modes=True)
    ssw, sst = raster_summits(C, win, idx["summits"], B, np.where(cover_any & (fw > 0.02), floor_field, B))
    sw = np.zeros((H, W))
    st = np.zeros((H, W))                                    # targets as residuals over B
    shoulder = (owner < 0) & (sdmin > 0) & (sdmin <= 2.5) & ~np.isnan(near_v)
    sw[shoulder] = 3.0
    st[shoulder] = near_v[shoulder] - B[shoulder]
    m = asw > 0
    sw[m] = np.maximum(sw[m], asw[m])
    st[m] = ast[m] - B[m]
    m = tw > 0
    sw[m] = tw[m]
    st[m] = tt[m] - B[m]
    m = ssw > 0
    sw[m] = np.maximum(sw[m], ssw[m])
    st[m] = sst[m] - B[m]
    m = cover_any & (fw > 0.02) & (sw == 0)
    sw[m] = SADDLE_W
    st[m] = floor_field[m] - B[m]
    sw[cor] = 100.0
    st[cor] = ctarget[cor] - B[cor]
    sw[hard] = 0.0
    hv = np.where(hard, pvalue - B, 0.0)
    # quick: fixed values
    fixed = hard | cor | (tw > 0) | (ssw > 0) | (asw >= 4.0)
    fval = np.where(hard, hv, np.where(sw > 0, st, 0.0))
    stats = {"tile": [ty, tx], "points": H * W, "plates": len(idx["plates"]), "corridors": len(idx["corridors"]), "cuts": len(idx["cuts"])}
    rq = quick_solve(fixed, fval, ch, cv)
    r = rq
    if mode == "release":
        edge = np.zeros((H, W), bool)
        bw = 2
        if y0 > 0:
            edge[:bw, :] = True
        if y1 < C.rows:
            edge[-bw:, :] = True
        if x0 > 0:
            edge[:, :bw] = True
        if x1 < C.columns:
            edge[:, -bw:] = True
        edge &= ~hard
        hard2 = hard | edge
        hv2 = np.where(edge, rq, hv)
        r, used, rel = release_solve(hard2, hv2, sw, st, T, ch, cv, rq)
        stats["cg"] = used
        stats["residual"] = rel
    h = B + r
    # the constraints re-applied: plates exact; the land under a room's old block within half a unit of the floors round it; corridors within 0.1
    pv = np.where(hard, pvalue, np.nan)
    pv = np.where(cor, np.where(np.isnan(pv), ctarget, pv), pv)
    cover = np.zeros((H, W), bool)
    cover_floor = np.full((H, W), -np.inf)
    for k in idx["covers"]:
        i0, i1, j0, j1 = C.covers[k]
        a, b, c, d = max(i0 - x0, 0), min(i1 - x0, W), max(j0 - y0, 0), min(j1 - y0, H)
        if a < b and c < d:
            cover[c:d, a:b] = True
            cover_floor[c:d, a:b] = np.maximum(cover_floor[c:d, a:b], C.cover_floor[k])
    if cover.any() and not hard.all():
        hi = circle_extreme(np.where(np.isnan(pv), -1e9, pv), 5, True)
        lo = circle_extreme(np.where(np.isnan(pv), 1e9, pv), 5, False)
        # An area that only lowers the land (a river's banks, a gorge's bed, a deathtrap, open water) keeps the upper bound: no fin stands
        # in it over the floors round it (review 12a: 7650/7720, 86 on the river's line between two waters at 81.1); it skips the lower one.
        # An area that raises the land (a ridge) keeps the lower bound and skips the upper.
        lowers = circle_extreme(np.where((asw > 0) & ~araise, 1.0, 0.0), 2, True) > 0
        raises = circle_extreme(np.where(araise, 1.0, 0.0), 2, True) > 0
        ok = cover & ~(tw > 0)
        # ... and no higher than the NEAREST plate or corridor point allows (review 12a: a climbing corridor's high end within the reach let the
        # land beside its low part stand as a fin over the floors; the land beside a corridor rises from it at most COVER_RISE a unit)
        near = nearest_value(pv, 6, ch, cv, kind=cor & ~hard)
        # beside a walked corridor (its nearest point a corridor's) the land rises COVER_RISE_COR a unit and COVER_OVER_COR at most over it
        # (height/surface3: 7721, the land 4-5 points off a walk climbing the hill over it); off a plate COVER_RISE as before
        rise = np.where(near[2], np.minimum(0.5 + COVER_RISE_COR * near[1], COVER_OVER_COR), 0.5 + COVER_RISE * near[1])
        # never under the highest floor of the rooms within two points + 0.5 (the fin's own measure): the cap takes fins off, it digs no pits
        floors_near = circle_extreme(cover_floor, 2, True)
        cap = np.minimum(hi + 0.5, np.maximum(near[0] + rise, floors_near + 0.5))
        h = np.where(ok & (hi > -1e8) & ~raises, np.minimum(h, cap), h)
        h = np.where(ok & (lo < 1e8) & ~lowers, np.maximum(h, lo - 0.5), h)
    if getattr(C, "mountain", None) is not None:
        from bake.mountain.field import BLADE_EXTRA
        h = unblade(h, hard | cor | (ssw > 0) | araise, drop=BLADE_DROP + BLADE_EXTRA * C.mountain.share_block(y0, y1, x0, x1))
    else:
        h = unblade(h, hard | cor | (ssw > 0) | araise)
    h = np.where(hard, pvalue, h)
    h[cor] = np.clip(h[cor], ctarget[cor] - 0.05, ctarget[cor] + 0.05)       # the contract says 0.1 between the modes, and float16 takes a step more
    stats["seconds"] = round(time.time() - t_start, 2)
    h = h.astype(np.float32)
    if cache_file:
        os.makedirs(C.cache_dir, exist_ok=True)
        tmp = cache_file + ".tmp.npz"
        np.savez(tmp, digest=np.array(digest), h=h, ch=ch, cv=cv, held=held)
        os.replace(tmp, cache_file)
    if digest is not None and kept is not None:
        stats["digest"] = digest
    return ty, tx, win, h, ch, cv, stats, held


def held_core(C, ty, tx, win, owner, ctarget):
    """The held points of a tile's core (uint8: 1 a plate's blob, 2 a walked corridor's point, 0 elsewhere) from its plates' owner raster
    and its corridors' targets: what unblade_all() and the crags keep (surface_blades.held_points() assembles them)."""
    y0, y1, x0, x1 = win
    held = np.where(owner >= 0, 1, np.where(~np.isnan(ctarget), 2, 0)).astype(np.uint8)
    cy0, cy1 = ty * ctx.CORE, min((ty + 1) * ctx.CORE, C.rows)
    cx0, cx1 = tx * ctx.CORE, min((tx + 1) * ctx.CORE, C.columns)
    return np.ascontiguousarray(held[cy0 - y0:cy1 - y0, cx0 - x0:cx1 - x0])


# =============================================================================================================================
# The tile as a piece (FEAT.517 B1, bake/shared/surface_pieces.py): kind TILE, key "ty/tx", wrapped with tile_digest()
# =============================================================================================================================
def tile_key(ty, tx):
    return "%d/%d" % (ty, tx)


def encode_tile(win, h, ch, cv, held):
    """A solved tile's result bytes: its window and shapes, then h (float32), ch and cv (bool) and its core's held points (uint8) raw,
    little-endian; the same tile is the same bytes."""
    y0, y1, x0, x1 = (int(v) for v in win)
    head = np.array([y0, y1, x0, x1, ch.shape[0], ch.shape[1], cv.shape[0], cv.shape[1], held.shape[0], held.shape[1]], "<i8").tobytes()
    return b"".join((head, np.ascontiguousarray(h, "<f4").tobytes(), np.ascontiguousarray(ch, bool).tobytes(),
                     np.ascontiguousarray(cv, bool).tobytes(), np.ascontiguousarray(held, np.uint8).tobytes()))


def decode_tile(data):
    """(window, h, ch, cv, held) of encode_tile()'s bytes."""
    y0, y1, x0, x1, chr_, chc, cvr, cvc, hr, hc = (int(v) for v in np.frombuffer(data, "<i8", 10, 0))
    at = 80
    H, W = y1 - y0, x1 - x0
    h = np.frombuffer(data, "<f4", H * W, at).reshape(H, W).astype(np.float32)
    at += 4 * H * W
    ch = np.frombuffer(data, bool, chr_ * chc, at).reshape(chr_, chc).copy()
    at += chr_ * chc
    cv = np.frombuffer(data, bool, cvr * cvc, at).reshape(cvr, cvc).copy()
    at += cvr * cvc
    held = np.frombuffer(data, np.uint8, hr * hc, at).reshape(hr, hc).copy()
    return (y0, y1, x0, x1), h, ch, cv, held
