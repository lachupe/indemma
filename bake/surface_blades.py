"""The surface's whole-grid passes: blades and fins, the held points, notched ledges, crags, distance helpers.

Moved verbatim from tools/surface_bake.py (docs/tasks/optimize/PLAN.md B5), which re-exports every name."""
from __future__ import annotations

import math
import time

import numpy as np

from bake import ctx, land_mask, native, surface_pieces
from bake.ctx import _pool
from bake.grid import FINE
from bake.mountain import value_noise
from bake.noise import smoothstep
from bake.surface_math import _shift2, blur, circle_extreme, east_units, north_units
from bake.surface_paint import paint_classes_cells
from bake.surface_recipe import BLADE_DROP, BLADE_WIDTH, UNIT
from bake.surface_window import raster_corridors, raster_plates, window_B, window_of


def _native_blades(h, drop, ways, width, m, least, keep):
    """Whether surface_kernels.cpp can run unblade(): the shapes and reaches the kernel reads (else the loop below runs)."""
    H, W = h.shape
    if keep.shape != h.shape or (least is not None and least.shape != h.shape):
        return False
    if isinstance(drop, np.ndarray) and drop.shape != (H - 2 * m, W - 2 * m):
        return False
    return all((w[2] if len(w) > 2 else width) <= m for w in ways)


def _unblade_native(lib, h, keep, drop, width, rounds, ways, least, threads):
    """unblade()'s rounds in surface_kernels.cpp: the same doubles in the same order, threaded over rows (any count, the same bytes)."""
    H, W = h.shape
    m = width
    ch, cw = H - 2 * m, W - 2 * m
    keep_c = np.ascontiguousarray(keep != 0, np.uint8)
    drop_c = np.ascontiguousarray(drop, np.float64) if isinstance(drop, np.ndarray) else np.array([float(drop)], np.float64)
    least_c = None if least is None else np.ascontiguousarray(least, np.float64)
    wa = np.array([[w[0], w[1], w[2] if len(w) > 2 else width] for w in ways], np.int64)
    target = np.empty((ch, cw), np.float64)
    move = np.empty((ch, cw), np.uint8)
    n = threads or native.threads()
    for _ in range(rounds):
        lib.surface_unblade_round(H, W, m, native.ptr(h), native.ptr(keep_c), native.ptr(drop_c), drop_c.size,
                                  native.ptr(least_c) if least_c is not None else None, len(wa), native.ptr(wa), native.ptr(target),
                                  native.ptr(move), n)
        if lib.surface_unblade_apply(H, W, m, native.ptr(h), native.ptr(target), native.ptr(move), n) == 0:
            break
    return h


def unblade(h, keep, drop=BLADE_DROP, width=BLADE_WIDTH, rounds=4, ways=((0, 1), (1, 0)), least=None, threads=1):
    """No land strip a few points wide between two cuts or drops (the user, 2026-10-18, the blades in the 8698 / 8087 gorge): a point that
    stands more than `drop` over the land on both sides within `width` points along a row or a column (`ways`; the global pass after the
    water, unblade_all(), both diagonals too) goes down to the higher of the two sides (the two faces merge into one). `keep` (plates,
    corridors, summits, ridges) is never moved; `least` (an array, or None) is the lowest a point may go (a bank over its water). `threads`: the C++ kernel's (surface_kernels.cpp), 1 in
    a tile (the pool is the parallelism there); the bytes never depend on it."""
    H, W = h.shape
    m = width
    if H <= 2 * m or W <= 2 * m:
        return h
    h = h.astype(np.float64).copy()
    if isinstance(drop, np.ndarray):
        drop = drop[m:H - m, m:W - m]       # a drop a point (the mountains allow more: bake/mountain.py BLADE_EXTRA)
    lib = native.surface() if _native_blades(h, drop, ways, width, m, least, keep) else None
    if lib is not None:
        return _unblade_native(lib, h, keep, drop, width, rounds, ways, least, threads)
    for _ in range(rounds):
        c = h[m:H - m, m:W - m]
        target = np.full(c.shape, np.inf)
        for way in ways:
            dy, dx = way[0], way[1]
            reach = way[2] if len(way) > 2 else width
            left = np.full(c.shape, np.inf)
            right = np.full(c.shape, np.inf)
            for k in range(1, reach + 1):
                left = np.minimum(left, h[m - k * dy:H - m - k * dy, m - k * dx:W - m - k * dx])
                right = np.minimum(right, h[m + k * dy:H - m + k * dy, m + k * dx:W - m + k * dx])
            blade = (c - left > drop) & (c - right > drop)
            target = np.where(blade, np.minimum(target, np.maximum(left, right) + 0.25), target)
        if least is not None:
            target = np.maximum(target, least[m:H - m, m:W - m])
        move = np.isfinite(target) & ~keep[m:H - m, m:W - m] & (target < c - 1e-6)
        if not move.any():
            break
        c[move] = target[move]
    return h


