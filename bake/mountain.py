"""The mountains' shape (proof of concept, branch poc/mountain-shape): one field, baked once, that every reader of the land's
detail takes its mountains from (land_with_detail(), the surface's window_B() and plates, the blade passes, the planes stage's
unknife(); the far land reads it through height.bin, derived from the grid).

The user's idea (2026-10-21): one *mountain share* per point, 0..1, from
  (a) the height above the local valley floor (the land less a wide low envelope of itself): below SHARE_ABOVE[0] a round hill,
      above SHARE_ABOVE[1] a mountain, so lowland hills stay round and a high plateau is not spiky everywhere;
  (b) the area: the terrain of the rooms round it (MOUNTAINS whole, HILLS some), so a lower rise inside mountain country is
      mountain-like too;
eased at its edges and broken by noise (nothing natural follows a cell line or is level over a row). The share drives:
  - ridged multifractal noise (sharp crests, pointed tops), warped so no crest runs straight, its amplitude growing with the height
    above the valley;
  - a concave profile (the upper faces steeper than the feet): the height above the valley raised to a power over its local peak;
  - a cheap erosion: flow accumulation (multiple flow directions) carving gullies by sqrt(area) x slope, and a thermal pass that
    lets down what stands steeper than the scree's angle.
The relief fades to nothing only over what is walked (round 2, 2026-10-22): the stamped rooms' stand areas (the floor the client
stands the room's content on: surface_recipe R0 by the room's class, within its rect) and the corridors along their compass exits,
between the rooms' centres, and the ways into the spaces (a portal's or instance's footprint and its front: bake/doors.py clearance()), a
wandering line WALK_CLEAR cells off them (walked_clearance()); the rest of a room's cell and the land beside
it keep their crags (the fine grid's stamp still lays every rect's floor and bands; the surface and the planes stage hold the plates).
In mountain country (the rooms round it, and the land beside any mountain room: AREA_NEAR) a low rise is mountain-like from
AREA_ABOVE; on it the big ridges and the profile give way to crags standing up as tors (KNOLL_*, CRAG_*), so a 5-10 unit dome beside a
trail is a rocky knoll, not a haystack. The planes stage's base carries the field too, and the walls the rooms' words raise take its crags().

The cliffs (round 3, the user 2026-10-22: "with cliff option"; once world_bake.py --mountain-cliffs, now always): beside a mountain room
standing over the land round it, outside its rect and off the corridors, the land falls away as rock (FALL_*): cliff-sided knolls.
Floors and rects stay where they are.

The spires (round 4, FEAT.95, the user 2026-10-22: "Anything that would make mountains around the trails more spikey?"): beside what is
walked, in mountain country, rock pinnacles stand up in groups (spires(), SPIRE_*), after the erosion so they keep their points, and
the relief comes in nearer the trail (WALK_CLEAR). They only rise and keep off the rooms' rects and what is walked.

Worked on a "mid" grid of MID points a cell (4 units apart; the fine grid is 8 a cell), over the whole box once, then bilinear to
the fine points (MountainField.block()), with a finest octave added there."""
from __future__ import annotations

import math
import time

import numpy as np

from bake.grid import FINE, east_cells, extreme_filter, north_cells, shift
from bake.noise import smoothstep
from bake.noise import value_noise as value_noise_py
from bake.common import env
from bake import native



def value_noise(px, py, threads=None):
    """noise.value_noise() (the reference), threaded in mountain_kernels.cpp on float64 arrays of 4096 points and more."""
    lib = native.mountain()
    if lib is None or not (isinstance(px, np.ndarray) or isinstance(py, np.ndarray)):
        return value_noise_py(px, py)
    px, py = np.broadcast_arrays(np.asarray(px), np.asarray(py))
    if px.dtype != np.float64 or py.dtype != np.float64 or px.size < 4096:
        return value_noise_py(px, py)
    px, py = np.ascontiguousarray(px), np.ascontiguousarray(py)
    out = np.empty(px.shape, np.float64)
    lib.mountain_noise(px.size, native.ptr(px), native.ptr(py), native.ptr(out), threads or native.threads())
    return out


MID = 4                          # points a cell of the mid grid the relief is made on
SHARE_ABOVE = (16.0, 52.0)       # units over the valley floor: a round hill below, a mountain above (round 2: was 24..62)
AREA_ABOVE = (1.0, 6.0)          # ... inside mountain country (the rooms round it) any rise this high becomes mountain-like (was 2..10)
AREA_OF = {"MOUNTAINS": 1.0, "HILLS": 0.45}  # the one owner; not the client's country_image (a shader rock tint, another fact)
VALLEY_RADIUS = 10               # cells: the valley floor is the lowest land within this, eased
PEAK_RADIUS = 6                  # cells: the local peak the profile is measured against
WALK_CLEAR = (0.06, 0.32)        # cells off what is walked (a room's stand, a corridor's tube) over which the relief comes in (round 4: was
                                 # 0.08..0.45; the walls stand nearer the trail)
STAND_MARGIN = 1.5               # units round a room's stand area (surface_recipe R0 by its class, within its rect) kept clear too
WALK_WANDER = (0.2, 0.08)        # cells: the clearance's line wanders this much (two noises, 36 and 13 units)
CORRIDOR_HALF = 0.15             # cells: the half width of a corridor's tube along an exit (surface_recipe WIDTH and its bends)
RIDGE_WAVES = (110.0, 55.0, 28.0, 14.0, 7.0)   # units
RIDGE_GAIN = 0.62
RIDGE_AMP = (10.0, 0.3, 42.0)    # amplitude: least, units per unit above the valley, most
KNOLL_AMP = 7.0                  # units more crag in mountain country (the area share whole) on the low rises (fading out by KNOLL_UNDER
KNOLL_UNDER = (20.0, 50.0)       # units over the valley), standing up as tors: the crags' noise biased upwards by KNOLL_LIFT there
KNOLL_LIFT = 0.25
AREA_NEAR = 1                    # cells: the land this near a mountain room is mountain country ...
AREA_NEAR_SHARE = 0.85           # ... at this area share at least
CRAG_WAVES = (21.0, 10.5, 5.2)   # units: the crags' ridged octaves (tors on the knolls' tops, broken rock on their faces)
CRAG_AMP = 7.0                   # units at a knoll's top where the share is whole
CRAG_TOP = (-2.0, 6.0)           # units over the land's 2-cell mean: the crags grow from the faces (least) to the tops (whole)
CRAG_MEAN = 0.367                # the crags' ridged noise's mean over the world (a constant: every window and tile the same)
ROCK_FALL = 2.0                  # rise a unit: a natural wall's mass going up (planes stage, side strips; round 3) falls away as rock at its
                                 # back and toward the rooms round it, not rounded into a dome by the membrane
ROCK_KNOLL = (0.15, 12.0)        # ... its top rises and falls by [0] of its height over knolls [1] units across (tors, never a level shelf)
ROCK_EDGE = 4.0                  # units the mass's foot wanders either way (the crags' noise): no round cone round a room, no straight line
ROCK_CRAGS = (0.45, 8.0, -0.25)  # ... the crags on it after the solve (rock_crags()): this share of how high it stands over the land round
                                 # it, at most [1] units, digging at most [2] of that
ROCK_MASS = (0.35, 9.0, -0.4)    # a word-rock's mass (planes stage, stand areas): crags on its faces this share of its height, at most
                                 # [1] units, digging at most [2] of that
SPIRE_BAND = (1.0, 2.0, 3.0, 4.0)  # cells off what is walked: the spires rise from [0] to [1] and fade from [2] to [3]: set back from
                                 # the trail, out of its view (the user, 2026-10-23), never on a room's rect (SPIRE_OFF_ROOM)
