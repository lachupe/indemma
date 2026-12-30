import json
import math
import unittest

from bake.layout_py import overlay_check
from bake.planes import building_size
from bake.room_rules import model_doors
from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT
from tools.house_lab import old_tower
from tools.house_lab.gate_tower import box_of

FILE = model_doors.SHELLS + old_tower.SHELL_PATH.name


def read(path):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


class OldTower(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.shell = read(old_tower.SHELL_PATH)
        cls.rows = cls.shell["placements"]
        cls.layout = read(old_tower.ROOT / "data" / "overlays" / "layout_hand.json")
        cls.walks = read(old_tower.WALKS_PATH)["rooms"]

    def test_the_file_is_what_the_generator_writes(self):
        self.assertEqual(json.loads(json.dumps(old_tower.shell(old_tower.build()))), self.shell)

    def test_the_cone_ends_where_the_walk_starts_and_stands_on_the_roof_room_floor(self):
        roof = self.layout["rooms"][old_tower.ROOF_KEY]["local"]["at"]
        self.assertEqual(roof[2], old_tower.ROOF_STOREY)
        cone = next(row for row in self.rows if row["part"] == "tower_roof")
        low, high = box_of([cone])
        floor = old_tower.ROOF_STOREY * LEVEL_HEIGHT + old_tower.LIFT
        self.assertAlmostEqual(low[1], floor, places=2)
        self.assertAlmostEqual(high[1], floor + self.walks[old_tower.ROOF_KEY]["rise"], places=2)
        top = [p for p in cone["points"] if abs(p[1] + cone["origin"][1] - high[1]) < 0.002]
        foot = [p for p in cone["points"] if abs(p[1] + cone["origin"][1] - low[1]) < 0.002]
        self.assertAlmostEqual(max(math.hypot(p[0] + cone["origin"][0], p[2] + cone["origin"][2]) for p in top), old_tower.CAP_RADIUS, delta=0.02)
        self.assertAlmostEqual(max(math.hypot(p[0] + cone["origin"][0], p[2] + cone["origin"][2]) for p in foot), old_tower.TOWER_HALF, delta=0.02)

    def test_the_cone_is_shut_at_its_top_so_no_gap_lies_beside_the_boards(self):
        cone = next(row for row in self.rows if row["part"] == "tower_roof")
        top = max(p[1] for p in cone["points"])
        caps = [face for face in cone["faces"] if len(face) == old_tower.SIDES]
        self.assertEqual(len(caps), 1)
        self.assertTrue(all(abs(cone["points"][i][1] - top) < 0.002 for i in caps[0]))

    def test_the_courses_meet_without_a_gap_from_the_ground_to_the_cone(self):
        bands = sorted((box_of([row]) for row in self.rows if row["part"] in ("tower_stone", "tower_brick", "tower_corbel", "tower_roof") and row["shape"] == "hull"), key=lambda b: b[0][1])
        reached = bands[0][1][1]
        for low, high in bands[1:]:
            self.assertLessEqual(low[1], reached + 0.002)
            reached = max(reached, high[1])

    def test_the_tower_is_round_brick_over_stone_and_stays_in_its_cell(self):
        materials = {row["part"]: row["material"] for row in self.rows}
        self.assertEqual((materials["tower_stone"], materials["tower_brick"]), ("stone", "red_brick"))
        for row in self.rows:
            low, high = box_of([row])
            self.assertGreaterEqual(low[0], -CELL_UNITS / 2)
            self.assertLessEqual(high[0], CELL_UNITS / 2)
            self.assertLessEqual(high[2], CELL_UNITS / 2)

    def test_the_game_and_the_bake_take_the_plan_at_its_own_size(self):
        self.assertTrue(overlay_check.valid_model(FILE))
        self.assertEqual(list(building_size.model_size(FILE)), self.shell["size"])
        self.assertEqual(model_doors.doorways(FILE), ["front"])

    def test_the_space_names_the_plan_and_the_roof_walk_draws_no_drum(self):
        self.assertEqual(self.layout["spaces"]["space:the-old-tower"]["model"], FILE)
        self.assertNotIn("body", self.walks[old_tower.ROOF_KEY])

    def test_hull_faces_wind_outward(self):
        for row in old_tower.build():
            if row["shape"] != "hull":
                continue
            pts = row["points"]
            centre = tuple(sum(p[k] for p in pts) / len(pts) for k in range(3))
            for face in row["faces"]:
                mid = tuple(sum(pts[i][k] for i in face) / len(face) for k in range(3))
                a = tuple(pts[face[1]][k] - pts[face[0]][k] for k in range(3))
                b = tuple(pts[face[2]][k] - pts[face[0]][k] for k in range(3))
                normal = (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
                dot = sum(normal[k] * (mid[k] - centre[k]) for k in range(3))
                self.assertGreater(dot, 0.0, row["key"])


if __name__ == "__main__":
    unittest.main()