GLOBAL_BLADE_DROP = 4.0         # the global pass (unblade_all()): the census's blade (tools/shape_checks.py blade_census(), width 2)
GLOBAL_BLADE_WIDTH = 2
# (dy, dx, points): the same reach in units every way -- two points along a row or a column, one along a diagonal (2.8 units): two
# diagonal points (5.7 units) took the crest of a smooth ridge of 35 degrees for a blade, and let down round by round it wore away
BLADE_WAYS = ((0, 1, 2), (1, 0, 2), (1, 1, 1), (1, -1, 1))
FIN_WAYS = ((0, 1, 3), (1, 0, 3), (1, 1, 2), (1, -1, 2))   # the water fins' reach: the census's at width 3 (M1 round 2; was BLADE_WAYS, 2 and 1)
BLADE_BANK = 0.12               # a point beside the water goes no lower than its water's level and this (water_bake's BANK_OVER)


def _keep_job(job):
    """The held points of one tile's core (unblade_all()): its plates' blobs and its walked corridors."""
    C = ctx.fork_context()                  # a pool job: the context its forked process inherited
    ty, tx = job
    y0, y1, x0, x1 = window_of(C, ty, tx)
    idx = C.reg.get((ty, tx), {"plates": [], "corridors": []})
    B, wet, _det = window_B(C, y0, y1, x0, x1)
    owner = raster_plates(C, (y0, y1, x0, x1), idx["plates"], B, wet)[0]
    ctarget = raster_corridors(C, (y0, y1, x0, x1), idx["corridors"], owner)[0]
    from bake.surface_tile import held_core
    cy0, cx0 = ty * ctx.CORE, tx * ctx.CORE
    held = held_core(C, ty, tx, (y0, y1, x0, x1), owner, ctarget)
    return cy0, cy0 + held.shape[0], cx0, cx0 + held.shape[1], held


def held_points(C, workers):
    """The plates' blobs (1) and the walked corridors (2) over the whole grid (uint8 rows x columns, 0 elsewhere), each active tile's core
    from its rasters: the cores the tile solve gave (C.tile_held, surface_tile.held_core(), read back with a tile piece; taken and
    cleared here), the others rastered again (_keep_job())."""
    keep = np.zeros((C.rows, C.columns), np.uint8)
    given = vars(C).pop("tile_held", None) or {}
    left = [t for t in C.active if t not in given]
    for ty, tx in C.active:
        if (ty, tx) in given:
            held = given[(ty, tx)]
            cy0, cx0 = ty * ctx.CORE, tx * ctx.CORE
            keep[cy0:cy0 + held.shape[0], cx0:cx0 + held.shape[1]] = held
    if left:
        with _pool(workers) as pool:
            for cy0, cy1, cx0, cx1, held in pool.imap(_keep_job, left, chunksize=4):
                keep[cy0:cy1, cx0:cx1] = held
    return keep


BLADE_PLATE_SKIRT = 2           # points round a plate the blade pass leaves (8698 on its spur over the gorge stood as a pillar)
BLADE_WALK_SKIRT = 1            # ... and round a walked corridor's point (the walk's grade)


def blade_skirt(held):
    """The held points and the land round them the blade pass leaves (BLADE_PLATE_SKIRT, BLADE_WALK_SKIRT)."""
    plates = circle_extreme((held == 1).astype(np.float32), BLADE_PLATE_SKIRT, True) > 0
    walks = circle_extreme((held == 2).astype(np.float32), BLADE_WALK_SKIRT, True) > 0
    return plates | walks


