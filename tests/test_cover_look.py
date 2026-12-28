"""The look of the land cover (FEAT.290; bake/shared/cover_codecs.py, src/shared/world/shaders/cover_ground.gdshaderinc): rules any correct cover
satisfies, on the tables and on a made-up cover map, never a map's numbers.

  - every cover colour's luminance lies in a band round the land's grass (a photo picture is far lighter than the stylised palette);
  - the grass family draws no patch (the land's own grass), a wild grain crop edges as a natural ground, the natural boundary meanders;
  - a kind's colour is its picture's, nudged: every kind's tinted colour (in every state) stays near its layer's picture mean;
  - an accent only darkens or lightens a little: its colour stays inside the ground layers' light range;
  - every layer a table names is in the array, and the installed ground pack has them all (a short pack is said loudly in the game:
    WorldTerrain.ground_layers_problem()).

    python3 -m unittest tests.test_cover_look
"""
import os
import re
import sys
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, ROOT)
import numpy as np  # noqa: E402
from bake.shared import cover_codecs as cc  # noqa: E402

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
            if kind in ("tall_grass", "heath", "moss"):
                variants.append(cc.VARIANT_WILD)
                self.assertLessEqual(np.abs(np.asarray(row["tint"]) * cc.LUSH_TINT - 1.0).max(), cc.TINT_CAP_MOST)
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


if __name__ == "__main__":
    unittest.main()
