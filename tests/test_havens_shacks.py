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
        for shack in havens_shacks.CROWN_SHACKS:
            with self.subTest(shack=shack.name):
                self.check_crown(shack, doc["crowns"][shack.room])

    def check_crown(self, shack, plan):
        self.assertEqual(plan["rooms"], [shack.room])
        self.assertEqual(plan["size"], [shack.width / havens_shacks.CELL, shack.depth / havens_shacks.CELL])
        self.assertEqual(plan["offsets"], [[0, 0]])
        self.assertTrue(plan["old"])
        for side, frame in plan["frames"][shack.room].items():
            self.assertEqual(frame["way"], [], side)
            rows = [plan["miniature_ground"][i] for i in frame["rows"]]
            self.assertFalse(any(row["part"] in {"door", "door_head", "door_leaf"} for row in rows), side)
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
        for shack in havens_shacks.ROOF_SHACKS:
            with self.subTest(shack=shack.name):
                self.check_roof(shack, doc["roofs"][shack.room])

    def check_roof(self, shack, plan):
        self.assertEqual(plan["frame"], shack.frame)
        self.assertEqual(plan["size"], [shack.width / havens_shacks.CELL, shack.depth / havens_shacks.CELL])
        self.assertEqual(plan["beside"], {})
        self.assertAlmostEqual(plan["tall"], math.sqrt(math.prod(plan["size"])), places=6)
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

    def test_shutter_clears_frame_and_roof_hulls_wind_outward(self):
        crowns = json.loads(havens_shacks.CROWNS_PATH.read_text(encoding="utf-8"))["crowns"]
        for room, plan in crowns.items():
            by_key = {row["key"]: row for row in plan["miniature_ground"]}
            frame = checks.extents(by_key["south/win_frame"])
            shutter = checks.extents(by_key["south/win_shutter"])
            self.assertGreater(shutter[5], frame[5] + 0.01, room)
            for row in plan["placements"]:
                if row["shape"] != "hull":
                    continue
                pts = row["points"]
                centre = [sum(p[k] for p in pts) / len(pts) for k in range(3)]
                for face in row["faces"]:
                    mid = [sum(pts[i][k] for i in face) / len(face) for k in range(3)]
                    a = [pts[face[1]][k] - pts[face[0]][k] for k in range(3)]
                    b = [pts[face[2]][k] - pts[face[0]][k] for k in range(3)]
                    norm = [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
                    self.assertGreater(sum(norm[k] * (mid[k] - centre[k]) for k in range(3)), 0.0, f"{room}:{row['key']}")
        roofs = json.loads(havens_shacks.ROOFS_PATH.read_text(encoding="utf-8"))["roofs"]
        for room, plan in roofs.items():
            for row in plan["placements"]:
                if row["shape"] != "hull":
                    continue
                pts = row["points"]
                centre = [sum(p[k] for p in pts) / len(pts) for k in range(3)]
                for face in row["faces"]:
                    mid = [sum(pts[i][k] for i in face) / len(face) for k in range(3)]
                    a = [pts[face[1]][k] - pts[face[0]][k] for k in range(3)]
                    b = [pts[face[2]][k] - pts[face[0]][k] for k in range(3)]
                    norm = [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
                    self.assertGreater(sum(norm[k] * (mid[k] - centre[k]) for k in range(3)), 0.0, f"{room}:{row['key']}")


if __name__ == "__main__":
    unittest.main()
