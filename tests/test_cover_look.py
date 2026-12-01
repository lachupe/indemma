"""The look of the land cover (FEAT.290; bake/cover_codecs.py, src/runtime/world/shaders/cover_ground.gdshaderinc): rules any correct cover
satisfies, on the tables and on a made-up cover map, never a map's numbers.

  - every cover colour's luminance lies in a band round the land's grass (a photo picture is far lighter than the stylised palette);
  - the grass family draws no patch (the land's own grass), a wild grain crop edges as a natural ground, the natural boundary meanders;
  - a kind's colour is its picture's, nudged: every kind's tinted colour (in every state) stays near its layer's picture mean;
  - an accent only darkens or lightens a little: its colour stays inside the ground layers' light range;
  - kinds meet along a wandering soft line, never along the cells' lines; the region runs through with no room squares, a room's own ground a
    patch round its middle sized by its class, faded from afar (a numpy twin of cover_read()'s weights);
  - every layer a table names is in the array, and the installed ground pack has them all (a short pack is said loudly in the game:
    WorldTerrain.ground_layers_problem()).

    PYTHONHASHSEED=0 python3 -m unittest tests.test_cover_look
"""
import os
import re
import sys
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, ROOT)
import numpy as np  # noqa: E402
from bake import cover_codecs as cc  # noqa: E402

PACK = os.path.join(ROOT, "assets", "ground", "ground_albedo_height.webp")
# How far (sRGB, 0..1, Euclidean) a kind's colour may lie from its layer's untinted colour: growing, and in its worst state; and how far
# that untinted colour (the picture's mean, muted) may lie from the picture's own mean.
NEAR_PICTURE = 0.10
NEAR_PICTURE_STATE = 0.16
MUTED_FROM_MEAN = 0.13
# A kind's luminance (growing, plain) over the palette grass's: most grounds within 0.8..1.2 (the layer's band 0.85..1.15 and a gentle tint), the
# pale ones at most 1.35, the dark ones at least 0.6.
PALE_KINDS = ("sand", "dunes", "salt", "gravel", "chalk")
DARK_KINDS = ("mud", "peat", "ash", "loam", "bare_rock")
PLAIN_BAND = (0.8, 1.2)
PALE_MOST = 1.35
DARK_LEAST = 0.6
# The share of the line between two kinds that may lie within ON_LINE units of a cell's line (a line along the cells has all of it;
# a line wandering evenly about 2 * ON_LINE / 16 per axis).
ON_LINE = 0.75
MOST_ON_LINE = 0.5


def to_srgb(c):
    c = np.clip(np.asarray(c, np.float64), 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1.0 / 2.4) - 0.055)


_PACK_MEANS = {}


