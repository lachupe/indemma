from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT)]

from tools.house_lab import lorien_city, lorien_parts, part_mesh  # noqa: E402


class LorienFletDressingTest(unittest.TestCase):
    def test_flet_chime_drape_and_screen_glbs_have_valid_bounds(self):
        folder = ROOT / "assets/house_parts/lorien"
        self.assertIn("flet-drape", lorien_parts.PARTS)
        low_c, high_c = part_mesh.bounds(part_mesh.read(folder / "flet-chime.glb"))
        self.assertLess(low_c[1], -0.8)
        self.assertAlmostEqual(high_c[1], 0.0, places=2)

        low_d, high_d = part_mesh.bounds(part_mesh.read(folder / "flet-drape.glb"))
        self.assertGreater(high_d[0] - low_d[0], 1.4)
        self.assertLess(low_d[1], -2.3)
        self.assertGreaterEqual(high_d[1], -0.05)

        low_s, high_s = part_mesh.bounds(part_mesh.read(folder / "screen-open.glb"))
        self.assertGreater(high_s[0] - low_s[0], 4.8)
        self.assertGreater(high_s[1] - low_s[1], 2.5)

    def test_mallorn_frames_carries_chimes_drapes_and_dividers_without_altering_rails(self):
        table = json.loads((ROOT / "data/house_kit/mallorn_frames.json").read_text(encoding="utf-8"))
        flets = table["flets"]
        self.assertEqual(lorien_city.CHIMES, {"22015": "west"})
        self.assertEqual(lorien_city.DRAPES, {"22017": True})
        self.assertEqual(lorien_city.DIVIDERS, {"22035": True})

        self.assertEqual(flets["22015"]["chimes"], "west")
        self.assertEqual(flets["22015"]["rail"], "low")
        self.assertTrue(flets["22017"]["drapes"])
        self.assertEqual(flets["22017"]["rail"], "")
        self.assertTrue(flets["22035"]["dividers"])
        self.assertEqual(flets["22035"]["rail"], "low")

        for rid, row in flets.items():
            if rid != "22015":
                self.assertNotIn("chimes", row, rid)
            if rid != "22017":
                self.assertNotIn("drapes", row, rid)
            if rid != "22035":
                self.assertNotIn("dividers", row, rid)

    def test_mallorn_flet_clearances_above_rail_deck_and_22035_ladder(self):
        src = (ROOT / "src/runtime/rooms/mallorn_flet.gd").read_text(encoding="utf-8")
        for token in ("build_chimes", "build_drapes", "build_dividers", "flet-chime", "flet-drape"):
            self.assertIn(token, src)

        folder = ROOT / "assets/house_parts/lorien"
        low_c, _ = part_mesh.bounds(part_mesh.read(folder / "flet-chime.glb"))
        self.assertGreater(2.85 + low_c[1], 1.1)

        low_d, _ = part_mesh.bounds(part_mesh.read(folder / "flet-drape.glb"))
        self.assertGreater(2.75 + low_d[1], 0.15)

        half_w = 2.65 * 0.75
        for cx, cz, rot_90 in ((-2.2, 0.0, False), (1.5, 2.6, True)):
            hx, hz = (0.12, half_w) if rot_90 else (half_w, 0.12)
            self.assertGreater(cx - hx, -7.5)
            self.assertLess(cx + hx, 7.5)
            self.assertGreater(cz - hz, -7.5)
            self.assertLess(cz + hz, 7.5)
            overlaps_ladder = not (cx + hx < 6.4 or cx - hx > 8.0 or cz + hz < -7.9 or cz - hz > -6.1)
            self.assertFalse(overlaps_ladder, (cx, cz))


if __name__ == "__main__":
    unittest.main()