def unblade_all(C, h, label, levels, workers, say, keep=None, pieces=None):
    """The blades and fins left once the land is whole (look9, review 2026-10-18 point 23): the tiles' unblade() sees rows and columns
    inside a tile before the borders, the rivers and the water carve the land, so thin strips stood on beside the water's banks and across
    the diagonals (the census: 21102 blade points of width 2 on c72a7c9d, 758 water fins). Over the whole grid, along rows, columns and
    both diagonals: a point more than GLOBAL_BLADE_DROP over the walked surface (the water's level over its points) on both sides within
    GLOBAL_BLADE_WIDTH points goes down to the higher side, never under a water beside it (its level + BLADE_BANK), never a plate, a
    walked corridor or the water itself; then the water fins (_fins()). In place; returns the count moved.

    Band by band (512 rows, in order: a band reads the walked surface the band before left in its margin): the held skirt, the least, the
    blades and the fins of a band's rows, each a function of the band's rows and a few rows round them (_blade_band()). `pieces`
    (surface_pieces.Pieces): each band is a piece (kind BLADE, key its first row) of the hash of what it reads: a band whose inputs hash
    the same takes its rows from the piece (FEAT.517 B1)."""
    t = time.time()
    rows, columns = h.shape
    if keep is None:
        keep = held_points(C, workers)
    wet = np.zeros((rows, columns), bool) if label is None else (label > 0)
    lev = np.full((rows, columns), -np.inf, np.float32)
    if label is not None:
        lev[wet] = levels[label[wet]] if levels is not None else h[wet]
    # the walked surface: the water's level over its points
    surf = np.where(wet, np.maximum(h, lev), h).astype(np.float32)
    moved = fins = made = 0
    band = 512
    kept, code = (pieces.kept(surface_pieces.BLADE), surface_pieces.code_of("bake.surface_blades")) if pieces is not None else (None, None)
    for j0 in range(0, rows, band):
        j1 = min(j0 + band, rows)
        # the rows a band reads: the blades' window and its margin (GLOBAL_BLADE_WIDTH), the skirt's radius round the held points, the
        # fins' reach (FIN_WAYS), and the least's one row each way (round the grid's ends, as np.roll took it)
        u0, u1 = max(j0 - _BAND_READ, 0), min(j1 + _BAND_READ, rows)
        a, b = max(j0 - GLOBAL_BLADE_WIDTH, 0), min(j1 + GLOBAL_BLADE_WIDTH, rows)
        ring = [(a - 1) % rows, b % rows]
        drop = GLOBAL_BLADE_DROP
        if getattr(C, "mountain", None) is not None:
            from bake.mountain import BLADE_EXTRA
            drop = GLOBAL_BLADE_DROP + BLADE_EXTRA * C.mountain.share_block(a, b, 0, columns)
        key = digest = got = None
        if kept is not None:
            hx = surface_pieces.Hasher(code, rows, columns, j0, j1, u0, u1, ring)
            for part in (h[u0:u1], surf[u0:u1], keep[u0:u1], wet[u0:u1], lev[u0:u1], lev[ring], np.asarray(drop, np.float64)):
                hx.array(part)
            digest, key = hx.hexdigest(), str(j0)
            got = surface_pieces.unwrap(kept.get(key), digest)
        if got is not None:
            counts = np.frombuffer(got, "<i8", 2, 0)
            n = (j1 - j0) * columns
            h[j0:j1] = np.frombuffer(got, "<f4", n, 16).reshape(j1 - j0, columns)
            surf[j0:j1] = np.frombuffer(got, "<f4", n, 16 + 4 * n).reshape(j1 - j0, columns)
            moved, fins = moved + int(counts[0]), fins + int(counts[1])
            pieces.live_key(surface_pieces.BLADE, key)
            continue
        m_, f_ = _blade_band(h, surf, keep, wet, lev, drop, j0, j1, workers)
        moved, fins = moved + m_, fins + f_
        if kept is not None:
            made += 1
            pieces.put(surface_pieces.BLADE, key, surface_pieces.wrap(digest, np.array([m_, f_], "<i8").tobytes()
                                                                      + np.ascontiguousarray(h[j0:j1], "<f4").tobytes()
                                                                      + np.ascontiguousarray(surf[j0:j1], "<f4").tobytes()))
    say("  blades: %d points let down over the whole land (rows, columns, diagonals; width %d, drop %.1f), %d water fins, in %.1fs%s" % (
        moved, GLOBAL_BLADE_WIDTH, GLOBAL_BLADE_DROP, fins, time.time() - t, "" if kept is None else " (%d bands computed, the rest read back as pieces)" % made))
    return moved + fins