def pack_means():
    """The installed pack's per-layer mean colours (sRGB 0..1), None without the pack."""
    if "means" not in _PACK_MEANS:
        _PACK_MEANS["means"] = None
        if os.path.exists(PACK):
            from PIL import Image
            Image.MAX_IMAGE_PIXELS = None
            rows, cols = slices()
            image = Image.open(PACK).convert("RGB")
            image = image.reduce(4)
            a = np.asarray(image, np.float64) / 255.0
            h, w = a.shape[0] // rows, a.shape[1] // cols
            _PACK_MEANS["means"] = [a[(n // cols) * h:(n // cols + 1) * h, (n % cols) * w:(n % cols + 1) * w].reshape(-1, 3).mean(0)
                                    for n in range(rows * cols)]
    return _PACK_MEANS["means"]


def slices():
    """(vertical, horizontal) slices of the pack's import."""
    text = open(PACK + ".import", encoding="utf-8").read()
    return int(re.search(r"slices/vertical=(\d+)", text).group(1)), int(re.search(r"slices/horizontal=(\d+)", text).group(1))


def picture_mean(layer):
    means = pack_means()
    return np.asarray(means[layer] if means is not None else cc.LAYER_MEAN[layer])


def drawn_kinds():
    return [k for k in cc.BASE_KINDS if k not in ("unknown",) + cc.UNDRAWN_BASE]


# --- a numpy twin of cover_read()'s weights (cover_ground.gdshaderinc) ------------------------------------------------------------------------
def cell_hash(x, y):
    with np.errstate(over="ignore"):
        h = (np.asarray(x).astype(np.int64).astype(np.uint32) * np.uint32(1597334677)) ^ \
            (np.asarray(y).astype(np.int64).astype(np.uint32) * np.uint32(3812015801))
        h ^= h >> np.uint32(15)
        h *= np.uint32(2246822519)
        h ^= h >> np.uint32(13)
    return (h & np.uint32(16777215)).astype(np.float64) / 16777215.0


def edge_noise(px, py):
    ix, iy = np.floor(px), np.floor(py)
    fx, fy = px - ix, py - iy
    fx, fy = fx * fx * (3.0 - 2.0 * fx), fy * fy * (3.0 - 2.0 * fy)
    a, b = cell_hash(ix, iy), cell_hash(ix + 1, iy)
    c, d = cell_hash(ix, iy + 1), cell_hash(ix + 1, iy + 1)
    return (a + (b - a) * fx) + ((c + (d - c) * fx) - (a + (b - a) * fx)) * fy


def wander(x, y, warp=cc.COVER_WARP):
    wx, wy = np.zeros_like(x), np.zeros_like(y)
    for amp, length, turn in warp:
        px = (np.cos(turn) * x - np.sin(turn) * y) / length
        py = (np.sin(turn) * x + np.cos(turn) * y) / length
        wx += (edge_noise(px + 3.1, py + 8.3) - 0.5) * 2.0 * amp
        wy += (edge_noise(px + 41.9, py + 12.7) - 0.5) * 2.0 * amp
    return wx, wy


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def ground_weights(region, x, y, own=None, patch=None, warp=cc.COVER_WARP, sharp_east=None, sharp_south=None, crops=(), fade=0.0):
    """Each kind's weight at points (x east, y south, units; 16 to a cell) as cover_read() draws a natural ground: the wandered point's four
    nearest cells give their region (region[row, column], one kind a cell here, 0 none) by smooth weights (each axis the smoothstep of the way
    toward the neighbour), a cell across a side flagged in sharp_east / sharp_south (bool cell grids: the cell's east / south side) weighing 0;
    each cell's room lays its own kind (own[row, column]) as a patch of its class (patch[row, column], cc.patch_weight(); the home room's patch
    runs whole to a sharp side; none for a crop room), faded by `fade`, the patches sharing 1 where they sum past it. The edge's grain is left
    out. Returns [..., kinds]."""
    own = region if own is None else own
    patch = np.zeros(region.shape, int) if patch is None else patch
    wx, wy = wander(x, y, warp)
    r = np.stack([(x + wx) / 16.0, (y + wy) / 16.0], -1)
    home = np.floor(r).astype(int)
    sx = np.where(r[..., 0] - home[..., 0] >= 0.5, 1, -1)
    sy = np.where(r[..., 1] - home[..., 1] >= 0.5, 1, -1)
    h, w = region.shape
    at = [(home[..., 0], home[..., 1]), (home[..., 0] + sx, home[..., 1]), (home[..., 0], home[..., 1] + sy), (home[..., 0] + sx, home[..., 1] + sy)]
    inside = lambda c: (c[0] >= 0) & (c[0] < w) & (c[1] >= 0) & (c[1] < h)
    grid = lambda g, c: np.where(inside(c), g[np.clip(c[1], 0, h - 1), np.clip(c[0], 0, w - 1)], 0)
    flag = lambda g, c: np.zeros(x.shape, bool) if g is None else grid(g, c).astype(bool)
    see1 = ~flag(sharp_east, (np.minimum(at[0][0], at[1][0]), at[0][1]))
    see2 = ~flag(sharp_south, (at[0][0], np.minimum(at[0][1], at[2][1])))
    see3 = (see1 & ~flag(sharp_south, (at[1][0], np.minimum(at[1][1], at[3][1])))) | (see2 & ~flag(sharp_east, (np.minimum(at[2][0], at[3][0]), at[2][1])))
    see = [np.ones(x.shape, bool), see1, see2, see3]
    o = np.abs(r - home - 0.5)
    t = o * o * (3.0 - 2.0 * o)
    rw = [(1 - t[..., 0]) * (1 - t[..., 1]), t[..., 0] * (1 - t[..., 1]), (1 - t[..., 0]) * t[..., 1], t[..., 0] * t[..., 1]]
    rw = [np.where(sk, wk, 0.0) for sk, wk in zip(see, rw)]
    rw_sum = np.sum(rw, axis=0)
    pw = []
    for k, c in enumerate(at):
        dvx, dvy = r[..., 0] - c[0] - 0.5, r[..., 1] - c[1] - 0.5
        if k == 0:
            dvx, dvy = np.where(see1, dvx, 0.0), np.where(see2, dvy, 0.0)
        cls = grid(patch, c)
        ok = see[k] & (cls > 0) & ~np.isin(grid(own, c), list(crops))
        d = np.hypot(dvx, dvy)
        weight = np.zeros(x.shape)
        for p in range(1, len(cc.PATCHES)):
            weight = np.where(cls == p, cc.patch_weight(p, d), weight)
        pw.append(np.where(ok, weight, 0.0) * (1.0 - fade))
    p_sum = np.sum(pw, axis=0)
    p_scale = np.where(p_sum > 1.0, 1.0 / np.maximum(p_sum, 1e-12), 1.0)
    region_w = (1.0 - p_sum * p_scale) / np.maximum(rw_sum, 1e-12)
    out = np.zeros(x.shape + (int(max(region.max(), own.max())) + 1,))
    idx = np.indices(x.shape)
    for k, c in enumerate(at):
        np.add.at(out, (*idx, grid(region, c)), rw[k] * region_w)
        np.add.at(out, (*idx, grid(own, c)), pw[k] * p_scale)
    return out


def field_weights(region, crops, x, y, own=None, **kw):
    """A numpy twin of cover_read()'s planted fields: a point in a crop room (own) is read unwandered; the field fills the room but a FIELD_MARGIN
    strip, the strip being the field cell's region (grass-like kind 0 where it has none); a point elsewhere is ground_weights() (no field there)."""
    own = region if own is None else own
    h, w = own.shape
    out = np.zeros(x.shape + (int(max(region.max(), own.max())) + 1,))
    soft = ground_weights(region, x, y, own=own, crops=crops, **kw)
    for idx in np.ndindex(x.shape):
        cx, cy = int(x[idx] // 16), int(y[idx] // 16)
        if own[cy, cx] not in crops:
            out[idx] = soft[idx]
            continue
        fx, fy = x[idx] / 16.0 - cx - 0.5, y[idx] / 16.0 - cy - 0.5
        ox, oy = abs(fx) - (0.5 - cc.FIELD_MARGIN), abs(fy) - (0.5 - cc.FIELD_MARGIN)
        strip = float(smoothstep(-cc.FIELD_EDGE_BAND, cc.FIELD_EDGE_BAND, max(ox, oy)))
        out[idx][own[cy, cx]] = 1.0 - strip
        out[idx][region[cy, cx]] += strip
    return out


def made_up_cover(seed=7, cells=12, kinds=3):
    return np.random.default_rng(seed).integers(0, kinds, (cells, cells))


def on_line_share(kinds, step=0.5, **kw):
    """The share of the points where the leading kind changes that lie within ON_LINE units of a cell's line (inner cells only)."""
    n = kinds.shape[0]
    y, x = np.mgrid[16.0:16.0 * (n - 1):step, 16.0:16.0 * (n - 1):step]
    lead = ground_weights(kinds, x, y, **kw).argmax(-1)
    edge = np.zeros(lead.shape, bool)
    edge[:, :-1] |= lead[:, :-1] != lead[:, 1:]
    edge[:-1, :] |= lead[:-1, :] != lead[1:, :]
    fx, fy = np.mod(x[edge], 16.0), np.mod(y[edge], 16.0)
    near = (np.minimum(fx, 16.0 - fx) < ON_LINE) | (np.minimum(fy, 16.0 - fy) < ON_LINE)
    return float(near.mean()), int(edge.sum())


class Colours(unittest.TestCase):
    def test_layer_means_are_the_packs(self):
        means = pack_means()
        if means is None:
            self.skipTest("no ground pack installed (assets/ground)")
        for n, name in enumerate(cc.LAYERS):
            self.assertLess(np.abs(np.asarray(cc.LAYER_MEAN[n]) - means[n]).max(), 0.012, "%s: LAYER_MEAN is not its picture's mean" % name)

    def test_tints_are_gentle_multiplies(self):
        for row in cc.BASE_ROWS:
            cap = cc.TINT_CAPS.get(row["name"], cc.TINT_CAP)
            self.assertLessEqual(cap, cc.TINT_CAP_MOST)
            self.assertLessEqual(np.abs(np.asarray(row["tint"]) - 1.0).max(), cap + 1e-9, row["name"])
        self.assertLessEqual(np.abs(np.asarray(cc.CRACKED_TINT) - 1.0).max(), cc.TINT_CAP)
        for name, (mul, desat, char, _dry) in cc.STATE_ROWS.items():
            self.assertLessEqual(np.abs(np.asarray(mul) - 1.0).max(), cc.STATE_CAP + 1e-9, name)
            self.assertLessEqual(desat, 0.5, name)
        self.assertGreaterEqual(cc.CHAR_DARK, 0.6)
        for row in cc.ACCENT_ROWS:
            self.assertLessEqual(np.abs(np.asarray(row["tint"]) - 1.0).max(), cc.ACCENT_CAP + 1e-9, row["name"])
        self.assertLessEqual(cc.ACCENT_MOST, 0.6)

    def test_every_kind_stays_near_its_picture(self):
        for layer in cc.GROUND_LAYERS:
            if layer < 3:
                continue          # the grass layers draw the land's palette grass
            # the picture's hue (its chroma ratios) is kept; only the luminance is held in the band
            c, m = cc.layer_colour(layer), cc.srgb_to_linear(cc.LAYER_MEAN[layer])
            self.assertLess(float(np.abs(c / (c @ cc.LUMA) - (m @ cc.LUMA + (m - m @ cc.LUMA) * cc.layer_chroma(layer)) / (m @ cc.LUMA)).max()), 1e-6,
                            "%s's hue is not its picture's" % cc.LAYERS[layer])
        for kind in drawn_kinds():
            row = cc.BASE_ROWS[cc.B[kind]]
            variants = [cc.VARIANT_PLAIN] + ([cc.VARIANT_CRACKED] if row["layer_a"] == cc.L["packed_earth"] else [])
            for variant in variants:
                layer = cc.L["cracked_earth"] if variant == cc.VARIANT_CRACKED else row["layer_a"]
                plain = to_srgb(cc.layer_colour(layer))
                worst = 0.0
                for state in cc.STATES:
                    d = float(np.linalg.norm(to_srgb(cc.kind_colour(kind, state, variant)) - plain))
                    if state == "growing":
                        self.assertLess(d, NEAR_PICTURE, "%s (%s) is %.3f from its picture's colour" % (kind, cc.LAYERS[layer], d))
                    worst = max(worst, d)
                self.assertLess(worst, NEAR_PICTURE_STATE, "%s (%s) in some state is %.3f from its picture" % (kind, cc.LAYERS[layer], worst))
            if row["layer_b"] >= 0:
                d = float(np.linalg.norm(to_srgb(cc.kind_colour(kind, layer=row["layer_b"])) - to_srgb(cc.layer_colour(row["layer_b"]))))
                self.assertLess(d, NEAR_PICTURE, "%s's layer B" % kind)

    def test_every_kind_is_held_in_a_band_round_the_grass(self):
        g = cc.grass_luma()
        for kind in drawn_kinds():
            for state in ("growing", "harvested", "withered"):
                ratio = float(cc.kind_colour(kind, state) @ cc.LUMA) / g
                slack = 1.0 if state == "growing" else 1.0 + cc.STATE_CAP      # a state's multiplier moves the light a little
                if kind in PALE_KINDS:
                    self.assertLessEqual(ratio, PALE_MOST * slack, "%s %s: x%.2f the grass" % (kind, state, ratio))
                elif kind in DARK_KINDS:
                    self.assertGreaterEqual(ratio, DARK_LEAST / slack, "%s %s: x%.2f the grass" % (kind, state, ratio))
                else:
                    self.assertTrue(PLAIN_BAND[0] / slack <= ratio <= PLAIN_BAND[1] * slack, "%s %s: x%.2f the grass" % (kind, state, ratio))
        for layer in cc.GROUND_LAYERS:
            lo, hi = cc.layer_light(layer)
            self.assertTrue(lo <= hi <= PALE_MOST and lo >= DARK_LEAST, cc.LAYERS[layer])

    def test_the_grass_family_is_the_lands_own_grass(self):
        grass = {row["name"] for row in cc.BASE_ROWS if row["grass"]}
        self.assertEqual(grass, set(cc.GRASS_FAMILY))
        self.assertTrue({"unknown", "grass", "meadow", "turf", "pasture"} <= grass)
        for kind in ("tall_grass", "dry_grass", "heath", "crop_grain", "sand", "moss"):
            self.assertNotIn(kind, grass)

    def test_a_wild_crop_is_no_plot(self):
        self.assertIn(cc.VARIANT_WILD, range(cc.VARIANT_MASK + 1))
        self.assertNotIn(cc.VARIANT_WILD, (cc.VARIANT_PLAIN, cc.VARIANT_CRACKED, cc.VARIANT_STUBBLE))

    def test_accents_stay_in_the_grounds_light_range(self):
        lo, hi = cc.light_range()
        self.assertLess(lo, hi)
        for kind in drawn_kinds():
            for variant in (cc.VARIANT_PLAIN, cc.VARIANT_CRACKED):
                ground = cc.kind_colour(kind, "growing", variant)
                for accent in cc.ACCENT_KINDS[1:]:
                    for grain in (1.0 - cc.ACCENT_GRAIN, 1.0, 1.0 + cc.ACCENT_GRAIN):
                        lum = float(cc.accent_colour(ground, accent, grain) @ cc.LUMA)
                        self.assertTrue(lo - 1e-9 <= lum <= hi + 1e-9, "%s over %s: %.3f outside %.3f..%.3f" % (accent, kind, lum, lo, hi))


class Layers(unittest.TestCase):
    def test_every_table_layer_is_in_the_array(self):
        self.assertEqual(len(cc.LAYER_MEAN), cc.LAYER_COUNT)
        named = [r["layer_a"] for r in cc.BASE_ROWS] + [r["layer_b"] for r in cc.BASE_ROWS] + [r["layer"] for r in cc.ACCENT_ROWS] \
            + [r["layer"] for r in cc.ROAD_SURFACE_ROWS] + [r["layer"] for r in cc.FLOOR_ROWS] + [r["layer"] for r in cc.ROCK_ROWS] \
            + [cc.L["cracked_earth"]] + list(cc.GROUND_LAYERS)
        past = sorted({n for n in named if n >= cc.LAYER_COUNT})
        self.assertEqual(past, [], "layers past the array's %d: %s" % (cc.LAYER_COUNT, past))

    def test_installed_pack_has_every_layer(self):
        if not os.path.exists(PACK + ".import"):
            self.skipTest("no ground pack installed (assets/ground)")
        rows, cols = slices()
        self.assertEqual(rows * cols, cc.LAYER_COUNT, "the ground pack's import cuts %d x %d = %d layers; the cover draws %d" % (
            cols, rows, rows * cols, cc.LAYER_COUNT))
        if os.path.exists(PACK):
            from PIL import Image
            Image.MAX_IMAGE_PIXELS = None
            w, h = Image.open(PACK).size
            self.assertEqual(w // cols, h // rows, "the pack's slices are not square: %d x %d over %d x %d" % (w, h, cols, rows))


class Edges(unittest.TestCase):
    def test_regions_meet_off_the_cells_lines(self):
        for seed in (7, 11, 23):
            share, count = on_line_share(made_up_cover(seed))
            self.assertGreater(count, 200)
            self.assertLess(share, MOST_ON_LINE, "seed %d: %.0f%% of the kinds' meeting line lies on the cells' lines" % (seed, share * 100))

    def test_the_measure_sees_a_quilt(self):
        # with no wander the meeting line is the cells' own: the measure must say so, or the test above proves nothing
        share, _count = on_line_share(made_up_cover(7), warp=())
        self.assertGreater(share, 0.6)

    def test_the_region_runs_through_with_no_room_squares(self):
        region = made_up_cover(5, cells=8, kinds=4)
        y, x = np.mgrid[16.0:112.0:0.25, 16.0:112.0:0.25]
        kw = ground_weights(region, x, y, warp=())
        np.testing.assert_allclose(kw.sum(-1), 1.0, atol=1e-9)
        # one smooth blend: no step anywhere, not even on the cells' lines; 50/50 on the line between two cells of different regions
        self.assertLess(float(np.abs(np.diff(kw, axis=1)).max()), 0.03)
        self.assertLess(float(np.abs(np.diff(kw, axis=0)).max()), 0.03)
        two = np.zeros((3, 4), int)
        two[:, 2:] = 1
        line = ground_weights(two, np.array([32.0]), np.array([24.0]), warp=())[0]
        self.assertAlmostEqual(float(line[1]), 0.5, places=6)
        # no room pure in its middle: a cell between others of another region is a blend there, never a square of its own
        lone = np.zeros((5, 5), int)
        lone[2, 2] = 1
        self.assertAlmostEqual(float(ground_weights(lone, np.array([40.0]), np.array([40.0]), warp=())[0, 1]), 1.0)
        self.assertLess(float(ground_weights(lone, np.array([40.0 + 7.0]), np.array([40.0]), warp=())[0, 1]), 0.6)

    def own_at(self, cls, dx, dy, fade=0.0):
        region = np.zeros((5, 5), int)
        own = np.zeros((5, 5), int)
        patch = np.zeros((5, 5), int)
        own[2, 2], patch[2, 2] = 1, cls
        mid = 2 * 16.0 + 8.0
        return float(ground_weights(region, np.array([mid + dx * 16.0]), np.array([mid + dy * 16.0]), own=own, patch=patch, warp=(),
                                    fade=fade)[0, 1])

    def test_whole_room_words_fill_the_room_and_meet_the_neighbours_half_and_half(self):
        for ang in np.linspace(0.0, 2 * np.pi, 13):
            for d in (0.0, 0.15, cc.PATCH_ROWS[cc.PATCH_WHOLE][0]):
                self.assertAlmostEqual(self.own_at(cc.PATCH_WHOLE, d * np.cos(ang), d * np.sin(ang)), 1.0, places=6)
        for edge in (-0.5, 0.5):
            self.assertAlmostEqual(self.own_at(cc.PATCH_WHOLE, edge, 0.0), 0.5, places=6)
            self.assertAlmostEqual(self.own_at(cc.PATCH_WHOLE, 0.0, edge), 0.5, places=6)
        self.assertAlmostEqual(self.own_at(cc.PATCH_WHOLE, cc.PATCH_ROWS[cc.PATCH_WHOLE][1] + 0.001, 0.0), 0.0, places=6)
        # round, not square, and one smooth fall from the middle outward
        self.assertLess(self.own_at(cc.PATCH_WHOLE, 0.28, 0.28), 1.0 - 1e-3)
        row = np.array([self.own_at(cc.PATCH_WHOLE, dx, 0.0) for dx in np.linspace(0.0, 1.0, 201)])
        self.assertLess(float(np.abs(np.diff(row)).max()), 0.03)
        self.assertTrue(np.all(np.diff(row) <= 1e-9), "monotone from the middle outward")

    def test_a_plain_reading_is_a_patch_of_about_four_tenths_of_a_room_and_weaker_ones_smaller(self):
        self.assertAlmostEqual(self.own_at(cc.PATCH_PLAIN, 0.0, 0.0), 1.0)
        self.assertAlmostEqual(self.own_at(cc.PATCH_PLAIN, 0.25, 0.0), 1.0)          # whole in its core
        self.assertTrue(0.3 < self.own_at(cc.PATCH_PLAIN, 0.4, 0.0) < 0.7)
        self.assertLess(self.own_at(cc.PATCH_PLAIN, 0.0, 0.5), 0.05)                 # the room's sides are the region's
        self.assertEqual(self.own_at(cc.PATCH_PLAIN, 0.55, 0.0), 0.0)
        low = self.own_at(cc.PATCH_LOW, 0.0, 0.0)
        self.assertTrue(0.6 < low < 0.8)
        self.assertTrue(0.2 < self.own_at(cc.PATCH_LOW, 0.3, 0.0) < 0.5)
        self.assertEqual(self.own_at(cc.PATCH_LOW, 0.46, 0.0), 0.0)
        filled = self.own_at(cc.PATCH_FILLED, 0.0, 0.0)
        self.assertTrue(0.4 < filled < 0.6)
        self.assertTrue(0.1 < self.own_at(cc.PATCH_FILLED, 0.25, 0.0) < 0.4)
        self.assertEqual(self.own_at(cc.PATCH_FILLED, 0.41, 0.0), 0.0)
        self.assertEqual(self.own_at(cc.PATCH_NONE, 0.0, 0.0), 0.0)

    def test_patches_fade_toward_the_region_from_afar(self):
        for dist in (0.0, 80.0, 200.0, 500.0):
            fade = float(cc.far_fade(dist))
            self.assertAlmostEqual(self.own_at(cc.PATCH_WHOLE, 0.0, 0.0, fade=fade), 1.0 - fade, places=6)

    def test_the_natural_boundary_meanders_by_about_half_a_room(self):
        # the wander of a point stays within half a room or so, and is no nearly-straight shift (it varies over a few rooms)
        y, x = np.mgrid[0.0:320.0:2.0, 0.0:320.0:2.0]
        wx, wy = wander(x, y)
        self.assertLess(float(np.abs(wx).max()), 0.7 * 16.0)
        self.assertGreater(float(wx.std()), 0.12 * 16.0)
        self.assertGreater(float(wx.max() - wx.min()), 0.5 * 16.0)

    def test_a_field_is_a_plot_with_a_narrow_fade_at_its_inset_edge(self):
        crop = cc.B["crop_grain"]
        self.assertEqual(cc.crop_range()[0], min(cc.B[k] for k in cc.CROP_KINDS))
        region = np.zeros((3, 5), int) + 1               # a region of kind 1 all round, the field in column 2
        own = region.copy()
        own[1, 2] = crop
        y = np.full((1, 2000), 24.0)
        x = np.linspace(16.0 * 1.5, 16.0 * 3.5, 2000)[None, :] + 0 * y
        xs = x[0]
        w = field_weights(region, {crop}, x, y, own=own)[0]
        edge_l = 16.0 * (2 + cc.FIELD_MARGIN)
        edge_r = 16.0 * (3 - cc.FIELD_MARGIN)
        band = 16.0 * cc.FIELD_EDGE_BAND
        self.assertTrue(np.all(w[(xs > edge_l + band + 1e-6) & (xs < edge_r - band - 1e-6)][:, crop] == 1.0))
        self.assertTrue(np.all(w[(xs < edge_l - band - 1e-6) | (xs > edge_r + band + 1e-6)][:, crop] == 0.0))
        for edge in (edge_l, edge_r):
            self.assertAlmostEqual(float(w[np.argmin(abs(xs - edge))][crop]), 0.5, delta=0.02)
        partial = (w[:, crop] > 1e-9) & (w[:, crop] < 1 - 1e-9)
        self.assertLessEqual(float(np.ptp(xs[partial & (xs < 16.0 * 2.5)])), 2 * band + 0.05)
        # the headland strip is the land's region round the field
        strip = (xs > edge_r + band + 1e-6) & (xs < 16.0 * 3)
        self.assertTrue(np.all(w[strip][:, 1] == 1.0))

    def test_a_natural_ground_stops_at_a_field_edge_and_the_field_stays_straight(self):
        crop = cc.B["crop_grain"]
        region = np.zeros((5, 5), int) + 1
        own = region.copy()
        own[2, 2] = crop
        own[2, 1], region[2, 1] = 2, 2
        y = np.full((1, 400), 40.0)
        x = np.linspace(16.0 * 1.0, 16.0 * 2.0 - 1e-3, 400)[None, :] + 0 * y
        w = field_weights(region, {crop}, x, y, own=own, warp=())[0]
        self.assertTrue(np.all(w[:, crop] == 0.0), "a natural point holds no field")
        inside = field_weights(region, {crop}, np.array([[16.0 * 2.5]]), np.array([[40.0]]), own=own, warp=())[0, 0]
        self.assertEqual(float(inside[crop]), 1.0)

    def test_a_sharp_side_stays_a_step(self):
        region = np.zeros((4, 4), int)
        region[:, 2:] = 1
        east = np.zeros(region.shape, bool)
        east[:, 1] = True                                # the line between columns 1 and 2
        y, x = np.mgrid[24.0:40.0:2.0, 28.0:36.0:0.5]
        w = ground_weights(region, x, y, warp=(), sharp_east=east)[..., 1]
        self.assertTrue(np.all((w < 1e-9) | (w > 1 - 1e-9)), "a blend across a sharp side")
        soft = ground_weights(region, x, y, warp=())[..., 1]
        self.assertTrue(np.any((soft > 0.05) & (soft < 0.95)))
        # a room's own patch runs whole to the sharp side: no region of the far side leaks in
        own = region.copy()
        patch = np.zeros(region.shape, int)
        own[1, 1], patch[1, 1] = 2, cc.PATCH_PLAIN
        at_line = ground_weights(region, np.array([31.9]), np.array([24.0]), own=own, patch=patch, warp=(), sharp_east=east)[0]
        self.assertAlmostEqual(float(at_line[1]), 0.0, places=9)


if __name__ == "__main__":
    unittest.main()
