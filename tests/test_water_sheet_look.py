# tier: fast
# guards: assets/noise/wave_tile.png src/runtime/world/shaders/water_surface_body.gdshaderinc
"""The water sheet's room look (PERF.214): the foam seams read the prepared wave tile with thresholds that keep the share of
foam the old lattice noise gave, and the shore's lap foam is the same on both sides of its crest (FIX.1998).

    python3 -m unittest tests.test_water_sheet_look
"""
import math
import os
import re
import sys
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)
import fbm_tile  # noqa: E402
import numpy as np  # noqa: E402

SHADERS = os.path.join(ROOT, "src", "runtime", "world", "shaders")
OLD_SHARE_LOW = 0.225
OLD_SHARE_HIGH = 0.03
CREST = 0.35
FROM_CREST = 0.15
TILE_UNITS = 32.0


def constant(name):
    with open(os.path.join(SHADERS, "water_surface_body.gdshaderinc")) as handle:
        return float(re.search(r"const float %s = ([0-9.]+);" % name, handle.read()).group(1))


def glsl_pow(base, exponent):
    return math.nan if base < 0.0 else math.pow(base, exponent)


def lap_foam(margin, whitewater=0.0, peat=0.0):
    with open(os.path.join(SHADERS, "water_surface_body.gdshaderinc")) as handle:
        statements = re.findall(r"float (lap\w*) = ([^;]+);", handle.read())
    names = {"margin": margin, "whitewater": whitewater, "peat": peat, "exp": math.exp, "pow": glsl_pow}
    for name, expression in statements:
        names[name] = eval(expression, {"__builtins__": {}}, names)
    return names["lap"]


def share_above(threshold):
    height = fbm_tile.wave_tile()[..., 0].astype(np.float64) / 255.0
    return float((height > threshold).mean())


class Seams(unittest.TestCase):
    def test_the_low_threshold_keeps_the_old_foam_share(self):
        self.assertAlmostEqual(share_above(constant("SEAM_LOW")), OLD_SHARE_LOW, delta=0.04)

    def test_the_high_threshold_keeps_the_old_foam_share(self):
        self.assertAlmostEqual(share_above(constant("SEAM_HIGH")), OLD_SHARE_HIGH, delta=0.02)

    def test_the_foam_ramp_rises(self):
        self.assertLess(constant("SEAM_LOW"), constant("SEAM_HIGH"))


class Lap(unittest.TestCase):
    def test_the_foam_is_equal_at_equal_distances_from_its_crest(self):
        for whitewater in (0.0, 1.0):
            below = lap_foam(CREST - FROM_CREST, whitewater)
            self.assertAlmostEqual(below, lap_foam(CREST + FROM_CREST, whitewater))
            self.assertAlmostEqual(below, lap_foam(CREST, whitewater) * math.exp(-(FROM_CREST * 3.0) ** 2))

    def test_the_foam_peaks_at_its_crest(self):
        self.assertAlmostEqual(lap_foam(CREST), 0.3)
        self.assertAlmostEqual(lap_foam(CREST, whitewater=1.0), 0.7)


def sampled(x, y, scale=1.0):
    tile = fbm_tile.wave_tile()[..., 0].astype(np.float64) / 255.0
    size = tile.shape[0]
    u, v = x * scale / TILE_UNITS * size - 0.5, y * scale / TILE_UNITS * size - 0.5
    i, j = np.floor(u).astype(int), np.floor(v).astype(int)
    a, b = u - i, v - j
    top = tile[j % size, i % size] * (1.0 - a) + tile[j % size, (i + 1) % size] * a
    low = tile[(j + 1) % size, i % size] * (1.0 - a) + tile[(j + 1) % size, (i + 1) % size] * a
    return top * (1.0 - b) + low * b


def white_water():
    with open(os.path.join(SHADERS, "water_surface_body.gdshaderinc")) as handle:
        body = handle.read()
    bend = [float(n) for n in re.search(r"vec2 bent = .*\* vec2\(([0-9.]+), ([0-9.]+)\);", body).groups()]
    across, along = [float(n) for n in re.search(r"vec2 front = vec2\(streak_at\.x \* ([0-9.]+), streak_at\.y \* ([0-9.]+)\)", body).groups()]
    low, high, chopped = [float(n) for n in re.search(r"smoothstep\(([0-9.]+), ([0-9.]+), crests \+ \(chop\.x - 0\.5\) \* ([0-9.]+)\)", body).groups()]
    spots = np.arange(0.0, 40.0, 0.1)
    x, y = np.meshgrid(spots, spots)
    swell, chop, churn = sampled(x, y, 0.5), sampled(x + 5.3, y + 1.9, 1.6), sampled(x * 0.8 + 11.0, y * 0.8 + 3.0, 0.9)
    crests = sampled(x * 1.9 * across + (churn - 0.5) * bend[0], y * 0.38 * along + (swell - 0.5) * bend[1])
    share = np.clip((crests + (chop - 0.5) * chopped - low) / (high - low), 0.0, 1.0)
    return share * share * (3.0 - 2.0 * share)


def longest_run(white):
    best = 0
    for line in white:
        run = 0
        for spot in line:
            run = run + 1 if spot else 0
            best = max(best, run)
    return best * 0.1


class WhiteWater(unittest.TestCase):
    def test_the_foam_leaves_water_between_its_crests(self):
        self.assertTrue(0.15 < white_water().mean() < 0.5, white_water().mean())

    def test_the_crests_lie_across_the_current(self):
        foam = white_water()
        self.assertGreater(np.abs(np.diff(foam, axis=0)).mean(), np.abs(np.diff(foam, axis=1)).mean() * 1.2)

    def test_no_bar_of_foam_runs_straight_along_the_current(self):
        self.assertLess(longest_run((white_water() > 0.5).T), 6.0)


if __name__ == "__main__":
    unittest.main()
