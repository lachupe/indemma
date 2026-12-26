from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

from tools.house_lab import checks, havens_shacks  # noqa: E402


class HavensShacksTest(unittest.TestCase):
    def test_generated_table_matches_committed_json(self):
        saved = json.loads(havens_shacks.PATH.read_text(encoding="utf-8"))
        self.assertEqual(saved, havens_shacks.table())

    def test_footprints_doors_and_bounds(self):
        doc = havens_shacks.table()
        self.assertEqual(set(doc["crowns"]), {"108324", "2124"})
        for shack in havens_shacks.SHACKS:
            plan = doc["crowns"][shack.room]
            self.assertEqual(plan["rooms"], [shack.room])
            self.assertEqual(plan["size"], [shack.width / 16.0, shack.depth / 16.0])
            self.assertEqual(plan["offsets"], [[0, 0]])
            self.assertTrue(plan["old"])
            for side, frame in plan["frames"][shack.room].items():
                rows = [plan["miniature_ground"][i] for i in frame["rows"]]
                self.assertTrue(rows, (shack.room, side))
                ext = [checks.extents(r) for r in rows]
                high = [max(e[i + 3] for e in ext) for i in range(3)]
                self.assertGreaterEqual(high[1], shack.wall_top - 0.06)
                self.assertLessEqual(high[1], shack.wall_top + 0.06)
                if side == shack.door_side:
                    self.assertEqual(len(frame["way"]), 4)
                    self.assertEqual(frame["way"][2:], [shack.door_width, shack.door_height])
                    for r in rows:
                        if r["part"] == "wall":
                            e = checks.extents(r)
                            self.assertFalse(e[2] < shack.door_width / 2 - 0.01 and e[5] > -shack.door_width / 2 + 0.01 and e[1] < shack.door_height)
                else:
                    self.assertEqual(frame["way"], [], (shack.room, side))
            roof_ext = [checks.extents(r) for r in plan["placements"]]
            self.assertGreater(max(e[4] for e in roof_ext), shack.wall_top)
            self.assertGreaterEqual(max(e[3] for e in roof_ext), shack.width / 2 + havens_shacks.WALL_PROUD)
            self.assertGreaterEqual(max(e[5] for e in roof_ext), shack.depth / 2 + havens_shacks.WALL_PROUD)

    def test_beach_shack_has_holed_roof_and_rafters(self):
        plan = havens_shacks.table()["crowns"]["108324"]
        parts = {r["part"] for r in plan["placements"]}
        self.assertIn("rafter", parts)
        self.assertIn("roof_board", parts)
        self.assertNotIn("roof_plane", parts)

    def test_hermit_shack_has_vertical_only_frames_and_thatch_roof(self):
        plan = havens_shacks.table()["crowns"]["2124"]
        for frame in plan["frames"]["2124"].values():
            self.assertEqual(frame["way"], [])
        parts = {r["part"] for r in plan["placements"]}
        self.assertIn("roof_plane", parts)
        self.assertIn("rafter", parts)

    def test_census_reports_both_shacks_as_kit_crown(self):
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