SPIRE_LOW_NEAR = (1.0, 2.6)       # cells off what is walked: the pinnacles nearest the trail stand lowest (half), whole from [1]
SPIRE_CELL = 34.0                # units: one pinnacle at most in each square this wide, jittered in it (groups with gaps, not a wall)
SPIRE_KEEP = 0.7                 # the share of the squares that hold one
SPIRE_RADIUS = (14.0, 24.0)      # units: a pinnacle's foot, least and most (3 to 6 points of the mid grid either way)
SPIRE_AMP = (40.0, 80.0, 40.0)   # units at a pinnacle's tip: least (on the valley floor), most, by the height over the valley up to [2]
SPIRE_SHARP = 1.25               # the flank's power: over 1 a concave flank to a needle's point, not a dome or a cone
SPIRE_ROUGH = 0.45               # the crags' share in a pinnacle's height (a broken rock, not a smooth spike; the user: "no smooth cones")
SPIRE_LOBE = 0.35                # a pinnacle's foot wanders this share of its radius (buttresses and gullies, not a round cone)
SPIRE_LEDGES = 7                 # ledges up a pinnacle: its height rises in steps with short steep risers (strata, not a smooth flank)
SPIRE_OFF_ROOM = 0.3             # cells off a room's rect over which the spires come in
SPIRE_PROBE = (0.3, 1.5)         # cells off what is walked: the band the report measures (slope, peaks)
TERRACE_STEP = 9.0               # units between two terraces up a mountainside where a region asks for them (bake/regions.py `form`
TERRACE_RISER = 0.35             # terrace): the share of a step that is its riser (the rest a tread, tilted a little); its line wanders
TERRACE_WANDER = 3.0             # this many units with the crags' noise, so no tread is level along a contour
FORM_BLUR = 3                    # cells over which a region's form knobs ease into the next region's (never a cell's line)
PROFILE_POWER = 0.4             # the profile: above = peak * t ** (1 + PROFILE_POWER * share)
PROFILE_MOST = 8.0               # units it lowers the middle of a face at most
GULLY_ITERATIONS = 48
GULLY_K = 0.75                   # depth = K * sqrt(area in points) * slope (rise a unit), units
GULLY_MOST = 9.0
TALUS = 1.5                      # rise a unit: steeper than this the thermal pass lets the top down
TALUS_ITERATIONS = 6
FINEST_WAVE = 16.0               # units: the finest octave's wavelength (the user, 2026-12-05, "coarser": "lets try this. We can change back if
                                 # needed"; was 6.5, 3.25 points: its one-point crests stood up as needles; 16 = 8 points, Fable's review)
FINEST = (FINEST_WAVE, 1.6)      # the finest octave at the fine points: wavelength (units), amplitude (units)
BLADE_EXTRA = 10.0               # the blade passes allow this much more drop where the share is whole (a crest is not a blade)
KNIFE_EXTRA = 8.0                # ... and the planes stage's unknife() this much more
FALL_DEPTH = (9.0, 20.0)         # the cliffs: units the land falls beside a mountain room (least, most; by noise)
FALL_REACH = (0.15, 0.9, 1.4, 2.3)   # cells off the room's rect: the fall comes in over [0], whole by [1], eases back from [2] to [3]
                                     # (FIX.264: was 0.15, 0.4, 1.0, 1.9: a 9-20 unit fall over 0.25 cells was a sheer plane, drawn by the
                                     # land's outer rings as one smooth stretched sheet, the user's "strange flat surfaces" at 8187)
FALL_CRAG = 4.0                  # units of the crags' noise on a fall's face (FIX.264): broken rock, never a flat plane
FALL_UNDER = (2.0, -3.0)         # ... only where the land there stands under the floor (whole by [1] under, none from [0] over)
FALL_OF = 0.7                    # ... and never more than this share of the height over the valley floor
SKIRT = (0.06, 0.7)              # (FIX.264: was 0.06, 0.35) cells off a room's rect (or a way's footprint) over which the relief's lowering comes in (fix round,
                                 # 2026-10-22): the relief never undercuts a rect, whose sides the client stands its bands, boulders and doors
                                 # on (15256's south band fell 18 under its floor in a 4-unit cliff along the cell line, its stones hanging);
                                 # its rising is kept (crags beside a trail), and the line wanders (WALK_WANDER, half of it)
GAP_OPEN = 1.0                   # cells: the relief digs off the rooms' rects only where a square this many cells round fits off them
                                 # (gap_open(); the pits round: a cell row between two rows of mountain rooms took a straight slot 30 deep)
LAKE_REACH = 12                  # mid points (3 cells) a lake's water reaches over the land under its level beside its rooms (lake_reach())
WATER_BANK = 2                   # mid points round the water (its coarse share over 0.05) that the pits' rules never fill nor raise
BANK_REACH = 3                   # cells off a river's rooms (rivers in MountainField.build()) over which the land rises from its banks (FIX.263,
BANK_RISE = 0.3                  # the user at 8187: "River would find the lowest point"): at least BANK_OVER over the river's level at its
BANK_OVER = 0.5                  # side and BANK_RISE a unit more out, never a trench under the water beside it
BANK_CRAG = 6.0                  # units of the crags' noise on the land a bank raises (no smooth cone; never under bank_floor())
BANK_SHARE = (0.1, 0.4)          # the mountain share over which the banks rise whole (none under the first: the lowland's rivers)
PIT_KEEP = 1.0                   # units: the relief's closed hollows are filled to this under their spill level (unpit(); the pits round,
                                 # 2026-10-22: gap cells among mountain rooms fell 30-48 units in closed pockets, corners 5-15)


def _resample(arr, factor):
    """arr (texel centres) bilinearly at `factor` times its resolution (texel-centre arithmetic, clamped)."""
    def axis(n_out, n_in):
        f = np.clip((np.arange(n_out) + 0.5) / factor - 0.5, 0.0, n_in - 1.0)
        i0 = np.floor(f).astype(np.int64)
        return i0, np.minimum(i0 + 1, n_in - 1), (f - i0).astype(np.float32)
    rows, cols = arr.shape
    y0, y1, wy = axis(rows * factor, rows)
    x0, x1, wx = axis(cols * factor, cols)
    top = arr[y0][:, x0] * (1 - wx) + arr[y0][:, x1] * wx
    bottom = arr[y1][:, x0] * (1 - wx) + arr[y1][:, x1] * wx
    return (top * (1 - wy[:, None]) + bottom * wy[:, None]).astype(np.float32)


def _blur(a, r, passes=2):
    from bake.surface_math import box_blur
    out = a.astype(np.float64)
    for _ in range(passes):
        out = box_blur(out, r)
    return out.astype(np.float32)


def _units(box, rows, cols, per_cell, j0=0, i0=0):
    """(x east, z south) in world units of the points of a grid of `per_cell` a cell, from (j0, i0)."""
    x = east_cells(box, np.arange(i0, i0 + cols), per_cell) * 16.0
    z = -north_cells(box, np.arange(j0, j0 + rows), per_cell) * 16.0
    return x[None, :].astype(np.float64), z[:, None].astype(np.float64)


def ridged(x, z, waves=RIDGE_WAVES, gain=RIDGE_GAIN, seed=0.0):
    """Ridged multifractal (Musgrave): each octave 1 - |2n - 1| squared, weighted by the octave before (so the small crests ride on
    the big ones' tops). About 0..1; the crests are creases."""
    total = np.zeros(np.broadcast(x, z).shape, np.float64)
    weight = np.ones_like(total)
    amp, norm = 1.0, 0.0
    for k, wave in enumerate(waves):
        n = value_noise(x / wave + 31.7 * k + 3.3 + seed, z / wave + 17.9 * k + 8.1 + seed)
        s = 1.0 - np.abs(2.0 * n - 1.0)
        s = s * s * weight
        weight = np.clip(s * 1.7, 0.0, 1.0)
        total += s * amp
        norm += amp
        amp *= gain
    return total / norm


def warp(x, z):
    """The field's warp (units) at world positions, so that no crest runs straight."""
    return (34.0 * (value_noise(x / 170.0 + 1.3, z / 170.0 + 7.1) - 0.5), 34.0 * (value_noise(x / 170.0 + 9.7, z / 170.0 + 3.9) - 0.5))


