# tier: fast
"""The rules of the dressing of Caras Galadhon (tools/house_lab/lorien_city.py): the wall closes, the ground stays under it."""
# guards: tools/house_lab/lorien_city.py tools/house_lab/lorien_parts.py data/house_kit/lorien_city.json data/house_kit/mallorn_frames.json
import base64
import json
import math
import os
import unittest

import numpy as np

from tools.house_lab import lorien_city as city
from tools.house_lab import lorien_parts as parts

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class TheWall(unittest.TestCase):
    def setUp(self):
        self.ground = city.Ground({})

    def test_the_stretches_meet_and_keep_their_length(self):
        last = None
        for row in city.LINE:
            points = city.outline(row)
            if last is not None:
                self.assertLess(math.dist(last, points[0]), 0.05, row)
            last = points[-1]
            for _, _, _, long in city.runs(row):
                self.assertTrue(0.75 < long / parts.WALL_LONG < 1.25, (row, long))

    def test_the_outside_lies_on_the_right_hand(self):
        far, foot = city.off_line(np.array([120.0, 0.0, -120.0]), np.array([0.0, -120.0, 0.0]), self.ground.line)
        self.assertTrue(np.all(far > 0) and np.all(foot))
        self.assertLess(float(city.around(np.array(0.0), np.array(0.0), self.ground.line)), 0)

    def test_the_ground_stays_under_the_wall(self):
        x, z = np.meshgrid(np.arange(-110, 111, 2.0), np.arange(-110, 111, 2.0))
        here, foot = city.off_line(x, z, self.ground.line)
        under = foot & (here > parts.EDGE_IN + 1) & (here < city.TOE - 1)
        wall = np.interp(here, [p[0] for p in parts.PROFILE], [p[1] for p in parts.PROFILE])
        self.assertTrue(np.all(self.ground.level(x, z)[under] < wall[under]))

    def test_no_ground_is_taken_away_where_no_wall_piece_stands(self):
        said = json.load(open(os.path.join(ROOT, "data/house_kit/lorien_city.json"), encoding="utf-8"))["land"]
        wide = round(2 * said["reach"] / said["spacing"])
        laid = np.frombuffer(base64.b64decode(said["laid"]), "<i2").reshape(wide, wide)
        axis = np.linspace(-said["reach"], said["reach"], wide + 1)
        x, z = np.meshgrid(axis, axis)
        here, foot = city.off_line(x, z, self.ground.line)
        toe = np.array([t for _, t in self.ground.pieces])[np.stack([city.near_line(x, z, outline) for outline, _ in self.ground.pieces]).argmin(axis=0)]
        under = foot & (here > parts.EDGE_IN) & (here < np.where(toe == city.TOE, city.TOE, parts.EDGE_OUT))
        bare = under[:-1, :-1] & under[1:, :-1] & under[:-1, 1:] & under[1:, 1:]
        far = np.hypot(x, z) > said["reach"] + 1.0
        gone = far[:-1, :-1] & far[1:, :-1] & far[:-1, 1:] & far[1:, 1:]
        holes = np.argwhere((laid == 0) & ~bare & ~gone)
        self.assertEqual(len(holes), 0, [(float(axis[i]), float(axis[j])) for j, i in holes[:12]])

    def test_no_floor_of_a_room_is_buried(self):
        rooms = {(422.0, -143.0): {"id": "a", "terrain": "FOREST"}}
        a = city.spot((422.0, -143.0))
        x, z = np.meshgrid(np.arange(-8, 9, 2.0) + a[0], np.arange(-8, 9, 2.0) + a[1])
        self.assertTrue(np.all(city.Ground(rooms).level(x, z) <= 0.0 + 0.2))


class TheFiles(unittest.TestCase):
    def test_every_model_is_there(self):
        said = json.load(open(os.path.join(ROOT, "data/house_kit/lorien_city.json"), encoding="utf-8"))
        files = {group["file"] for group in said["lawn"] + said["forest"]["groups"]} | {city.FOLDER + form % row["kind"] for row in said["wall"] for form in ("rampart-%s", "rampart-%s-far", "rampart-blades-%s")}
        for file in files:
            self.assertTrue(os.path.exists(os.path.join(ROOT, "assets", file + ".glb")), file)

    def test_a_flet_stands_in_a_frame_of_the_table(self):
        table = json.load(open(os.path.join(ROOT, "data/house_kit/mallorn_frames.json"), encoding="utf-8"))
        for key, row in table["flets"].items():
            self.assertIn(row["frame"], table["frames"], key)
            self.assertEqual(len(row["trunk"]), 2, key)


if __name__ == "__main__":
    unittest.main()
