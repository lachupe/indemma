import json
import os
import unittest

import numpy as np

from bake.inputs import gate_assembly
from tools.house_lab import vale_parts, vale_view

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GREEN = [name for name, (_, finish) in vale_parts.PARTS.items() if finish is None]


def built(name):
    return vale_parts.PARTS[name][0](name)


class ValeParts(unittest.TestCase):
    def test_the_wall_runs_share_one_box_and_are_exactly_as_long_as_their_row_says(self):
        boxes = []
        for name in vale_view.RUNS:
            rows, _ = built(name).arrays()
            boxes.append(np.round([rows[:, :3].min(0), rows[:, :3].max(0)], 3).tolist())
        self.assertEqual(boxes[0], boxes[1])
        self.assertEqual(boxes[0], boxes[2])
        self.assertAlmostEqual(boxes[0][1][0] - boxes[0][0][0], vale_parts.RUN, places=3)

    def test_the_sprays_across_a_joint_meet_their_other_halves_on_it(self):
        def on_the_joint(name, way):
            rows, _ = built(name).arrays()
            return {tuple(np.round(p[1:3], 2)) for p in rows[:, :3] if abs(p[0] - way * vale_parts.RUN / 2) < 1e-4}

        for left, right in (("wall-a", "wall-b"), ("wall-b", "wall-c"), ("wall-c", "wall-a")):
            a, b = on_the_joint(left, 1), on_the_joint(right, -1)
            self.assertGreater(len(a & b), 60, (left, right))

    def test_every_joint_of_the_wall_has_one_section_so_no_gap_can_open(self):
        rows = range(len(vale_parts.OUTSIDE) + len(vale_parts.INSIDE) + 1)
        ends = [built(name) for name in vale_view.RUNS]
        want = [ends[0].at(vale_parts.RUN / 2, f)[1:] for f in rows]
        sections = [[run.at(way * vale_parts.RUN / 2, f)[1:] for f in rows] for run in ends for way in (-1, 1)]
        for way, name in ((-1, "gate-shoulder-left"), (1, "gate-shoulder-right")):
            sections.append([built(name).at(way * vale_parts.SHOULDER, f)[1:] for f in rows])
        for section in sections:
            np.testing.assert_allclose(section, want, atol=1e-6)

    def test_the_shoulders_end_as_the_gate_leaf_does_and_nothing_at_the_gate_stands_over_the_wall(self):
        rows = range(len(vale_parts.OUTSIDE) + len(vale_parts.INSIDE) + 1)
        leaf = built("gate-leaf")
        want = [leaf.at(vale_parts.LEAF_HALF, f)[1:] for f in rows]
        for way, name in ((1, "gate-shoulder-left"), (-1, "gate-shoulder-right")):
            np.testing.assert_allclose([built(name).at(way * vale_parts.SHOULDER, f)[1:] for f in rows], want, atol=1e-6)
        wall = built("wall-a").arrays()[0][:, 1].max()
        for name in GREEN:
            self.assertLessEqual(built(name).arrays()[0][:, 1].max(), wall + 1e-3, name)

    def test_every_picture_cell_lies_inside_the_sheet_and_meets_no_other(self):
        cells = list(vale_parts.CELLS.items())
        for i, (name, (x, y, wide, high)) in enumerate(cells):
            self.assertTrue(0 <= x and 0 <= y and x + wide <= vale_parts.SHEET and y + high <= vale_parts.SHEET, name)
            for other, (x2, y2, wide2, high2) in cells[i + 1:]:
                self.assertFalse(x < x2 + wide2 and x2 < x + wide and y < y2 + high2 and y2 < y + high, (name, other))

    def test_the_scene_stands_the_gate_as_the_assembly_does_and_names_only_made_parts(self):
        doc = vale_view.scene()
        at = {row["file"].rsplit("/", 1)[1]: row["at"][0] for row in reversed(doc["pieces"])}
        self.assertLessEqual(set(at), set(vale_parts.PARTS))
        with open(gate_assembly.FILE, encoding="utf-8") as handle:
            row = json.load(handle)["assemblies"]["ingrove"]
        self.assertEqual([at["gate-shoulder-left"], at["gate-shoulder-right"]], [row["parts"][side]["position"][0] for side in ("shoulder_left", "shoulder_right")])
        self.assertEqual(row["leaves"]["right"]["hinge"][0], vale_parts.GATE_WIDE / 2)
        self.assertEqual(row["leaves"]["offset"][0], vale_parts.LEAF_HALF)


if __name__ == "__main__":
    unittest.main()