def crags(x, z):
    """The crags' noise at world positions (x east, z south, units): short ridged octaves, warped, about -0.7..1.1 round 0. The one
    source of the mountains' broken rock: the field's knolls (MountainField.build()) and the rock masses of the walls the rooms' words
    raise (bake/planes_region.py side_strips_step() and style_step(), through rock_crags())."""
    wx, wz = warp(x, z)
    return (ridged(x + 0.6 * wz, z + 0.6 * wx, waves=CRAG_WAVES, gain=0.7, seed=13.0) - CRAG_MEAN) * 2.0


def spires(x, z, crag=None):
    """The pinnacles' heights at world positions (units, 0..1 of a pinnacle's full height): at most one pinnacle in each SPIRE_CELL
    square (SPIRE_KEEP of them), jittered in it, its foot SPIRE_RADIUS wide, its flank concave to a point (SPIRE_SHARP) and broken
    by the crags (SPIRE_ROUGH); where two meet the taller stands. Round 4 (FEAT.95, the user 2026-10-22: "Anything that would make
    mountains around the trails more spikey? Add more rocky feelings?"); its first try, a ridged noise cut at a level, made low
    creases nobody saw ("I dont see a single difference"). `crag`: crags(x, z) when the caller has it already."""
    gx, gz = np.floor(x / SPIRE_CELL), np.floor(z / SPIRE_CELL)
    # the foot's wander: an offset of the point by a noise about a pinnacle's size, so its outline has buttresses and gullies
    lobe = SPIRE_LOBE * SPIRE_RADIUS[1]
    lobe_x = lobe * (value_noise(x / 11.0 + 3.7, z / 11.0 + 9.1) - 0.5) * 2.0
    lobe_z = lobe * (value_noise(x / 11.0 + 12.3, z / 11.0 + 5.9) - 0.5) * 2.0
    best = np.zeros(np.broadcast(x, z).shape, np.float64)
    for di in (-1.0, 0.0, 1.0):
        for dj in (-1.0, 0.0, 1.0):
            ci, cj = gx + di, gz + dj
            # value_noise at whole numbers is its lattice's hash: one draw per square and per purpose
            keep = value_noise(ci + 211.0, cj + 57.0) < SPIRE_KEEP
            px = (ci + 0.15 + 0.7 * value_noise(ci + 13.0, cj + 101.0)) * SPIRE_CELL
            pz = (cj + 0.15 + 0.7 * value_noise(ci + 71.0, cj + 29.0)) * SPIRE_CELL
            radius = SPIRE_RADIUS[0] + (SPIRE_RADIUS[1] - SPIRE_RADIUS[0]) * value_noise(ci + 5.0, cj + 163.0)
            height = 0.65 + 0.35 * value_noise(ci + 97.0, cj + 3.0)
            d = np.hypot(x + lobe_x - px, z + lobe_z - pz) / radius
            best = np.maximum(best, np.where(keep, height * np.clip(1.0 - d, 0.0, 1.0) ** SPIRE_SHARP, 0.0))
    # broken faces: the crags take SPIRE_ROUGH of the height, and the height climbs in ledges (each step's riser the last fifth)
    shape = best * (1.0 - SPIRE_ROUGH + SPIRE_ROUGH * np.clip(0.5 + (crags(x, z) if crag is None else crag), 0.0, 1.0))
    q = shape * SPIRE_LEDGES
    return (np.floor(q) + smoothstep(0.8, 1.0, q - np.floor(q))) / SPIRE_LEDGES


# The field's noises on the mid grid are functions of the points' places alone: the same in each story pass of a bake and in each bake of one
# box. noises() makes them once for a window and keeps the last window's (read only) for the next pass in the process (FEAT.107: they were
# about half of build()'s time, made again in each of a release's four builds, crags() four times a build).
_NOISES = {}


def noises(box, rows, cols, j0, i0):
    """{"wander", "ridged", "crags", "spires", "depth"}: build()'s noises over the mid grid's window of rows x cols from (j0, i0)."""
    key = (tuple(sorted(box.items())), rows, cols, j0, i0)
    if key not in _NOISES:
        xm, zm = _units(box, rows, cols, MID, j0, i0)
        wx, wz = warp(xm, zm)
        crag = crags(xm, zm)
        fields = {"wander": WALK_WANDER[0] * (value_noise(xm / 36.0 + 4.4, zm / 36.0 + 1.7) - 0.5) * 2.0
                  + WALK_WANDER[1] * (value_noise(xm / 13.0 + 8.8, zm / 13.0 + 2.2) - 0.5) * 2.0,
                  "ridged": ridged(xm + wx, zm + wz), "crags": crag, "spires": spires(xm, zm, crag),
                  "depth": FALL_DEPTH[0] + (FALL_DEPTH[1] - FALL_DEPTH[0]) * value_noise(xm / 30.0 + 6.6, zm / 30.0 + 2.8)}
        for value in fields.values():
            value.flags.writeable = False
        _NOISES.clear()
        _NOISES[key] = fields
    return _NOISES[key]


def band_numbers(land, band, spacing):
    """In `band` (a mask of the mid grid): the land's 90th-percentile slope (rise a unit) and its peaks (a point over its eight
    neighbours) per hundred points: the report's measure of how spiky the land beside the trails is."""
    if not band.any():
        return 0.0, 0.0
    gy, gx = np.gradient(land, spacing)
    slope = np.hypot(gx, gy)[band]
    peak = np.ones(land.shape, bool)
    for dy, dx, _d in _neighbours():
        peak &= land > shift(land, -dy, -dx, np.inf)
    return round(float(np.percentile(slope, 90)), 3), round(100.0 * float(peak[band].mean()), 3)


