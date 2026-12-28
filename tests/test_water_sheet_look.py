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


if __name__ == "__main__":
    unittest.main()
