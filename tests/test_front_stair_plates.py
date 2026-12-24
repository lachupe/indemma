from __future__ import annotations

import gzip
import json
import math
import os
import tempfile
import unittest

from bake.shared import surface_math
from bake.surface import surface_plates as S
from bake.ways import way_records as W

MARGIN = 0.5
HOLE = (-1.3, -1.3, 1.3, 1.3)


def at(x, y, box=HOLE):
    return (x + box[0], y + box[1], x + box[2], y + box[3])


def end(direction, x, y, **flags):
    return dict({"at": [x, y], "facing": 0.0, "size": [2.0, 2.0], "way": "hole", "footprint_off": [-1.0, -1.0, 1.0, 1.0],
                 "opening_off": list(HOLE), "arrow_off": [0.0, 1.0], "keep_spot": True}, **flags)


class Footing(unittest.TestCase):
    def test_a_box_on_the_plate_and_one_off_it(self):
        rim = [4.0] * S.RIM_BEARINGS
        self.assertTrue(S.box_on_plate(rim, (0.0, 0.0), at(0.0, 0.0), MARGIN))
        self.assertFalse(S.box_on_plate(rim, (0.0, 0.0), at(2.5, 0.0), MARGIN))
        self.assertTrue(S.box_on_plate(rim, (2.5, 0.0), at(2.5, 0.0), MARGIN))

    def test_the_rim_is_read_as_the_client_eases_it(self):
        rim = [float(k % 2) for k in range(S.RIM_BEARINGS)]
        step = 2.0 * math.pi / S.RIM_BEARINGS
        self.assertAlmostEqual(float(surface_math.rim_radius(rim, step * 0.5)), 0.5)
        self.assertAlmostEqual(float(surface_math.rim_radius(rim, step)), 1.0)

    def test_a_square_floor_holds_a_stair_at_its_side_and_in_its_corner(self):
        rim = S.square_rim(8.0, 8.0, 8.0, 8.0)
        for x, y in ((6.0, 0.0), (6.0, 6.0), (-6.0, 6.0), (0.0, -6.0)):
            self.assertTrue(S.box_on_plate(rim, (0.0, 0.0), at(x, y), MARGIN), (x, y))
        self.assertFalse(S.box_on_plate(rim, (0.0, 0.0), at(7.0, 0.0), MARGIN))


class Boxes(unittest.TestCase):
    def test_a_way_downs_opening_and_a_way_ups_footprint_in_the_rooms_frame(self):
        with tempfile.TemporaryDirectory() as folder:
            rooms = {"1": {"down": end("down", 6.7, 6.7)}, "2": {"up": end("up", 0.25, 0.0)}, "3": {"down": end("down", 0.0, 0.0, ground=True)}}
            with gzip.open(os.path.join(folder, "edges.json.gz"), "wt") as handle:
                json.dump({"world": {"2": [0.0, 0.0, 2.0, 1.0, 0, 0.5]}, "frames": {}}, handle)
            boxes = W.front_stair_boxes(folder, rooms)
        self.assertEqual(boxes["1"], [(5.4, 5.4, 8.0, 8.0)])
        self.assertEqual(boxes["2"], [(0.0, -0.5, 1.0, 0.5)])
        self.assertNotIn("3", boxes)


if __name__ == "__main__":
    unittest.main()
