"""The bake's grids: texels of the coarse images and the fine grid's points (moved verbatim from tools/world_bake.py, which
re-exports every name)."""
from __future__ import annotations

import json
import math
import os
import re

import numpy as np

from bake.shared import code_ran, words


def rect_texels(rect, box, texels):
    """The texels of the box's images, (column, row) with rows north to south, `texels` to a cell, whose
    middles lie inside a rectangle in cells (rect_of()), half-open as the cells are: row by row from the
    north, west to east in each. For a rectangle of whole cells, those cells' texels; for any other, the
    texels it holds the middle of -- the same rule as the client's mask (WorldTerrain.mark_rect())."""
    west, south, width, height = rect
    columns = (box["east"] - box["west"] + 1) * texels
    rows = (box["north"] - box["south"] + 1) * texels
    first_i = max(0, math.ceil((west - box["west"] + 0.5) * texels - 0.5))
    end_i = min(columns, math.ceil((west + width - box["west"] + 0.5) * texels - 0.5))
    first_j = max(0, math.floor((box["north"] + 0.5 - (south + height)) * texels - 0.5) + 1)
    end_j = min(rows, math.floor((box["north"] + 0.5 - south) * texels - 0.5) + 1)
    return [(i, j) for j in range(first_j, end_j) for i in range(first_i, end_i)]


def cell_texels(x, y, box, texels):
    """The texels of one cell, as rect_texels() orders them."""
    return rect_texels((x - 0.5, y - 0.5, 1.0, 1.0), box, texels)


# ---------------------------------------------------------------------------------------------------------------
# The fine grid (docs/tasks/archive/height-field/SPEC.md sections 1 and 3, FEAT.55 step 1): 8 x 8 points to a cell, the value
# drawn. Rooms of the world on storey 0 stand on flat floors; a band of points leads from a floor to the edge value
# half way to the room across (or the land); a cliff is a step that wanders inside the strip of the two rooms' bands.
# Bare land is the bilinear upsample of the coarse surface with the shader's detail baked in.
FINE = 8                               # fine points to a cell: the one owner (the client's WorldTerrain mirrors it)
UNIT = 2.0                             # world units between two fine points (WaterSheet.UNIT)
CELL_UNITS = 16.0                      # world units across a cell (Grid.CELL_SIZE) = FINE * UNIT
LEVEL_HEIGHT = 4.6                     # a storey's height (Grid.LEVEL_HEIGHT): the bake's one home of it (FIX.800 step 4)
ROOF_EAVE = 1.3                        # units a roof's eaves reach over a side (MapRoof.EAVE; FIX.800 step 7a)
RING_OUT = 2.2
RING_SINK = 0.25                       # units a ring's piece stands sunk into the sloping ground (PalisadeRing.SINK; FIX.800 step 7a)
LIFT_OFF_LAND = 0.25                   # units a miniature's room may stand off its ground and still be on it (GroundHeight.LIFT_OFF_LAND; FIX.366)
RECIPE = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "data", "world", "bake.json")
BAND_OF_KIND = (0, 2, 1, 1)            # flat, slope, steep, cliff: points of band
SIDE_LETTERS = "FSTC"


@code_ran.memo()
def shipped_recipe():
    """The shipped bake.json (RECIPE), parsed once a process."""
    with open(RECIPE, encoding="utf-8") as handle:
        return json.load(handle)


def limits(recipe=None):
    """The step limits the bake's rules share, read from bake.json's `heights` (the one place they are written; the client's
    map_elevation.gd GRID_WALK / GRID_STEEP and grid.gd LEVEL_HEIGHT mirror them, tests/test_world_bake.py checks it):
    {"step_max", "climb_max", "rough_step_max"}. `recipe` is a parsed bake.json; left out, the shipped one."""
    recipe = shipped_recipe() if recipe is None else recipe
    heights = recipe["heights"]
    return {key: float(heights[key]) for key in ("step_max", "climb_max", "rough_step_max")}


def planes_tuning(recipe=None):
    """The planes stage's tuning numbers, bake.json's `planes_tuning` (an input of the bake, recorded with it; BAKE.9: they were read
    from PF_* names in the shell). `recipe` is a parsed bake.json; left out, the shipped one."""
    recipe = shipped_recipe() if recipe is None else recipe
    return dict(recipe["planes_tuning"])