_BAND_READ = GLOBAL_BLADE_WIDTH + 2 + 3        # rows round a band its skirt (radius 2 past the blades' margin) and its fins (reach 3) read


def _blade_band(h, surf, keep, wet, lev, drop, j0, j1, workers):
    """unblade_all()'s band of rows j0..j1, in place on h and surf: (blade points moved, fin points)."""
    rows, columns = h.shape
    m = GLOBAL_BLADE_WIDTH
    a, b = max(j0 - m, 0), min(j1 + m, rows)
    # the held points and their skirt over a..b (blade_skirt(), from the held rows round them: the window's edges replicate as the grid's)
    s0, s1 = max(a - BLADE_PLATE_SKIRT, 0), min(b + BLADE_PLATE_SKIRT, rows)
    skirt = blade_skirt(keep[s0:s1])[a - s0:b - s0]
    # the least a point may go: the highest water level round it + BLADE_BANK (np.roll's rows round the grid's ends, as before)
    lv = lev[np.arange(a - 1, b + 1) % rows]
    least = np.full((b - a, columns), -np.inf, np.float32)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            least = np.maximum(least, np.roll(lv[1 - dy:1 - dy + (b - a)], dx, 1))
    least = np.where(np.isfinite(least), least + BLADE_BANK, -np.inf)
    before = surf[a:b].copy()
    out = unblade(surf[a:b], skirt | wet[a:b], drop, m, rounds=2, ways=BLADE_WAYS, least=least, threads=workers).astype(np.float32)
    lo, hi = j0 - a, j1 - a
    changed = out[lo:hi] < before[lo:hi] - 1e-6
    old = h[j0:j1].copy()
    land_mask.write(h, out[lo:hi], changed, win=(j0, j1, 0, columns), keep=(skirt | wet[a:b])[lo:hi])
    moved = h[j0:j1] != old
    surf[j0:j1] = np.where(moved, h[j0:j1], surf[j0:j1])
    return int(changed.sum()), _fins(h, keep, wet, lev, j0, j1)


def _fins(h, keep, wet, lev, j0, j1):
    """The water fins of rows j0..j1, in place on h: a dry strip (not held) with water on both sides of it within GLOBAL_BLADE_WIDTH points,
    along a row, a column or a diagonal, standing more than WATER_FIN_DROP over that water: down to the higher water's level + BLADE_BANK
    (a wall of land in the water, the fins of the 8698 gorge, is a low bank between the two). Each point's own test: the rows round the
    band (the reach) only give the water beside it. Returns the points let down."""
    rows = h.shape[0]
    reach = max(r for _dy, _dx, r in FIN_WAYS)
    f0, f1 = max(j0 - reach, 0), min(j1 + reach, rows)
    wet_w = wet[f0:f1]
    levw = np.where(wet_w, lev[f0:f1], np.nan).astype(np.float32)
    held_now = keep[j0:j1] > 0
    core_wet = wet[j0:j1]
    hb = h[j0:j1]
    fins = 0
    for dy, dx, reach_ in FIN_WAYS:
        for k in range(1, reach_ + 1):
            # the highest water within k points on each side (nan where none)
            left = np.full(levw.shape, np.nan, np.float32)
            right = np.full(levw.shape, np.nan, np.float32)
            for q in range(1, k + 1):
                left = np.fmax(left, _shift2(levw, q * dy, q * dx))
                right = np.fmax(right, _shift2(levw, -q * dy, -q * dx))
            left, right = left[j0 - f0:j1 - f0], right[j0 - f0:j1 - f0]
            both = ~np.isnan(left) & ~np.isnan(right) & ~core_wet & ~held_now
            top = np.fmax(left, right) + BLADE_BANK
            fin = both & (hb > np.fmax(left, right) + WATER_FIN_DROP)
            fins += int(fin.sum())
            land_mask.write(h, np.where(fin, top, hb), fin, win=(j0, j1, 0, hb.shape[1]), keep=held_now | core_wet,
                            floor=np.where(both, top, np.nan))
    return fins


WATER_FIN_DROP = 1.5            # units: a dry strip this much over the water on both sides of it is a water fin (tools/shape_checks.py)

