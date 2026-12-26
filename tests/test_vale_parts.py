import json
import os
import unittest

import numpy as np

from bake.inputs import gate_assembly, ring_course
from tools.house_lab import vale_parts, vale_view

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GREEN = list(vale_parts.PARTS)


def built(name, level=0):
    return vale_parts.PARTS[name](name, level)


class ValeParts(unittest.TestCase):
    def test_the_wall_runs_share_one_box_and_are_exactly_as_long_as_their_row_says(self):
        boxes = []
        for name in vale_view.RUNS:
            rows, _ = built(name).arrays()
            boxes.append(np.round([rows[:, :3].min(0), rows[:, :3].max(0)], 3).tolist())
        self.assertEqual(boxes[0], boxes[1])
        self.assertEqual(boxes[0], boxes[2])
        self.assertAlmostEqual(boxes[0][1][0] - boxes[0][0][0], vale_parts.RUN, delta=0.002)

    def test_every_part_has_a_middle_and_a_far_body_that_ends_as_the_near_one_does(self):
        with open(os.path.join(ROOT, "data", "props", "imported_pieces.json"), encoding="utf-8") as handle:
            pieces = json.load(handle)["pieces"]
        for name in GREEN:
            counts = [len(built(name, level).arrays()[1]) for level in range(len(vale_parts.SPRAYS))]
            self.assertTrue(counts[0] > 2 * counts[1] > 4 * counts[2] > 0 and counts[-1] <= 300, (name, counts))
            near, far = built(name), built(name, 2)
            for f in range(len(vale_parts.OUTSIDE) + len(vale_parts.INSIDE) + 1):
                np.testing.assert_allclose(far.at(far.half, f), near.at(near.half, f), atol=1e-9)
            row = pieces["vale_" + name.replace("-", "_")]
            self.assertEqual([path.rsplit("/", 1)[1] for path in row["lod"]], [vale_parts.file_of(name, level) + ".glb" for level in (1, 2)])

    def test_shut_the_gate_shows_no_gap_from_afar(self):
        for name in ("gate-leaf", "gate-shoulder-left", "gate-shoulder-right"):
            for level in (1, 2):
                part = built(name, level)
                rows, order = part.arrays()
                x = rows[order][:, :, 0]
                heart = rows[order][np.ptp(rows[order][:, :, 1], axis=1) > 0.3]
                for way in part.caps:
                    self.assertTrue((np.abs(heart[:, :, 0] - way * part.half) < 1e-4).any(), (name, level))
                self.assertLessEqual(np.abs(x).max(), part.reach + 1e-4)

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

    def test_no_level_of_a_shoulder_stands_over_its_near_body(self):
        for name in ("gate-shoulder-left", "gate-shoulder-right"):
            tops = [built(name, level).arrays()[0][:, 1].max() for level in range(len(vale_parts.SPRAYS))]
            self.assertLessEqual(max(tops), tops[0] + 1e-6, (name, tops))

    def test_every_picture_cell_lies_inside_the_sheet_and_meets_no_other(self):
        cells = list(vale_parts.CELLS.items())
        for i, (name, (x, y, wide, high)) in enumerate(cells):
            self.assertTrue(x >= 0 and y >= 0 and x + wide <= vale_parts.SHEET and y + high <= vale_parts.SHEET, name)
            for other, (x2, y2, wide2, high2) in cells[i + 1:]:
                self.assertFalse(x < x2 + wide2 and x2 < x + wide and y < y2 + high2 and y2 < y + high, (name, other))

    def test_the_corner_starts_and_ends_as_a_run_does_so_the_ring_stays_shut(self):
        rows = range(len(vale_parts.OUTSIDE) + len(vale_parts.INSIDE) + 1)
        want = np.array([built("wall-a").at(vale_parts.RUN / 2, f)[1:] for f in rows])
        bend = built("corner")
        for way in (-1, 1):
            np.testing.assert_allclose([bend.at(way * bend.half, f)[1:] for f in rows], want, atol=1e-6)
        points = bend.arrays()[0][:, :3]
        for section in (points[np.abs(points[:, 0] - vale_parts.IN) < 1e-3][:, [2, 1]], points[np.abs(points[:, 2] - vale_parts.IN) < 1e-3][:, [0, 1]]):
            for y, z in want:
                self.assertLess(np.min(np.hypot(section[:, 0] - z, section[:, 1] - y)), 1e-3)

    def test_the_wall_and_its_corner_stand_about_their_middle_line(self):
        for name in (*vale_view.RUNS, "corner"):
            low, high = built(name).arrays()[0][:, 2].min(), built(name).arrays()[0][:, 2].max()
            self.assertAlmostEqual(low + high, 0.0, places=3, msg=name)

    def test_shut_the_whole_gate_is_one_run_of_the_wall(self):
        self.assertAlmostEqual(vale_parts.GATE_WIDE + 4 * vale_parts.SHOULDER, vale_parts.RUN)

    def test_the_scene_stands_the_gate_as_the_assembly_does_and_names_only_made_parts(self):
        with open(gate_assembly.FILE, encoding="utf-8") as handle:
            row = json.load(handle)["assemblies"]["ingrove"]
        for side, way in (("shoulder_left", -1), ("shoulder_right", 1)):
            self.assertAlmostEqual(row["parts"][side]["position"][0], way * vale_view.SHOULDER_AT, places=3)
        self.assertEqual(row["leaves"]["right"]["hinge"][0], vale_parts.GATE_WIDE / 2)
        self.assertEqual(row["leaves"]["offset"][0], vale_parts.LEAF_HALF)
        doc = vale_view.scene()
        self.assertLessEqual({piece["file"].rsplit("/", 1)[1] for piece in doc["pieces"]}, set(vale_parts.PARTS))

    def test_the_ring_of_the_scene_is_closed_and_holds_every_room(self):
        rooms, _ = vale_view.frame()
        for room, row in rooms.items():
            x, _, z = vale_view.spot(row)
            half = (row[2] * vale_view.CELL / 2, row[3] * vale_view.CELL / 2)
            self.assertTrue(vale_view.LINE["west"] <= x - half[0] and x + half[0] <= vale_view.LINE["east"] and vale_view.LINE["north"] <= z - half[1] and z + half[1] <= vale_view.LINE["south"], room)
        with open(os.path.join(ROOT, "data", "overlays", "layout_hand.json"), encoding="utf-8") as handle:
            course = json.load(handle)["spaces"][vale_view.SPACE]["ring_course"]
        self.assertEqual(ring_course.fault(course), "")
        corners = {((x - vale_view.HEART[0]) * vale_view.CELL, (vale_view.HEART[1] - y) * vale_view.CELL) for x, y in ring_course.chained(course[0])}
        self.assertEqual(corners, {(vale_view.LINE[x], vale_view.LINE[z]) for x in ("west", "east") for z in ("north", "south")})


if __name__ == "__main__":
    unittest.main()