_LIMITS = limits()
TUNING = planes_tuning()
STEP_MAX = _LIMITS["step_max"]
CLIMB_MAX = _LIMITS["climb_max"]
STEEP_MIN = _LIMITS["rough_step_max"]
FLAT_UNDER = 0.05
CLIFF_WORDS = words.CLIFF_WORDS          # bake/shared/words.py: the sheer words and the overhangs
CLIFF_WORDS_FROM = 1.5                 # the words only make a cliff of a drop this large
SIDE_DIRS = (("n", "north"), ("e", "east"), ("s", "south"), ("w", "west"))
SIDE_OUT = {"e": (1.0, 0.0), "w": (-1.0, 0.0), "n": (0.0, 1.0), "s": (0.0, -1.0)}


def shift(a, dy, dx, fill=False):
    """`a` moved by (dy, dx) points, `fill` where nothing came in: out[j, i] = a[j - dy, i - dx], so (1, 0) moves the picture one row
    down (south) and (0, 1) one column east. One direction for the whole bake: to read the neighbour at (dy, dx) take shift(a, -dy, -dx)."""
    out = np.full(a.shape, fill, a.dtype)
    H, W = a.shape
    ys, yd = (slice(0, H - dy), slice(dy, H)) if dy >= 0 else (slice(-dy, H), slice(0, H + dy))
    xs, xd = (slice(0, W - dx), slice(dx, W)) if dx >= 0 else (slice(-dx, W), slice(0, W + dx))
    out[yd, xd] = a[ys, xs]
    return out


def east_cells(box, i, per=FINE):
    """Where the point (column) `i` of a grid of `per` points to a cell lies, in cells east (the points' centres; `i` a number or an array).
    The one box-to-point formula of the bake, with north_cells(): the inline copies are linted (tests/test_world_bake.py)."""
    return box["west"] - 0.5 + (i + 0.5) / per


def north_cells(box, j, per=FINE):
    """Where the point (row) `j` lies, in cells north (rows run north to south)."""
    return box["north"] + 0.5 - (j + 0.5) / per


def east_units(box, i):
    """east_cells() at the fine points, in world units (x)."""
    return east_cells(box, np.asarray(i)) * CELL_UNITS


def north_units(box, j):
    """north_cells() at the fine points, in world units (z is its minus)."""
    return north_cells(box, np.asarray(j)) * CELL_UNITS


RECT_EPSILON = 0.001
FLOAT_NOISE = 1e-9
MEET_WITHIN = RECT_EPSILON + FLOAT_NOISE


def on_one_line(a, b):
    """Whether two rooms' sides at `a` and `b` (cells) lie on one line: at most the game's RECT_EPSILON apart. Whether two rooms meet is asked
    here and in the predicates below, never with a limit of the asker's own (docs/contracts/facts.json, rooms.meet)."""
    return abs(a - b) <= MEET_WITHIN


def line_of_each(places):
    """{place: the lowest place of its line} of sides at `places`: those on_one_line() with the lowest are one line."""
    out, line = {}, None
    for place in sorted(places):
        if line is None or not on_one_line(place, line):
            line = place
        out[place] = line
    return out


def sized(corners):
    """The rect (west, south, width, height) of the corners (west, south, east, north)."""
    return corners[0], corners[1], corners[2] - corners[0], corners[3] - corners[1]


def rect_overlaps(a, b):
    """The overlap of two rects (west, south, width, height) along each axis: (east-west, north-south), negative where there is a gap."""
    return min(a[0] + a[2], b[0] + b[2]) - max(a[0], b[0]), min(a[1] + a[3], b[1] + b[3]) - max(a[1], b[1])


def rects_overlap(a, b, touch=MEET_WITHIN):
    """Whether two rects share area: more than `touch` along each axis (under it they only meet along an edge or at a corner)."""
    ox, oy = rect_overlaps(a, b)
    return ox > touch and oy > touch


def rects_meet(a, b):
    """Whether two rects share area, an edge or a corner."""
    ox, oy = rect_overlaps(a, b)
    return ox >= -MEET_WITHIN and oy >= -MEET_WITHIN


def rects_touch(a, b):
    """Whether two rects that do not overlap meet along an edge or at a corner."""
    return not rects_overlap(a, b) and rects_meet(a, b)


def shared_side(a, b):
    """The side of rect `a` ("e", "w", "n", "s") on one line with the facing side of rect `b`, over a stretch both share; None where they
    share none. The game's RectIndex.stretch_between()."""
    ox, oy = rect_overlaps(a, b)
    if oy > MEET_WITHIN:
        if on_one_line(a[0] + a[2], b[0]):
            return "e"
        if on_one_line(a[0], b[0] + b[2]):
            return "w"
    if ox > MEET_WITHIN:
        if on_one_line(a[1] + a[3], b[1]):
            return "n"
        if on_one_line(a[1], b[1] + b[3]):
            return "s"
    return None