# The ledge notch (look9; ways5 round 4, 5b61aa129: "the shelf stands on the slope as a rib; a real notch needs the bake to cut the land
# under each ledge lane"): under each lane of a ledge's course (bake/steps/ledge_input.gd: GroundLedges.ledge_course() as the client plans it)
# the land is cut down to the tread over NOTCH_FLAT units into the face and rises back to the face over NOTCH_BACK more, so the face
# stands back above the tread and the shelf lies IN it. Only lowers; never a plate or the water.
NOTCH_FLAT = 2.0                # units into the face (from the lane's line) the land lies at the tread
NOTCH_BACK = 2.0                # ... then back up to the face over this, as a wall NOTCH_WALL a unit (the face standing back)
NOTCH_WALL = 4.0
NOTCH_UNDER = 0.1               # the land under the tread by this (GroundLedges.LEDGE_OVER 0.12 over it)
NOTCH_SIDE = 0.6                # units past a lane's two ends the cut runs on, eased out
NOTCH_OUT = 0.6                 # units off the face (from the lane's line outward) it takes too


def notch_ledges(C, h, ledges, held, label, say):
    """NOTCH_*: in place; returns the points lowered."""
    if not ledges:
        return 0
    t = time.time()
    box = C.box
    rows, columns = h.shape
    lowered = 0
    for ledge in ledges:
        course = np.asarray(ledge.get("course", []), np.float64)
        if len(course) < 4:
            continue
        foot, top = course[0], course[-1]
        out = np.array([foot[0] - top[0], foot[2] - top[2]])
        n = float(np.hypot(*out))
        out = out / n if n > 0.01 else np.array([0.0, 1.0])
        lanes = course[1:-1]
        for a, b in zip(lanes[:-1], lanes[1:]):
            pa, pb = np.array([a[0], a[2]]), np.array([b[0], b[2]])
            lo = np.minimum(pa, pb) - (NOTCH_FLAT + NOTCH_BACK + NOTCH_SIDE)
            hi = np.maximum(pa, pb) + (NOTCH_FLAT + NOTCH_BACK + NOTCH_SIDE)
            # world x east = units east; world z south = -north units
            i0 = max(int(math.floor((lo[0] / 16.0 - (box["west"] - 0.5)) * FINE - 0.5)), 0)
            i1 = min(int(math.ceil((hi[0] / 16.0 - (box["west"] - 0.5)) * FINE - 0.5)) + 1, columns)
            j0 = max(int(math.floor(((box["north"] + 0.5) + lo[1] / 16.0) * FINE - 0.5)), 0)
            j1 = min(int(math.ceil(((box["north"] + 0.5) + hi[1] / 16.0) * FINE - 0.5)) + 1, rows)
            if i0 >= i1 or j0 >= j1:
                continue
            x = east_units(box, np.arange(i0, i1))[None, :]
            z = -north_units(box, np.arange(j0, j1))[:, None]
            seg = pb - pa
            L2 = max(float(seg @ seg), 1e-9)
            u = ((x - pa[0]) * seg[0] + (z - pa[1]) * seg[1]) / L2
            uc = np.clip(u, 0.0, 1.0)
            cx, cz = pa[0] + uc * seg[0], pa[1] + uc * seg[1]
            vx, vz = x - cx, z - cz
            into = -(vx * out[0] + vz * out[1])                       # units into the face from the lane's line
            beyond = np.hypot(vx + into * out[0], vz + into * out[1])  # past the lane's ends
            tread = a[1] + uc * (b[1] - a[1]) - NOTCH_UNDER
            want = tread + np.where(into <= NOTCH_FLAT, 0.0, (into - NOTCH_FLAT) * NOTCH_WALL)
            side = 1.0 - smoothstep(0.0, NOTCH_SIDE, beyond)
            inside = (into >= -NOTCH_OUT) & (into <= NOTCH_FLAT + NOTCH_BACK) & (side > 0.0)
            block = h[j0:j1, i0:i1]
            target = block + (want - block) * side
            fixed = held[j0:j1, i0:i1] == 1
            if label is not None:
                fixed |= label[j0:j1, i0:i1] != 0
            free = inside & (target < block - 1e-3) & ~fixed
            # through the one masked write (bake/land_mask.py): the notch's edge left a point of the old land standing (FEAT.517 needles)
            lowered += land_mask.write(h, np.minimum(target, block), free, win=(j0, j1, i0, i1), keep=fixed)["written"]
    say("  ledges: %d notched (%d points cut under their lanes) in %.1fs" % (len(ledges), lowered, time.time() - t))
    return lowered


