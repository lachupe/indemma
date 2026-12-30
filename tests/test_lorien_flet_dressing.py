from __future__ import annotations

import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT)]

from tools.house_lab import lorien_city, lorien_parts, part_mesh  # noqa: E402


class LorienFletDressingTest(unittest.TestCase):
    def test_flet_chime_post_drape_and_screen_glbs_are_grounded_with_valid_bounds(self):
        folder = ROOT / "assets/house_parts/lorien"
        for name in ("flet-chime", "flet-chime-post", "flet-drape"):
            self.assertIn(name, lorien_parts.PARTS)
            self.assertTrue((folder / f"{name}.glb").is_file(), name)

        low_c, high_c = part_mesh.bounds(part_mesh.read(folder / "flet-chime.glb"))
        self.assertLess(low_c[1], -0.8)
        self.assertAlmostEqual(high_c[1], 0.0, places=2)

        low_p, high_p = part_mesh.bounds(part_mesh.read(folder / "flet-chime-post.glb"))
        self.assertAlmostEqual(low_p[1], 0.0, places=2)
        self.assertGreaterEqual(high_p[1], 2.85)
        self.assertGreaterEqual(high_p[2], 0.34)
        self.assertGreater(2.85 + low_c[1], 1.1)

        low_d, high_d = part_mesh.bounds(part_mesh.read(folder / "flet-drape.glb"))
        self.assertGreater(high_d[0] - low_d[0], 1.6)
        self.assertAlmostEqual(low_d[1], -2.75, places=2)
        self.assertGreaterEqual(high_d[1], 0.0)

        low_s, high_s = part_mesh.bounds(part_mesh.read(folder / "screen-open.glb"))
        self.assertGreater(high_s[0] - low_s[0], 4.8)
        self.assertGreater(high_s[1] - low_s[1], 2.5)

    def test_mallorn_frames_carries_chimes_drapes_and_dividers_without_altering_rails(self):
        table = json.loads((ROOT / "data/house_kit/mallorn_frames.json").read_text(encoding="utf-8"))
        flets = table["flets"]
        self.assertEqual(lorien_city.CHIMES, {"22015": "west"})
        self.assertEqual(lorien_city.DRAPES, {"22017": True})
        blocks = re.split(r"\n(?=room )", (ROOT / "data/map/rooms/022.txt").read_text(encoding="utf-8"))
        said = {re.search(r"^id (\d+)$", block, re.M)[1] for block in blocks if re.search(r"^\|.*\bdivided? ?(into|the)?\b", block, re.M) and re.search(r"^\|.*(screens|families)", block, re.M)}
        self.assertEqual(set(lorien_city.DIVIDERS), said & set(flets))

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
            self.assertEqual("dividers" in row, rid in lorien_city.DIVIDERS, rid)

    def test_flets_grown_from_the_great_tree_keep_their_screens(self):
        flets = json.loads((ROOT / "data/house_kit/mallorn_frames.json").read_text(encoding="utf-8"))["flets"]
        blocks = (ROOT / "data/map/rooms/022.txt").read_text(encoding="utf-8").split("\nroom ")
        walls = {}
        for block in blocks:
            rid = re.search(r"^id (\d+)$", block, re.M)
            if rid and rid[1] in flets:
                text = block.partition("\ndescription\n")[2].partition("\n|\n")[0].replace("\n|", " ")
                if "tree is used to create the walls" in text:
                    walls[rid[1]] = text
        self.assertTrue(walls)
        self.assertEqual(set(walls), {rid for rid, row in flets.items() if row.get("living_wall")})
        for rid, text in walls.items():
            row = flets[rid]
            self.assertEqual(row["rail"], "screen")
            self.assertIn(row["living_wall"], text)
            self.assertEqual(lorien_city.LIVING_WALL[rid], row["living_wall"])
            self.assertIn(row["said"], text)
            self.assertEqual(len(row["trunk"]), 2)

    def test_22035_divider_positions_clear_centre_and_ne_ladder(self):
        half_w = 2.65 * 0.75
        for cx, cz, rot_90 in ((-3.8, -1.8, False), (2.6, 2.8, True)):
            hx, hz = (0.12, half_w) if rot_90 else (half_w, 0.12)
            self.assertGreater(cx - hx, -7.5)
            self.assertLess(cx + hx, 7.5)
            self.assertGreater(cz - hz, -7.5)
            self.assertLess(cz + hz, 7.5)
            dx = max(0.0, abs(cx) - hx)
            dz = max(0.0, abs(cz) - hz)
            self.assertGreater((dx * dx + dz * dz) ** 0.5, 1.5, (cx, cz))
            overlaps_ladder = not (cx + hx < 6.4 or cx - hx > 8.0 or cz + hz < -7.9 or cz - hz > -6.1)
            self.assertFalse(overlaps_ladder, (cx, cz))


if __name__ == "__main__":
    unittest.main()