def local_rise(h, r):
    """How high each point stands over the lowest land within r points (a square), eased over r: the size of a rock mass's crags."""
    low = _blur(extreme_filter(np.asarray(h, np.float32), r, False), max(r // 2, 1), 1)
    return np.maximum(np.asarray(h, np.float32) - low, 0.0)


def rock_crags(noise, rise):
    """The crags on a rock mass that stands `rise` units over the land round it (the planes stage's natural walls going up and their
    flanks, round 3): crags() `noise` scaled by ROCK_CRAGS (a share of the rise, at most ROCK_CRAGS[1] units), dug at most ROCK_CRAGS[2] of
    that, their tips eased (no lone needle): broken rock round the mass's own height, not a lift."""
    n = np.maximum(noise, ROCK_CRAGS[2])
    n = np.where(n > 0.5, 0.5 + 0.4 * (n - 0.5), n)
    return np.minimum(ROCK_CRAGS[0] * rise, ROCK_CRAGS[1]) * n


def _neighbours():
    return [(dy, dx, math.hypot(dy, dx)) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx]


def rects_mask(box, r0, c0, rows, cols, rects):
    """On the mid-grid window [r0, r0 + rows) x [c0, c0 + cols): the points inside any of `rects` (cells: west, south, width, height)."""
    out = np.zeros((rows, cols), bool)
    for w, s, ww, hh in rects:
        a = max(int(math.ceil((w - (box["west"] - 0.5)) * MID - 0.5)) - c0, 0)
        b = min(int(math.floor((w + ww - (box["west"] - 0.5)) * MID - 0.5)) - c0 + 1, cols)
        c = max(int(math.ceil((box["north"] + 0.5 - (s + hh)) * MID - 0.5)) - r0, 0)
        d = min(int(math.floor((box["north"] + 0.5 - s) * MID - 0.5)) - r0 + 1, rows)
        if a < b and c < d:
            out[c:d, a:b] = True
    return out


def rect_slice(box, r0, c0, rows, cols, rect):
    """rects_mask()'s true block as (rows slice, columns slice), or None where empty: the same points, without a mask of the window."""
    w, s, ww, hh = rect
    a = max(int(math.ceil((w - (box["west"] - 0.5)) * MID - 0.5)) - c0, 0)
    b = min(int(math.floor((w + ww - (box["west"] - 0.5)) * MID - 0.5)) - c0 + 1, cols)
    c = max(int(math.ceil((box["north"] + 0.5 - (s + hh)) * MID - 0.5)) - r0, 0)
    d = min(int(math.floor((box["north"] + 0.5 - s) * MID - 0.5)) - r0 + 1, rows)
    return (slice(c, d), slice(a, b)) if a < b and c < d else None


def lake_reach(box, r0, c0, low, waters, reach=LAKE_REACH, threads=None):
    """On the mid-grid window at (r0, c0) of land `low`: the rooms of water's rects (waters: [(rect in cells, its level)]) and the land
    joined to them that lies under their level (8 ways, `reach` points out at most): the lake as the field leaves it, which the pits'
    rules never fill (a hollow under a lake's level beside it is the lake's)."""
    rows, cols = low.shape
    level = np.full((rows, cols), -np.inf, np.float32)
    for rect, floor in waters:
        at = rect_slice(box, r0, c0, rows, cols, rect)
        if at is not None:
            level[at] = np.maximum(level[at], floor)
    lake = np.isfinite(level)
    if not lake.any():
        return lake
    lib = native.mountain() if low.dtype == np.float32 else None
    if lib is not None:
        # mountain_kernels.cpp, the loop below
        level, low_c, out = np.ascontiguousarray(level), np.ascontiguousarray(low), np.zeros((rows, cols), np.uint8)
        lib.mountain_lake(rows, cols, native.ptr(level), native.ptr(low_c), native.ptr(out), reach, threads or native.threads())
        return out.astype(bool)
    for _ in range(reach):
        grown = extreme_filter(np.where(lake, level, -1e9).astype(np.float32), 1, True)
        more = ~lake & (grown > -1e8) & (low < grown)
        if not more.any():
            break
        level = np.where(more, grown, level)
        lake = lake | more
    return lake


def bank_floor(box, r0, c0, rows, cols, rivers, spacing, threads=None):
    """On the mid-grid window at (r0, c0): the least the land may stand beside the rivers (rivers: [(rect in cells, its level, room)]),
    BANK_OVER over the nearest river's level at its side and BANK_RISE a unit more out, BANK_REACH cells out at most (-inf elsewhere and
    on the rivers' own rects), and the river room each point took it from ("" where none). FIX.263."""
    level = np.full((rows, cols), -np.inf, np.float32)
    owner = np.full((rows, cols), -1, np.int32)
    for k, (rect, floor, _room) in enumerate(rivers):
        at = rect_slice(box, r0, c0, rows, cols, rect)
        if at is not None:
            take = floor > level[at]
            level[at][take], owner[at][take] = floor, k
    on_river = np.isfinite(level)
    have, dist = on_river.copy(), np.zeros((rows, cols), np.float32)
    lib = native.mountain()
    if lib is not None:
        # mountain_kernels.cpp, the loop below: level, owner, dist and have after the steps
        have_c = np.zeros((rows, cols), np.uint8)
        lib.mountain_bank(rows, cols, native.ptr(level), native.ptr(owner), native.ptr(dist), native.ptr(have_c), BANK_REACH * MID,
                          threads or native.threads())
        have = have_c.astype(bool)
    for step in range(1, BANK_REACH * MID + 1) if lib is None else ():
        grown = extreme_filter(np.where(have, level, -1e9).astype(np.float32), 1, True)
        new = ~have & (grown > -1e8)
        if not new.any():
            break
        # the owner of the level taken: a neighbour's that has it
        nb_owner = np.full((rows, cols), -1, np.int32)
        for dy, dx, _d in _neighbours():
            o = shift(owner, -dy, -dx, -1).astype(np.int32)
            lv = shift(np.where(have, level, -1e9), -dy, -dx, -1e9)
            nb_owner = np.where((nb_owner < 0) & (o >= 0) & (lv >= grown - 1e-4), o, nb_owner)
        level, owner = np.where(new, grown, level), np.where(new, nb_owner, owner)
        dist[new], have = step, have | new
    least = np.where(have & ~on_river, level + BANK_OVER + BANK_RISE * dist * spacing, -np.inf).astype(np.float32)
    return least, owner


def gap_open(d_room, wander):
    """How open the land off the rooms' rects is (0..1, the mid grid): 1 where a square GAP_OPEN cells round fits off every rect (the
    land beyond a row of rooms), 0 in a narrower gap between rects (a cell row between two rows of rooms, a gap cell among them), eased
    over a point or two and its edge wandering (`wander`, cells), so that the relief's lowering never lines a gap's middle."""
    r = max(int(round(GAP_OPEN * MID)), 1)
    free = (d_room + 0.5 * wander > SKIRT[0]).astype(np.float32)
    opened = extreme_filter(extreme_filter(free, r, False), r, True)
    return np.clip(_blur(opened, 1, 2) * free, 0.0, 1.0)


def unpit(land, low, outlet, keep=PIT_KEEP, threads=None):
    """The relief's closed hollows lifted to their spill level (pits, 2026-10-22): `low` (the land with the relief, a mid-grid window)
    where it lies under `land` (the land without it) is filled as water would fill it, draining over the window's edge, the water and
    its banks (`outlet`: never moved, a hollow that holds water is no pit) and every lower neighbour (8 ways), but never above `land`: the relief's lowering stays where it can drain (a gully, a
    fall toward open land) and goes where it would hold a pit among the rooms. Hollows `keep` deep at most stay (the rock's own grain).
    Returns the new low land and the number of points lifted."""
    cap = np.maximum(land, low)
    dug = low < cap - 1e-6
    if not dug.any():
        return low, 0
    # only the dug points and a point round them take part; the rest is its own level (an outlet at its height)
    rows = np.nonzero(dug.any(1))[0]
    cols = np.nonzero(dug.any(0))[0]
    a, b = max(int(rows[0]) - 1, 0), min(int(rows[-1]) + 2, low.shape[0])
    c, d = max(int(cols[0]) - 1, 0), min(int(cols[-1]) + 2, low.shape[1])
    L, F = low[a:b, c:d].astype(np.float32), cap[a:b, c:d].astype(np.float32)
    fixed = ~dug[a:b, c:d] | outlet[a:b, c:d]
    fixed[0, :] = fixed[-1, :] = True
    fixed[:, 0] = fixed[:, -1] = True
    F = np.where(fixed, L, F)
    lib = native.mountain()
    if lib is not None:
        # mountain_kernels.cpp, the loop below (its fixed point, the rounds the same)
        L, F, fixed_c, out_f = np.ascontiguousarray(L), np.ascontiguousarray(F), np.ascontiguousarray(fixed, np.uint8), np.empty(L.shape, np.float32)
        lib.mountain_unpit(L.shape[0], L.shape[1], native.ptr(L), native.ptr(F), native.ptr(fixed_c), native.ptr(out_f), 4096,
                           threads or native.threads())
        F = out_f
    for k in range(4096) if lib is None else ():
        m = F.copy()
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            m = np.minimum(m, shift(F, -dy, -dx, np.inf))
        G = np.where(fixed, L, np.maximum(L, m))
        if k % 8 == 7 and np.array_equal(G, F):
            break
        F = G
    out = low.copy()
    lifted = np.maximum(F - keep, L)
    out[a:b, c:d] = lifted
    return out, int((lifted > L + 0.05).sum())


def terrace(h, low, strength, wobble, step=TERRACE_STEP, riser=TERRACE_RISER):
    """The height `h` stepped into terraces over the valley floor `low` by `strength` (0 none, 1 whole): each TERRACE_STEP a tread
    rising a little and a riser of TERRACE_RISER of the step, the step's line moved by `wobble` (units). Never above `h` by more
    than a riser nor below it by more than a tread. Pure."""
    q = np.maximum(h - low + wobble, 0.0) / step
    base = np.floor(q)
    f = q - base
    tread = 1.0 - riser
    stepped = np.where(f < tread, f / tread * 0.15, 0.15 + 0.85 * smoothstep(tread, 1.0, f))
    out = low - wobble + (base + stepped) * step
    return (h + np.clip(strength, 0.0, 1.0) * (np.maximum(out, low) - h)).astype(np.float32)


def form_cells(box, rooms, forms):
    """The form knobs (bake/regions.py) per cell: {knob: (rows, cols) array}, each room's knobs over its rect, eased over FORM_BLUR cells into the next
    and the defaults; `relief` whole on its rooms' own cells, eased between (the dale came out 0.7 blended). `forms` parallel to `rooms`."""
    from bake.regions import FORM_DEFAULT
    rows_c, cols_c = box["north"] - box["south"] + 1, box["east"] - box["west"] + 1
    sums = {k: np.zeros((rows_c, cols_c), np.float32) for k in FORM_DEFAULT}
    have = np.zeros((rows_c, cols_c), np.float32)
    for (rect, *_rest), form in zip(rooms, forms):
        w, s_, ww, hh = rect
        for cx in range(int(math.floor(w + 0.5 + 1e-9)), int(math.ceil(w + ww - 0.5 - 1e-9)) + 1):
            for cy in range(int(math.floor(s_ + 0.5 + 1e-9)), int(math.ceil(s_ + hh - 0.5 - 1e-9)) + 1):
                a, b = box["north"] - cy, cx - box["west"]
                if 0 <= a < rows_c and 0 <= b < cols_c and have[a, b] == 0.0:
                    have[a, b] = 1.0
                    for k in FORM_DEFAULT:
                        sums[k][a, b] = float(form.get(k, FORM_DEFAULT[k]))
    weight = _blur(have, FORM_BLUR, 2)
    # how much a cell is the rooms' round it: whole within FORM_BLUR of a room, easing out beyond (a lone room keeps its own knobs)
    cover = _blur(extreme_filter(have, FORM_BLUR, True), FORM_BLUR, 2)
    out = {}
    for k, default in FORM_DEFAULT.items():
        mean = np.where(weight > 1e-6, _blur(sums[k], FORM_BLUR, 2) / np.maximum(weight, 1e-6), default)
        knob = np.where((have > 0.0) & (k == "relief"), sums[k], default + (mean - default) * np.clip(cover, 0.0, 1.0))
        # where no region says otherwise exactly the default (the blur's rounding never moves a field no region asked to change)
        out[k] = np.where(np.abs(knob - default) < 1e-4, default, knob).astype(np.float32)
    return out


def erode(h, share, spacing, report, threads=None):
    """Gullies by flow and a thermal pass, on h (a mid-grid window) where `share` is: returns the new heights."""
    nbs = _neighbours()
    # the flow's split: each point sends its water to its lower neighbours by their slope
    frac = []
    total = np.zeros_like(h)
    for dy, dx, d in nbs:
        s = np.maximum((h - shift(h, -dy, -dx, np.inf)) / (d * spacing), 0.0)
        s = np.where(np.isfinite(s), s, 0.0).astype(np.float32) ** 1.1
        frac.append(s)
        total += s
    total = np.maximum(total, 1e-9)
    frac = [f / total for f in frac]
    area = np.ones_like(h)
    lib = native.mountain() if h.dtype == np.float32 and share.dtype == np.float32 else None
    if lib is not None:
        # mountain_kernels.cpp, the loop below (the split `frac` made above, numpy's float32 power: not the C library's)
        planes = np.ascontiguousarray(np.stack(frac).astype(np.float32))
        dys, dxs = np.array([n[0] for n in nbs], np.int64), np.array([n[1] for n in nbs], np.int64)
        lib.mountain_area(h.shape[0], h.shape[1], native.ptr(planes), native.ptr(dys), native.ptr(dxs), GULLY_ITERATIONS, native.ptr(area),
                          threads or native.threads())
    for _ in range(GULLY_ITERATIONS) if lib is None else ():
        inflow = np.zeros_like(h)
        for (dy, dx, _d), f in zip(nbs, frac):
            # the point at (j + dy, i + dx) receives f[j, i] * area[j, i]: into me from the neighbour at -dy, -dx
            inflow += shift(f * area, dy, dx, 0.0)
        area = 1.0 + inflow
    gy, gx = np.gradient(h, spacing)
    slope = np.hypot(gx, gy)
    depth = np.minimum(GULLY_K * np.sqrt(area) * np.minimum(slope, 1.5), GULLY_MOST) * share
    # V-shaped: the carve eased over a point either side
    depth = 0.5 * depth + 0.5 * _blur(depth, 1, 1)
    out = h - depth
    report["gully_points"] = int((depth > 0.5).sum())
    report["gully_deepest"] = round(float(depth.max()) if depth.size else 0.0, 2)
    # thermal: what stands more than TALUS over a neighbour sheds half the excess to it (four ways), where the share is
    moved = 0
    lib = native.mountain() if out.dtype == np.float32 and share.dtype == np.float32 else None
    if lib is not None:
        # mountain_kernels.cpp, the loop below
        out, share_c = np.ascontiguousarray(out).copy(), np.ascontiguousarray(share)
        moved = int(lib.mountain_talus(out.shape[0], out.shape[1], native.ptr(out), native.ptr(share_c), TALUS_ITERATIONS, TALUS * spacing,
                                       threads or native.threads()))
    for _ in range(TALUS_ITERATIONS) if lib is None else ():
        delta = np.zeros_like(out)
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
            nb = shift(out, -dy, -dx, np.nan)
            excess = np.nan_to_num(out - nb - TALUS * spacing, nan=0.0)
            excess = np.maximum(excess, 0.0) * 0.125 * share
            delta -= excess
            delta += shift(excess, dy, dx, 0.0)
        moved += int((np.abs(delta) > 0.05).sum())
        out = out + delta
    report["talus_moves"] = moved
    return out


def stand_radius(rect, terrain):
    """Cells: the stand area of a room (surface_recipe R0 by its class, the plate's radius) and STAND_MARGIN, within its rect."""
    from bake.surface_recipe import CLASS_OF, R0
    return min((R0[CLASS_OF.get(terrain, "field")] + STAND_MARGIN) / 16.0, 0.5 * min(rect[2], rect[3]))


def walked_clearance(box, r0, c0, rows, cols, rooms, walks, hm, kept=()):
    """On the mid-grid window [r0, r0 + rows) x [c0, c0 + cols): the distance (cells) of each point from the nearest room's stand area
    (stand_radius() round its rect's centre; 0 inside), from the nearest corridor's tube (an exit's line between two rooms' centres,
    CORRIDOR_HALF either way) and from the nearest room's rect, and (`hm` the land there) the weight of the fall beside the
    mountain rooms standing over it (FALL_*, off their rects). rooms: [(rect, terrain, floor)]; walks: [((x, y), (x, y))] in cells;
    kept: [rect] in cells walked whole (the footprints of the portals and instances the rooms lead into: bake/doors.py clearance()), counted
    as stands and rects both. Returns (d_stand, d_walk, d_rect, fall)."""
    xs = east_cells(box, np.arange(c0, c0 + cols), MID)
    ys = north_cells(box, np.arange(r0, r0 + rows), MID)
    d_stand = np.full((rows, cols), 99.0, np.float32)
    d_room = np.full((rows, cols), 99.0, np.float32)
    d_walk = np.full((rows, cols), 99.0, np.float32)
    fall = np.zeros((rows, cols), np.float32)

    def span(lo_x, hi_x, lo_y, hi_y):
        a = max(int(math.ceil((lo_x - (box["west"] - 0.5)) * MID - 0.5)) - c0, 0)
        b = min(int(math.floor((hi_x - (box["west"] - 0.5)) * MID - 0.5)) - c0 + 1, cols)
        c = max(int(math.ceil((box["north"] + 0.5 - hi_y) * MID - 0.5)) - r0, 0)
        d = min(int(math.floor((box["north"] + 0.5 - lo_y) * MID - 0.5)) - r0 + 1, rows)
        return a, b, c, d
    # out to the spires' band (FEAT.95): a pinnacle keeps SPIRE_BAND off every stand and corridor, so the distances run that far (they
    # read 99, far, beyond: at WALK_CLEAR's reach alone a corridor a cell off counted as nothing walked)
    reach = max(WALK_CLEAR[1], SPIRE_BAND[3]) + max(WALK_WANDER) + 0.1
    for rect, terrain, floor in rooms:
        w, s, ww, hh = rect
        cliffs = AREA_OF.get(terrain, 0.0) >= 1.0
        far = max(reach, FALL_REACH[3]) if cliffs else reach
        a, b, c, d = span(w - far, w + ww + far, s - far, s + hh + far)
        if a >= b or c >= d:
            continue
        dx = np.maximum(np.maximum(w - xs[a:b], xs[a:b] - (w + ww)), 0.0)
        dy = np.maximum(np.maximum(s - ys[c:d], ys[c:d] - (s + hh)), 0.0)
        dist = np.hypot(dx[None, :], dy[:, None]).astype(np.float32)
        d_room[c:d, a:b] = np.minimum(d_room[c:d, a:b], dist)
        mid = np.hypot((xs[a:b] - (w + ww / 2.0))[None, :], (ys[c:d] - (s + hh / 2.0))[:, None])
        d_stand[c:d, a:b] = np.minimum(d_stand[c:d, a:b], np.maximum(mid - stand_radius(rect, terrain), 0.0).astype(np.float32))
        if cliffs:
            under = smoothstep(FALL_UNDER[0], FALL_UNDER[1], hm[c:d, a:b] - floor)
            weight = smoothstep(FALL_REACH[0], FALL_REACH[1], dist) * (1.0 - smoothstep(FALL_REACH[2], FALL_REACH[3], dist)) * under
            fall[c:d, a:b] = np.maximum(fall[c:d, a:b], weight)
    for w, s, ww, hh in kept:
        a, b, c, d = span(w - reach, w + ww + reach, s - reach, s + hh + reach)
        if a >= b or c >= d:
            continue
        dx = np.maximum(np.maximum(w - xs[a:b], xs[a:b] - (w + ww)), 0.0)
        dy = np.maximum(np.maximum(s - ys[c:d], ys[c:d] - (s + hh)), 0.0)
        dist = np.hypot(dx[None, :], dy[:, None]).astype(np.float32)
        d_room[c:d, a:b] = np.minimum(d_room[c:d, a:b], dist)
        d_stand[c:d, a:b] = np.minimum(d_stand[c:d, a:b], dist)
    for (ax, ay), (bx, by) in walks:
        a, b, c, d = span(min(ax, bx) - reach, max(ax, bx) + reach, min(ay, by) - reach, max(ay, by) + reach)
        if a >= b or c >= d:
            continue
        px, py = xs[None, a:b], ys[c:d, None]
        ex, ey = bx - ax, by - ay
        t = np.clip(((px - ax) * ex + (py - ay) * ey) / max(ex * ex + ey * ey, 1e-9), 0.0, 1.0)
        dist = np.maximum(np.hypot(px - (ax + t * ex), py - (ay + t * ey)) - CORRIDOR_HALF, 0.0).astype(np.float32)
        d_walk[c:d, a:b] = np.minimum(d_walk[c:d, a:b], dist)
    return d_stand, d_walk, d_room, fall


# the mountains' field as one cached step (BAKE.4, cached_build()): the entry module whose import graph is its code (bake/manifest.py)
FIELD_CODE = ("bake.mountain",)
CACHE_KEEP = 3       # a release's three stage-1 passes (each its own inputs); stage 2 is pass 3's; ~105 MB an entry for the world


def cache_dir():
    """The field's cache folder (store_paths.cache("bake-mountain"); MUME_CACHE moves it), or None when MUME_BAKE_MOUNTAIN_CACHE=off."""
    import os
    if env("MUME_BAKE_MOUNTAIN_CACHE", "on") == "off":
        return None
    from bake import paths as store_paths
    return store_paths.cache("bake-mountain")


def cached_build(box, coarse, water, rooms, texels, say=print, walks=(), kept=(), rivers=(), forms=(), folder="default"):
    """MountainField.build() kept by its inputs' hash (BAKE.4): every argument it reads and the code of FIELD_CODE's import graph
    (bake/surface_resume.key_parts()), under `folder` (cache_dir() by default; None builds every time). The same field, the same report:
    a hit hands back the state build() made, and a miss says which input changed since the newest entry."""
    from bake import surface_resume
    if folder == "default":
        folder = cache_dir()
    if folder is None:
        return MountainField.build(box, coarse, water, rooms, texels, say=say, walks=walks, kept=kept, rivers=rivers, forms=forms)
    parts = surface_resume.key_parts("mountain field", {"box": box, "coarse": np.asarray(coarse, np.float32), "water": water, "rooms": list(rooms),
                                                        "texels": texels, "walks": list(walks), "kept": kept, "rivers": list(rivers),
                                                        "forms": list(forms)}, code=FIELD_CODE)
    key = surface_resume.key_of_parts(parts)
    entry = surface_resume.load(folder, key, parts, say)
    if entry is not None:
        say("  mountains: the field read back (%s, the same code and inputs)" % key[:12])
        return MountainField.from_state(entry["state"]), entry["report"]
    field, report = MountainField.build(box, coarse, water, rooms, texels, say=say, walks=walks, kept=kept, rivers=rivers, forms=forms)
    surface_resume.save(folder, key, {"state": field.state(), "report": report}, parts, keep=CACHE_KEEP)
    say("  mountains: the field kept (%s)" % key[:12])
    return field, report


def finest(x, z):
    """The finest octave at world units (x east, z south): a ridged noise of FINEST's wavelength and amplitude (the one expression of it)."""
    n = value_noise(x / FINEST[0] + 5.5, z / FINEST[0] + 9.25)
    return ((1.0 - np.abs(2.0 * n - 1.0)) ** 2 - 0.42) * FINEST[1] * 2.0


class MountainField:
    """The mountains' relief (units, added to the land) and share (0..1, the clearance round rooms in it) on the mid grid,
    bilinearly at the fine points by block(). state() / from_state() carry it in the surface's inputs (the pickle)."""

    def __init__(self, box, relief, share):
        self.box = box
        self.relief = relief.astype(np.float32)
        self.share = share.astype(np.float32)
        from bake.surface_math import Upsampler
        self.up = Upsampler(box, self.relief, MID)

    def state(self):
        return {"box": dict(self.box), "relief": self.relief, "share": self.share}

    @classmethod
    def from_state(cls, state):
        return None if not state else cls(state["box"], state["relief"], state["share"])

    def share_block(self, j0, j1, i0, i1):
        return self.up.block(j0, j1, i0, i1, self.share).astype(np.float32)

    def block(self, j0, j1, i0, i1):
        """The relief at the fine points [j0, j1) x [i0, i1), with the finest octave."""
        base = self.up.block(j0, j1, i0, i1)
        m = self.up.block(j0, j1, i0, i1, self.share)
        if not (m > 1e-3).any():
            return base.astype(np.float32)
        x, z = _units(self.box, j1 - j0, i1 - i0, FINE, j0, i0)
        fine = finest(x, z)
        return (base + fine * m).astype(np.float32)

    def at(self, js, is_):
        """The relief at single fine points (block()'s values)."""
        base = self.up.at(js, is_)
        m = self.up.at(js, is_, self.share)
        x = east_cells(self.box, np.asarray(is_)) * 16.0
        z = -north_cells(self.box, np.asarray(js)) * 16.0
        return (base + finest(x, z) * m).astype(np.float32)

    @classmethod
    def build(cls, box, coarse, water, rooms, texels, say=print, walks=(), kept=(), rivers=(), forms=()):
        """coarse: the land (rows x columns, `texels` a cell); water: its water share 0..1 (same texels) or None; rooms: [(rect in
        cells, terrain, floor)] of the stamped rooms; walks: [((x, y), (x, y))] the lines of their compass exits between their centres,
        in cells (walked_clearance()); kept: rects (cells) walked whole (the entrances' footprints: bake/doors.py clearance(), whose fronts
        come in `walks`); rivers: [(rect in cells, level, room id)] the rooms of a river, whose banks the land rises from (bank_floor());
        forms: parallel to `rooms`, each room's region's form knobs (bake/regions.py form_of_area(): ridge, spires, knolls, terrace),
        or () for the defaults everywhere (FEAT.91 package 14).
        Returns the field and a report."""
        started = time.time()
        report = {}
        h = np.asarray(coarse, np.float32)
        wet = np.zeros_like(h) if water is None else np.asarray(water, np.float32)
        T = texels
        rows_t, cols_t = h.shape
        # (a) the height over the valley floor: the lowest dry land within VALLEY_RADIUS, eased
        dry = np.where(wet > 0.5, np.float32(1e6), h)
        low = extreme_filter(dry, VALLEY_RADIUS * T, False)
        low = np.where(low > 1e5, h, low)
        low = np.minimum(_blur(low, VALLEY_RADIUS * T // 2, 2), h)
        above = np.maximum(h - low, 0.0)
        peak = np.maximum(_blur(extreme_filter(above, PEAK_RADIUS * T, True), PEAK_RADIUS * T // 2, 1), above)
        # (b) the area: the rooms' terrains round each cell, normalised by how many rooms there are
        rows_c, cols_c = box["north"] - box["south"] + 1, box["east"] - box["west"] + 1
        val = np.zeros((rows_c, cols_c), np.float32)
        have = np.zeros((rows_c, cols_c), np.float32)
        for rect, terrain, _floor in rooms:
            w, s, ww, hh = rect
            v = AREA_OF.get(terrain, 0.0)
            for cx in range(int(math.floor(w + 0.5 + 1e-9)), int(math.ceil(w + ww - 0.5 - 1e-9)) + 1):
                for cy in range(int(math.floor(s + 0.5 + 1e-9)), int(math.ceil(s + hh - 0.5 - 1e-9)) + 1):
                    a, b = box["north"] - cy, cx - box["west"]
                    if 0 <= a < rows_c and 0 <= b < cols_c:
                        val[a, b] = max(val[a, b], v)
                        have[a, b] = 1.0
        bv, bw = _blur(val * have, 3, 2), _blur(have, 3, 2)
        area_c = bv / np.maximum(bw, 1e-6) * smoothstep(0.02, 0.15, bw)
        # ... and the land beside mountain rooms (round 2): a foot of mountain rooms among fields and woods is mountain country too, its
        # knolls rocky (the mean of the rooms round it alone took a narrow band of mountain rooms for a lowland)
        near = _blur(extreme_filter(np.where(val >= 1.0, val, 0.0) * have, AREA_NEAR, True), 1, 2)
        area_c = np.maximum(area_c, AREA_NEAR_SHARE * near)
        area = _blur(np.repeat(np.repeat(area_c, T, 0), T, 1), max(T // 2, 1), 2)
        # the regions' form knobs (FEAT.91 package 14), per texel; the defaults leave the field as it was
        knobs_t = None
        if forms:
            knobs_t = {k: _blur(np.repeat(np.repeat(v, T, 0), T, 1), max(T // 2, 1), 1) for k, v in form_cells(box, rooms, forms).items()}
            report["form_texels_changed"] = int(sum(int((np.abs(v - (0.0 if k == "terrace" else 1.0)) > 0.05).sum()) for k, v in knobs_t.items()))
        # the share, broken by noise along its edges, none on the water
        x, z = _units(box, rows_t, cols_t, T)
        share_h = smoothstep(SHARE_ABOVE[0], SHARE_ABOVE[1], above)
        share_a = area * smoothstep(AREA_ABOVE[0], AREA_ABOVE[1], above)
        share = 1.0 - (1.0 - share_h) * (1.0 - share_a)
        share = smoothstep(0.05, 0.95, share + 0.32 * (value_noise(x / 140.0 + 2.1, z / 140.0 + 6.3) - 0.5))
        share = (share * (1.0 - smoothstep(0.3, 0.7, wet))).astype(np.float32)
        report["texels_mountain"] = int((share > 0.5).sum())
        # the mid grid: only over the box of the land with a share
        f = MID // T
        rows_m, cols_m = rows_t * f, cols_t * f
        relief = np.zeros((rows_m, cols_m), np.float32)
        share_m = np.zeros((rows_m, cols_m), np.float32)
        ys, xs = np.nonzero(share > 0.01)
        if len(ys):
            pad = 12
            a, b = max(int(ys.min()) - pad, 0), min(int(ys.max()) + pad + 1, rows_t)
            c, d = max(int(xs.min()) - pad, 0), min(int(xs.max()) + pad + 1, cols_t)
            hm = _resample(h[a:b, c:d], f)
            sm = _resample(share[a:b, c:d], f)
            am = _resample(above[a:b, c:d], f)
            pm = _resample(peak[a:b, c:d], f)
            arm = _resample(area[a:b, c:d], f)
            noise = noises(box, hm.shape[0], hm.shape[1], a * f, c * f)
            if knobs_t is not None:
                knob = {k: _resample(v[a:b, c:d], f) for k, v in knobs_t.items()}
            else:
                ones = np.ones_like(hm)
                knob = {"ridge": ones, "spires": ones, "knolls": ones, "terrace": np.zeros_like(hm), "relief": ones}
            # the clearance: what is walked (the rooms' rects, the corridors along their exits), its line wandering
            t_clear = time.time()
            d_stand, d_walk, d_room, fall_w = walked_clearance(box, a * f, c * f, hm.shape[0], hm.shape[1], rooms, walks, hm, kept)
            wander = noise["wander"]
            walked = np.minimum(d_stand, d_walk)
            cm = np.where(walked <= 0.0, 0.0, smoothstep(WALK_CLEAR[0], WALK_CLEAR[1], walked + wander)).astype(np.float32)
            report["clearance_seconds"] = round(time.time() - t_clear, 1)
            # warped, so no crest runs straight
            R = noise["ridged"]
            live = sm > 0.3
            mean = float(R[live].mean()) if live.any() else 0.25
            amp = np.clip(RIDGE_AMP[0] + RIDGE_AMP[1] * am, RIDGE_AMP[0], RIDGE_AMP[2])
            # the big ridges and the concave profile are the high land's (a low knoll among mountain rooms takes the crags below instead)
            high = smoothstep(0.4 * KNOLL_UNDER[0], KNOLL_UNDER[0], am)
            ridges = amp * (R - mean) * 2.0 * high * knob["ridge"]
            # the crags: short ridged octaves, strongest on a knoll's top (the land over its own 2-cell mean)
            top = smoothstep(CRAG_TOP[0], CRAG_TOP[1], hm - _blur(hm, 2 * MID, 2))
            knoll = arm * (1.0 - smoothstep(KNOLL_UNDER[0], KNOLL_UNDER[1], am))
            broken = (CRAG_AMP + KNOLL_AMP * knoll) * (np.maximum(noise["crags"], -0.4) + KNOLL_LIFT * knoll) * (0.35 + 0.65 * top) * knob["knolls"]
            t = np.clip(am / np.maximum(pm, 1e-3), 0.0, 1.0)
            profile = np.maximum(pm * (t ** (1.0 + PROFILE_POWER * sm) - t), -PROFILE_MOST) * high
            shaped = hm + sm * (ridges + broken + profile)
            # a region's terraces (Eregion's and the Ettenmoors' layered rock): the mountainside stepped over its valley floor, where
            # the share is (never on the low land), its lines wandering with the crags
            if float(knob["terrace"].max()) > 0.01:
                lm = _resample(low[a:b, c:d], f)
                shaped = terrace(shaped, lm, knob["terrace"] * sm, TERRACE_WANDER * noise["crags"])
                report["terrace_points"] = int((knob["terrace"] * sm > 0.2).sum())
            eroded = erode(shaped.astype(np.float32), sm.astype(np.float32), 16.0 / MID, report).astype(np.float32)
            relief_w = (eroded - hm) * cm * knob["relief"]
            # the skirt: inside a room's rect the relief only rises, and its lowering comes in over SKIRT off the rect, wandering
            skirt = np.where(d_room <= 0.0, 0.0, smoothstep(SKIRT[0], SKIRT[1], d_room + 0.5 * wander)).astype(np.float32)
            relief_w = np.where(relief_w < 0.0, relief_w * skirt, relief_w)
            report["points_skirted"] = int(((eroded - hm) * cm < -1.0).sum() - (relief_w < -1.0).sum())
            # the spires by the trails (round 4, FEAT.95): rock pinnacles in mountain country beside what is walked, after the erosion (the
            # thermal pass would round them off), only ever rising, never on a room's rect nor over what is walked
            probe = (sm > 0.5) & (walked > SPIRE_PROBE[0]) & (walked < SPIRE_PROBE[1])
            report["band_slope_p90_before"], report["band_peaks_before"] = band_numbers(hm + relief_w, probe, 16.0 / MID)
            near = cm * smoothstep(SPIRE_BAND[0], SPIRE_BAND[1], walked + 0.3 * wander) \
                * (1.0 - smoothstep(SPIRE_BAND[2], SPIRE_BAND[3], walked + wander)) * smoothstep(0.0, SPIRE_OFF_ROOM, d_room + 0.5 * wander)
            tall = SPIRE_AMP[0] + (SPIRE_AMP[1] - SPIRE_AMP[0]) * smoothstep(0.0, SPIRE_AMP[2], am)
            tall = tall * (0.5 + 0.5 * smoothstep(SPIRE_LOW_NEAR[0], SPIRE_LOW_NEAR[1], walked + wander))
            spire = (sm * near * tall * noise["spires"] * knob["spires"]).astype(np.float32)
            relief_w = relief_w + spire
            report["spire_points"] = int((spire > 2.0).sum())
            report["spire_tallest"] = round(float(spire.max()) if spire.size else 0.0, 2)
            # the cliffs: beside a mountain room over the land round it the land falls away as rock, off the corridors and the
            # other rooms, never under the valley floor's share; depth by noise
            wm = _resample(wet[a:b, c:d], f)
            fall_w = fall_w * smoothstep(FALL_REACH[0], FALL_REACH[1], d_room + 0.5 * wander) \
                * smoothstep(WALK_CLEAR[0], WALK_CLEAR[1], d_walk + wander) * (1.0 - smoothstep(0.3, 0.7, wm))
            depth = noise["depth"]
            fall = np.minimum(depth, FALL_OF * am) * fall_w
            # its face broken by the crags (FIX.264): strongest half way down, so no fall is a flat plane
            fall = np.maximum(fall + FALL_CRAG * noise["crags"] * 4.0 * fall_w * (1.0 - fall_w), 0.0)
            relief_w = relief_w - fall
            report["fall_points"] = int((fall > 2.0).sum())
            report["fall_deepest"] = round(float(fall.max()), 2)
            cm = np.maximum(cm, smoothstep(0.0, 0.3, fall_w).astype(np.float32))
            # no slot between rooms (the pits round): in a gap narrower than GAP_OPEN between rooms' rects the relief does not dig (its
            # bottom would follow the gap's middle, a straight trench along the cell row); it digs where the land beyond the rects opens out
            # (the water and its banks, WATER_BANK points round any water and the rooms of water's rects: never filled nor raised by the pits'
            # rules, and a hollow beside a lake drains into it, under its level it is the lake's; the lowering there is the field's as before,
            # so a shore keeps its wander and no lake shows its rooms' cells)
            from bake.common import WATERY
            lakes = lake_reach(box, a * f, c * f, hm + relief_w, [(rect, floor) for rect, terrain, floor in rooms if terrain in WATERY])
            bank = extreme_filter(((wm > 0.05) | lakes).astype(np.float32), WATER_BANK, True) > 0.5
            opened = np.where(bank, 1.0, gap_open(d_room, wander))
            report["points_gap_shut"] = int(((relief_w < -1.0) & (opened < 0.5)).sum())
            relief_w = np.where(relief_w < 0.0, relief_w * opened, relief_w).astype(np.float32)
            # no pit the rooms did not ask for (2026-10-22, the user: "rooms are pressed in"): what the relief digs drains away (a gully, a
            # fall toward open land) or is filled to its spill; a gap cell among mountain rooms, a corner where four meet, is no hollow
            t_pit = time.time()
            low, report["points_unpitted"] = unpit(hm, hm + relief_w, bank)
            relief_w = (low - hm).astype(np.float32)
            report["unpit_seconds"] = round(time.time() - t_pit, 1)
            # the rivers lie lowest (FIX.263, the user at 8187: "River would find the lowest point"): off every room's rect, the land
            # beside a river's rooms stands at least bank_floor() over it, never in a trench under its water
            if rivers:
                least, owner = bank_floor(box, a * f, c * f, hm.shape[0], hm.shape[1], rivers, 16.0 / MID)
                # in mountain country only (the share sm): a river in the lowland keeps its banks as the field lays them (a city
                # beside a river that runs higher, 3130, had its side raised 10 units and lost its fence)
                inside = smoothstep(BANK_SHARE[0], BANK_SHARE[1], sm)
                lift = np.where(d_room > 0.0, np.maximum(least - (hm + relief_w), 0.0) * inside, 0.0).astype(np.float32)
                # what it raises is broken rock like the rest (crags), never under the bank's least
                rough = BANK_CRAG * noise["crags"] * smoothstep(0.5, 6.0, lift)
                relief_w = np.maximum(relief_w + lift + rough,
                                      np.where((lift > 0.0) & (inside > 0.99), least - hm, -np.inf)).astype(np.float32)
                report["bank_points_raised"] = int((lift > 0.5).sum())
                report["bank_most"] = round(float(lift.max()) if lift.size else 0.0, 2)
                per = {}
                for k in np.unique(owner[lift > 0.5]):
                    if k >= 0:
                        per[str(rivers[int(k)][2])] = round(float(lift[(owner == k) & (lift > 0.5)].max()), 1)
                report["bank_rooms"] = dict(sorted(per.items(), key=lambda kv: -kv[1]))
            relief[a * f:b * f, c * f:d * f] = relief_w
            report["band_slope_p90"], report["band_peaks"] = band_numbers(hm + relief_w, probe, 16.0 / MID)
            share_m[a * f:b * f, c * f:d * f] = sm * cm
            report["points_mountain_beside_walks"] = int(((sm > 0.5) & (walked > 0.0) & (walked < 1.3)).sum())
            report["points_mountain_cleared"] = int(((sm > 0.5) & (walked > 0.0) & (walked < 1.3) & (cm < 0.5)).sum())
            report["window_texels"] = [a, b, c, d]
            report["ridge_mean"] = round(mean, 4)
        report["relief_most"] = round(float(relief.max()), 2)
        report["relief_least"] = round(float(relief.min()), 2)
        report["seconds"] = round(time.time() - started, 1)
        say("  mountains: %d texels of mountain, relief %.1f..%.1f, %d gully points (deepest %.1f), %d talus moves, %d of %d mountain "
            "points beside the walks cleared, %d points fall (deepest %.1f), %d points unpitted, in %.1fs"
            % (report["texels_mountain"], report["relief_least"], report["relief_most"], report.get("gully_points", 0),
               report.get("gully_deepest", 0.0), report.get("talus_moves", 0), report.get("points_mountain_cleared", 0),
               report.get("points_mountain_beside_walks", 0),
               report.get("fall_points", 0), report.get("fall_deepest", 0.0), report.get("points_unpitted", 0),
               report["seconds"]))
        return cls(box, relief, share_m), report