# Crags (look9, review 2026-10-18 E26a, the user: "mountains right now look very round"): the solve's spline in tension and the broad
# swell left the mountains as domes. Over the stony land between the rooms (the mountains' and the rocks' classes, paint_classes_cells())
# a ridged noise of two scales breaks the steep slopes into ribs and crags with gullies between, most where the land is steep (the
# flatter feet stay smooth: the scree aprons), nothing near a room's cells, a walk, the water or a cut, so no floor, walk or statement moves.
CRAG_MOST = 4.0                 # units: the crags' amplitude on the steepest stony land round the rooms
CRAG_HIGH_MOST = 14.0           # ... and on the high mountains away from them (the Misty Mountains' domes, CRAG_HIGH over the sea)
CRAG_HIGH = (80.0, 150.0)
CRAG_SCALES = ((63.0, 0.8), (21.0, 1.0))   # (wavelength in units, weight); a 9-unit octave (4.5 points) stood up as needles: dropped
CRAG_CREST = 0.35               # the ridged noise's crest rounded over this share of its range (ridge()): a knife edge one point wide was a needle
CRAG_STEEP = (0.25, 0.9)        # the slope (rise a unit) over which the crags grow from a third to whole
CRAG_CLEAR = (6.0, 16.0)        # units from a room's cells, a walk, the water or a cut over which they come in


def _clear_distance(block, margin):
    """Per point the distance (units) to the nearest blocked point by rings of the 4-neighbour dilation, `margin - 1` rings, CRAG_CLEAR[1]
    where none reaches (float32): the loop below, or surface_kernels.cpp's exact distance transform with the loop's own steps."""
    lib = native.surface()
    if lib is not None:
        block_c = np.ascontiguousarray(block, np.uint8)
        out = np.empty(block.shape, np.float32)
        lib.surface_l1_clear(block.shape[0], block.shape[1], native.ptr(block_c), native.ptr(out), margin, CRAG_CLEAR[1], UNIT)
        return out
    dist = np.full(block.shape, CRAG_CLEAR[1], np.float32)
    grown = block.copy()
    dist[grown] = 0.0
    for k in range(1, margin):
        grown = circle_extreme(grown.astype(np.float32), 1, True) > 0
        dist = np.where(grown & (dist >= CRAG_CLEAR[1]), k * UNIT, dist)
    return dist


def ridge(u, soft=CRAG_CREST):
    """1 - |u| for u in [-1, 1], its crest at 0 rounded over `soft` (1 at 0, 0 at +-1): sqrt(u^2 + soft^2) - soft, scaled to reach 1 at |u| = 1."""
    return 1.0 - (np.sqrt(u * u + soft * soft) - soft) / (math.sqrt(1.0 + soft * soft) - soft)


def crag_relief(hb, stony, high, fade, x, z):
    """The crags added to the land `hb` (rows of points): ridged noise (CRAG_SCALES) at world units (x east, z south), its amplitude the stony
    land's (CRAG_MOST) or the high mountains' (CRAG_HIGH_MOST), a third to whole by the slope, faded off the rooms, walks, water and cuts."""
    gy, gx = np.gradient(hb, UNIT)
    # the slope eased over about a cell like the stony weight: read point by point it carried every bump of the land into the crags'
    # amplitude (a third to whole from one point to the next), and the crags stood up as needles one point wide
    steep = blur(smoothstep(CRAG_STEEP[0], CRAG_STEEP[1], np.hypot(gx, gy)), 3, passes=2)
    crag = np.zeros(hb.shape)
    for k, (wave, weight) in enumerate(CRAG_SCALES):
        n = value_noise(x / wave + 17.3 + 5.1 * k, z / wave + 3.7 + 2.3 * k)
        crag += weight * (ridge(2.0 * n - 1.0) ** 2 - 0.42)
    amp = np.maximum(CRAG_MOST * stony, CRAG_HIGH_MOST * high) * (0.33 + 0.67 * steep) * fade
    return amp * crag


