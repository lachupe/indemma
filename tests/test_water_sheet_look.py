# tier: fast
# guards: assets/noise/wave_tile.png src/runtime/world/shaders/water_surface_body.gdshaderinc
"""The water sheet's room look (PERF.214): the foam seams read the prepared wave tile with thresholds that keep the share of
foam the old lattice noise gave,.

    python3 -m unittest tests.test_water_sheet_look
"""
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


def constant(name):
    with open(os.path.join(SHADERS, "water_surface_body.gdshaderinc")) as handle:
        return float(re.search(r"const float %s = ([0-9.]+);" % name, handle.read()).group(1))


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


if __name__ == "__main__":
    unittest.main()
