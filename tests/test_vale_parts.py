import os
import unittest

import numpy as np

from tools.house_lab import vale_parts, vale_sheet, vale_view

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class ValeParts(unittest.TestCase):
    def test_the_wall_runs_are_one_size_and_exactly_as_long_as_the_row_says(self):
        boxes = []
        for name in ("wall-a", "wall-b", "wall-c"):
            rows, order = vale_parts.living_wall(name).arrays()
            self.assertGreater(len(order), 0)
            boxes.append((np.round(rows[:, :3].min(0), 3).tolist(), np.round(rows[:, :3].max(0), 3).tolist()))
        self.assertEqual(boxes[0], boxes[1])
        self.assertEqual(boxes[0], boxes[2])
        self.assertEqual((boxes[0][1][0] - boxes[0][0][0]), vale_parts.LONG)

    def test_every_picture_cell_lies_inside_the_sheet(self):
        for name in vale_sheet.CELLS:
            u0, v0, u1, v1 = vale_sheet.cell_uv(name)
            self.assertTrue(0.0 <= u0 < u1 <= 1.0 and 0.0 <= v0 < v1 <= 1.0, name)

    def test_the_scene_names_only_parts_the_script_makes(self):
        made = {"wall-a", "wall-b", "wall-c", "gate-leaf", "gate-post", "guard-house", "guard-roof", "guard-platform", "elm-tower"}
        self.assertEqual(set(vale_parts.PARTS), made)
        for row in vale_view.scene()["pieces"]:
            self.assertIn(row["file"].rsplit("/", 1)[1], made)


if __name__ == "__main__":
    unittest.main()