def crag_all(C, h, label, cutbits, held, say, pieces=None):
    """The crags over the stony land between the rooms (CRAG_*). In place; returns the points changed. `pieces` (surface_pieces.Pieces): each
    256-row band is a piece (kind CRAG, key its first row) of the hash of what the band reads (its rows of h as the band before left them,
    the stony and room cells, held, wet, cut): a band whose inputs hash the same takes its rows from the piece (FEAT.517 B1)."""
    t = time.time()
    rows, columns = h.shape
    cells, _known = paint_classes_cells(C)
    stony_cells = cells[..., 2].astype(np.float32)
    # the cells a room stands in (its rect), at the fine points
    roomy = np.zeros(stony_cells.shape, bool)
    for r in C.rooms.values():
        w, s_, ww, hh = r["rect"]
        for x in range(int(math.floor(w + 0.5 + 1e-9)), int(math.ceil(w + ww - 0.5 - 1e-9)) + 1):
            for y in range(int(math.floor(s_ + 0.5 + 1e-9)), int(math.ceil(s_ + hh - 0.5 - 1e-9)) + 1):
                cx, cy = x - C.box["west"], C.box["north"] - y
                if 0 <= cy < roomy.shape[0] and 0 <= cx < roomy.shape[1]:
                    roomy[cy, cx] = True
    wet = np.zeros((rows, columns), bool) if label is None else (label > 0)
    cut = (cutbits & 3) > 0 if cutbits is not None else np.zeros((rows, columns), bool)
    band, margin = 256, int(math.ceil(CRAG_CLEAR[1] / UNIT)) + 2
    changed = 0
    kept, code, made = (pieces.kept(surface_pieces.CRAG), surface_pieces.code_of("bake.surface_blades"), 0) if pieces is not None else (None, None, 0)
    for j0 in range(0, rows, band):
        j1 = min(j0 + band, rows)
        a, b = max(j0 - margin, 0), min(j1 + margin, rows)
        cy = np.clip((np.arange(a, b) // FINE), 0, stony_cells.shape[0] - 1)
        cx = np.clip((np.arange(columns) // FINE), 0, stony_cells.shape[1] - 1)
        stony = stony_cells[cy][:, cx]
        high_band = smoothstep(CRAG_HIGH[0], CRAG_HIGH[1], h[a:b].astype(np.float64))
        if not (stony > 0.05).any() and not (high_band > 0.01).any():
            continue
        if kept is not None:
            hx = surface_pieces.Hasher(code, C.box, rows, columns, j0, j1, a, b)
            for part in (h[a:b], stony, roomy[cy][:, cx], held[a:b], wet[a:b], cut[a:b]):
                hx.array(part)
            digest, key = hx.hexdigest(), str(j0)
            got = surface_pieces.unwrap(kept.get(key), digest)
            if got is not None:
                count = int(np.frombuffer(got, "<i8", 1, 0)[0])
                h[j0:j1] = np.frombuffer(got, "<f4", (j1 - j0) * columns, 8).reshape(j1 - j0, columns)
                changed += count
                pieces.live_key(surface_pieces.CRAG, key)
                continue
        # the stony weight eased over about a cell, so no crag field ends on a cell line
        stony = blur(stony, 3, passes=2)
        block = roomy[cy][:, cx] | (held[a:b] > 0) | wet[a:b] | cut[a:b]
        # distance (units) to the nearest blocked point, by rings, up to CRAG_CLEAR[1]
        dist = _clear_distance(block, margin)
        fade = smoothstep(CRAG_CLEAR[0], CRAG_CLEAR[1], dist)
        x = east_units(C.box, np.arange(columns))[None, :]
        z = -north_units(C.box, np.arange(a, b))[:, None]
        add = crag_relief(h[a:b].astype(np.float64), stony, high_band, fade, x, z)[j0 - a:j1 - a]
        live = np.abs(add) > 1e-3
        changed += int(live.sum())
        land_mask.write(h, h[j0:j1] + add, live, win=(j0, j1, 0, columns), keep=((held[j0:j1] > 0) | wet[j0:j1] | cut[j0:j1]))
        if kept is not None:
            made += 1
            pieces.put(surface_pieces.CRAG, key, surface_pieces.wrap(digest, np.array([int(live.sum())], "<i8").tobytes()
                                                                     + np.ascontiguousarray(h[j0:j1], "<f4").tobytes()))
    say("  crags: %d points of the stony land between the rooms broken into crags and gullies (most %.1f) in %.1fs%s" % (
        changed, CRAG_MOST, time.time() - t, "" if kept is None else " (%d bands computed, the rest read back as pieces)" % made))
    return changed
