from __future__ import annotations

import json
import math
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

from tools.house_lab import checks, havens_shacks  # noqa: E402


class HavensShacksTest(unittest.TestCase):
    def test_generated_tables_match_committed_json(self):
        self.assertEqual(json.loads(havens_shacks.CROWNS_PATH.read_text(encoding="utf-8")), havens_shacks.crowns_table())
        self.assertEqual(json.loads(havens_shacks.ROOFS_PATH.read_text(encoding="utf-8")), havens_shacks.roofs_table())

    def test_hermit_shack_crown_fits_full_size_and_preserves_vertical_exits(self):
        doc = havens_shacks.crowns_table()
        self.assertEqual(set(doc["crowns"]), {"2124"})
        shack = havens_shacks.CROWN_SHACKS[0]
        plan = doc["crowns"]["2124"]
        self.assertEqual(plan["rooms"], ["2124"])
        self.assertEqual(plan["size"], [1.0, 1.0])
        self.assertEqual(plan["offsets"], [[0, 0]])
        self.assertTrue(plan["old"])
        for side, frame in plan["frames"]["2124"].items():
            self.assertEqual(frame["way"], [], side)
            rows = [plan["miniature_ground"][i] for i in frame["rows"]]
            ext = [checks.extents(r) for r in rows]
            high = max(e[4] for e in ext)
            self.assertGreaterEqual(high, shack.wall_top - 0.06)
            self.assertLessEqual(high, shack.wall_top + 0.06)
        parts = {r["part"] for r in plan["placements"]}
        self.assertIn("roof_plane", parts)
        self.assertIn("rafter", parts)
        roof_ext = [checks.extents(r) for r in plan["placements"]]
        self.assertGreater(max(e[4] for e in roof_ext), shack.wall_top)
        self.assertGreaterEqual(max(e[3] for e in roof_ext), shack.width / 2 + havens_shacks.WALL_PROUD)
        self.assertGreaterEqual(max(e[5] for e in roof_ext), shack.depth / 2 + havens_shacks.WALL_PROUD)

    def test_beach_shack_is_scaled_standalone_roof_only(self):
        doc = havens_shacks.roofs_table()
        self.assertEqual(set(doc["roofs"]), {"108324"})
        shack = havens_shacks.ROOF_SHACKS[0]
        plan = doc["roofs"]["108324"]
        self.assertEqual(plan["frame"], "")
        self.assertEqual(plan["size"], [0.5, 1.0])
        self.assertEqual(plan["beside"], {})
        self.assertAlmostEqual(plan["tall"], math.sqrt(0.5), places=6)
        self.assertNotIn("miniature_ground", plan)
        self.assertNotIn("frames", plan)
        parts = {r["part"] for r in plan["placements"]}
        self.assertIn("rafter", parts)
        self.assertIn("roof_board", parts)
        self.assertNotIn("roof_plane", parts)
        roof_ext = [checks.extents(r) for r in plan["placements"]]
        tall = plan["tall"]
        world_x = (max(e[3] for e in roof_ext) - min(e[0] for e in roof_ext)) * tall
        world_z = (max(e[5] for e in roof_ext) - min(e[2] for e in roof_ext)) * tall
        self.assertAlmostEqual(world_x, shack.width + 2 * havens_shacks.ROOF_OVER, delta=0.25)
        self.assertAlmostEqual(world_z, shack.depth + 2 * havens_shacks.ROOF_OVER, delta=0.25)

    def test_census_and_runtime_fit_against_baked_world(self):
        world_dir = ROOT / "data" / "world"
        if not (world_dir / "rooms.json.gz").is_file():
            self.skipTest("no baked world in worktree")
        import house_drawers
        world = house_drawers.Baked(str(ROOT))
        by_place = {row["place"]: row for row in house_drawers.roofs(world)}
        self.assertEqual(by_place["108324"]["drawer"], "kit_crown")
        self.assertEqual(by_place["2124"]["drawer"], "kit_crown")


if __name__ == "__main__":
    unittest.main()