def sides_touch(a, b):
    """Whether two rects share a stretch of a side: the drawn rects of rooms side by side."""
    return shared_side(a, b) is not None


def side_touch(a, b, gap=0.0):
    """Whether two rects share a stretch of a side (0.1 cell at least, not only a corner), or face each other along one at most `gap`
    apart (water's and a bridge's reach over a gap)."""
    ox, oy = rect_overlaps(a, b)
    reach = max(gap + 1e-6, MEET_WITHIN)
    return (ox > 0.1 and oy > -reach) or (oy > 0.1 and ox > -reach)


def fine_dims(box):
    return (box["east"] - box["west"] + 1) * FINE, (box["north"] - box["south"] + 1) * FINE


def fine_points(rect, box):
    """(i0, i1, j0, j1), half open, of the fine points whose centres a rectangle in cells holds (rect_texels() at 8)."""
    west, south, width, height = rect
    columns, rows = fine_dims(box)
    i0 = max(0, math.ceil((west - box["west"] + 0.5) * FINE - 0.5))
    i1 = min(columns, math.ceil((west + width - box["west"] + 0.5) * FINE - 0.5))
    j0 = max(0, math.floor((box["north"] + 0.5 - (south + height)) * FINE - 0.5) + 1)
    j1 = min(rows, math.floor((box["north"] + 0.5 - south) * FINE - 0.5) + 1)
    return i0, max(i0, i1), j0, max(j0, j1)


def _axis(n_fine, n_coarse, texels, dtype=np.float32):
    f = np.clip((np.arange(n_fine) + 0.5) * (texels / FINE) - 0.5, 0.0, n_coarse - 1.0)
    i0 = np.floor(f).astype(np.int64)
    return i0, np.minimum(i0 + 1, n_coarse - 1), (f - i0).astype(dtype)


class Upsampler:
    """The coarse surface (rows x columns, `texels` to a cell) bilinearly upsampled to the fine points (texel centres, clamped at the box's
    edge), for windows (`block`) and single points (`at`). One class for the land's fine grid (bake/land/fine.py FineLand: float32 weights and
    values, the dtype of the land the file keeps) and for the surface's plates (surface_math: float64): `dtype` is that choice, kept
    as a parameter, not unified (BAKE.6: it is precision, not a drift; the blocks of a float64 caller are not cast)."""

    def __init__(self, box, coarse, texels, dtype=np.float64):
        self.box, self.coarse, self.texels, self.dtype = box, coarse, texels, np.dtype(dtype)
        self.columns, self.rows = fine_dims(box)
        self.x0, self.x1, self.wx = _axis(self.columns, coarse.shape[1], texels, self.dtype)
        self.y0, self.y1, self.wy = _axis(self.rows, coarse.shape[0], texels, self.dtype)

    def block(self, j0, j1, i0, i1, source=None):
        c = self.coarse if source is None else source
        y0, y1, wy = self.y0[j0:j1], self.y1[j0:j1], self.wy[j0:j1, None]
        x0, x1, wx = self.x0[i0:i1], self.x1[i0:i1], self.wx[None, i0:i1]
        top = c[y0][:, x0] * (1 - wx) + c[y0][:, x1] * wx
        bottom = c[y1][:, x0] * (1 - wx) + c[y1][:, x1] * wx
        return (top * (1 - wy) + bottom * wy).astype(self.dtype) if self.dtype == np.float32 else top * (1 - wy) + bottom * wy

    def at(self, js, is_, source=None):
        """Values at the points (js[k], is_[k])."""
        c = self.coarse if source is None else source
        y0, y1, wy = self.y0[js], self.y1[js], self.wy[js]
        x0, x1, wx = self.x0[is_], self.x1[is_], self.wx[is_]
        top = c[y0, x0] * (1 - wx) + c[y0, x1] * wx
        bottom = c[y1, x0] * (1 - wx) + c[y1, x1] * wx
        return (top * (1 - wy) + bottom * wy).astype(self.dtype) if self.dtype == np.float32 else top * (1 - wy) + bottom * wy


def cell_texels_of(x, y, box, texels, width):
    """The texels of one cell, as indices into the land's grid."""
    i0, j0 = (x - box["west"]) * texels, (box["north"] - y) * texels
    return [(j0 + dj) * width + i0 + di for dj in range(texels) for di in range(texels)]


