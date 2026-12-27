import json
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.ways import way_records  # noqa: E402
from tools import model_doors  # noqa: E402

SPACE = "model:space:x"


def stamped(wall, kind="plank", plain=False, secret=False, leafless=False, drawer=SPACE, hung=None):
    window = {"at": [0.0, -8.0], "width": 1.2, "height": 2.2, "depth": 0.2}
    leaf = {"kind": kind, "material": "timber", "size": [1.2, 2.2], "hinge": "a"}
    if plain:
        leaf["plain"] = True
    faces = {"a": {"room": "1", "dir": "north", "frame": "space:x", "wall": "kit", "window": dict(window)},
             "b": {"room": "2", "dir": "south", "frame": "world", "wall": "kit", "window": dict(window)}}
    if secret:
        faces["a"]["secret"] = True
    if leafless:
        faces["b"]["leafless"] = True
    row = {"key": "k", "drawer": drawer, "kind": "door", "states": ["closed"], "leaf": leaf, "faces": faces}
    doc = {"sides": {"schema": 1, "rows": {"k": row}}}
    answers = {"faces": {"a": {"wall": SPACE, "depth": 0.2}, "b": {"wall": wall, "depth": 0.2}}}
    if hung:
        answers["hung"] = hung
    way_records.set_walls(doc, {"k": answers})
    return doc["sides"]["rows"]["k"]


def quad(x0, x1, y0, y1, z):
    return [[[x0, y0, z], [x1, y0, z], [x1, y1, z]], [[x0, y0, z], [x1, y1, z], [x0, y1, z]]]


def side(z0, z1, y0, y1, x):
    return [[[x, y0, z0], [x, y0, z1], [x, y1, z1]], [[x, y0, z0], [x, y1, z1], [x, y1, z0]]]


class Seat(unittest.TestCase):
    def test_the_face_of_another_frame_carries_the_course_candidate(self):
        row = stamped("course:drystone_wall")
        self.assertEqual(row["faces"]["b"]["seat"]["kind"], "field_gate")
        self.assertNotIn("seat", row["faces"]["a"])

    def test_a_cliff_takes_a_door_in_the_rock_and_keeps_the_word_of_a_named_door(self):
        self.assertEqual(stamped("course:cliff_face", plain=True)["faces"]["b"]["seat"], {"kind": "kit", "material": "rock"})
        self.assertEqual(stamped("course:cliff_face")["faces"]["b"]["seat"]["kind"], "plank")

    def test_where_only_the_model_can_bear_the_leaf_the_candidate_is_empty(self):
        self.assertEqual(stamped("none")["faces"]["b"]["seat"], {})
        self.assertEqual(stamped("course:forest_edge", plain=True)["faces"]["b"]["seat"], {})

    def test_no_seat_over_an_unfound_way_an_opening_or_a_way_drawn_elsewhere(self):
        for row in (stamped("none", secret=True), stamped("none", kind="none"), stamped("none", leafless=True),
                    stamped("none", drawer="way_object"), stamped("none", drawer="model:gem:x")):
            self.assertNotIn("seat", row["faces"]["b"])

    def test_the_table_says_how_far_each_front_stands_at_its_door_window(self):
        tris = quad(-2.0, -0.5, 0.0, 4.0, 1.0) + quad(0.5, 2.0, 0.0, 4.0, 1.0) + quad(-0.5, 0.5, 0.0, 4.0, 0.7) \
            + quad(-2.0, 2.0, 0.0, 4.0, -1.0) + side(-1.0, 1.0, 0.0, 4.0, 2.0) + side(-1.0, 1.0, 0.0, 4.0, -2.0)
        got = model_doors.stands(np.array(tris, dtype=float))
        for face, at in (("front", 0.7), ("back", -1.0), ("right", 2.0), ("left", -2.0)):
            self.assertAlmostEqual(got[face], at, places=1, msg=face)


if __name__ == "__main__":
    unittest.main()