def window_extreme(values, wide, deep, radius, pick):
    """The smallest (pick=min) or largest (pick=max) value within `radius` texels of each texel of a wide x deep
    grid in row order: a square window, the two axes one after the other. numpy's min/max pick an element, so the
    result is the same values as window_extreme_py()'s (B7, docs/tasks/optimize/PLAN.md); a grid holding a NaN, where
    Python's min/max depend on the order, takes window_extreme_py()."""
    if pick not in (min, max) or wide * deep == 0:
        return window_extreme_py(values, wide, deep, radius, pick)
    grid = np.asarray(values, dtype=np.float64).reshape(deep, wide)
    if np.isnan(grid).any():
        return window_extreme_py(values, wide, deep, radius, pick)
    return extreme_filter(grid, radius, pick is max).ravel().tolist()


def extreme_filter(a, radius, take_max):
    """The smallest (or largest) value within `radius` points of each point of a 2-D array: a square window, the two axes one after the
    other, the edges clamped (the array's dtype kept; the one min/max filter of the bake, window_extreme()'s and the mountains')."""
    reduce = np.max if take_max else np.min
    span = 2 * radius + 1
    out = np.pad(a, ((0, 0), (radius, radius)), mode="edge")
    out = reduce(np.lib.stride_tricks.sliding_window_view(out, span, axis=1), axis=2)
    out = np.pad(out, ((radius, radius), (0, 0)), mode="edge")
    return reduce(np.lib.stride_tricks.sliding_window_view(out, span, axis=0), axis=2)


def window_extreme_py(values, wide, deep, radius, pick):
    """window_extreme() in plain Python, any `pick` (the reference its test compares with)."""
    across = [0.0] * (wide * deep)
    for y in range(deep):
        row = values[y * wide:(y + 1) * wide]
        for x in range(wide):
            across[y * wide + x] = pick(row[max(0, x - radius):x + radius + 1])
    out = [0.0] * (wide * deep)
    for x in range(wide):
        column = across[x::wide]
        for y in range(deep):
            out[y * wide + x] = pick(column[max(0, y - radius):y + radius + 1])
    return out


def gauss_blur(values, wide, deep, sigma):
    """A Gaussian blur of a wide x deep grid in row order, separable, the edges held."""
    radius = max(1, int(math.ceil(3 * sigma)))
    kernel = [math.exp(-0.5 * (k / sigma) ** 2) for k in range(-radius, radius + 1)]
    total = sum(kernel)
    kernel = [k / total for k in kernel]
    across = [0.0] * (wide * deep)
    for y in range(deep):
        base = y * wide
        row = values[base:base + wide]
        padded = [row[0]] * radius + row + [row[-1]] * radius
        for x in range(wide):
            total = 0.0
            for k in range(2 * radius + 1):
                total += kernel[k] * padded[x + k]
            across[base + x] = total
    out = [0.0] * (wide * deep)
    for x in range(wide):
        column = across[x::wide]
        padded = [column[0]] * radius + column + [column[-1]] * radius
        for y in range(deep):
            total = 0.0
            for k in range(2 * radius + 1):
                total += kernel[k] * padded[y + k]
            out[y * wide + x] = total
    return out


def chamfer(sources, wide, deep):
    """How far each texel of a wide x deep grid lies from the nearest of `sources` (a set of local indices), in
    texels: the 3-4 chamfer distance, two passes."""
    far = 10 ** 9
    d = [0 if k in sources else far for k in range(wide * deep)]
    for y in range(deep):
        for x in range(wide):
            k = y * wide + x
            best = d[k]
            if x and d[k - 1] + 3 < best:
                best = d[k - 1] + 3
            if y:
                if d[k - wide] + 3 < best:
                    best = d[k - wide] + 3
                if x and d[k - wide - 1] + 4 < best:
                    best = d[k - wide - 1] + 4
                if x < wide - 1 and d[k - wide + 1] + 4 < best:
                    best = d[k - wide + 1] + 4
            d[k] = best
    for y in range(deep - 1, -1, -1):
        for x in range(wide - 1, -1, -1):
            k = y * wide + x
            best = d[k]
            if x < wide - 1 and d[k + 1] + 3 < best:
                best = d[k + 1] + 3
            if y < deep - 1:
                if d[k + wide] + 3 < best:
                    best = d[k + wide] + 3
                if x < wide - 1 and d[k + wide + 1] + 4 < best:
                    best = d[k + wide + 1] + 4
                if x and d[k + wide - 1] + 4 < best:
                    best = d[k + wide - 1] + 4
            d[k] = best
    return [value / 3.0 for value in d]


def smooth_step(value):
    t = min(1.0, max(0.0, value))
    return t * t * (3.0 - 2.0 * t)
