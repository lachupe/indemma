"""A hand face line is a height statement across its side (FIX.798 call C, bake/side_plan/side_hand.py face_lines()).

A line of data/overlays/sides_hand.json whose kind closes a side by the land's step (side_hand.FACE_KINDS: a `cliff`) states its `way`
(up: the land beyond stands over the room; down: under it) and may state `by_at_least` (else side_hand.FACE_HEIGHT). The story holds it as
a full bound where a room stands across (faces_across()), the side facts carry it as a hand cliff where none does (bake/side_plan/side_facts.py).
Before, a face line chose only the side's kind, and the side stage laid it where the floors already stepped (5555 N stood 0.7 the wrong
way). Rules, not map state: the reader, the bound's direction, the one writer, every shipped face line stating its way, and after the bake
every face line with a room across standing its step.

    python3 -m unittest tests.test_hand_face_lines
"""
# reads: world
import json
import os
import sys
import tempfile
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
from bake.side_plan import side_hand  # noqa: E402
from bake.planes import side_kinds  # noqa: E402

OVERLAYS = os.path.join(ROOT, "data", "overlays")
HEIGHTS = os.path.join(ROOT, "data", "world", "heights.json")
TOLERANCE = 0.3         # the story's solve meets a full bound to within its rounds


def layer(folder, lines):
    with open(os.path.join(folder, "sides_hand.json"), "w", encoding="utf-8") as handle:
        json.dump({"_comment": [], "lines": lines}, handle)
    return os.path.join(folder, "sides_hand.json")


class Reader(unittest.TestCase):

    def test_a_face_line_reads_its_way_and_height(self):
        with tempfile.TemporaryDirectory() as folder:
            layer(folder, {"a": {"kind": "cliff", "sides": ["1 north", "2 west"], "way": "up"},
                           "b": {"kind": "cliff", "sides": ["3 east"], "way": "down", "by_at_least": 9.2},
                           "c": {"kind": "cliff", "sides": ["4 south"]},
                           "d": {"kind": "hedge", "sides": ["5 north"]}})
            lines, refused = side_hand.face_lines(folder)
        self.assertEqual(lines, [("1", "north", "up", side_hand.FACE_HEIGHT, "a"), ("2", "west", "up", side_hand.FACE_HEIGHT, "a"),
                                 ("3", "east", "down", 9.2, "b")])
        self.assertEqual([name for name, _why in refused], ["c"], "a face line with no way is refused, a hedge is no face line")

    def test_the_bound_stands_the_higher_side_over(self):
        rooms = {"1": {"x": 0, "y": 0, "z": 0}, "2": {"x": 0, "y": 1, "z": 0}, "3": {"x": 1, "y": 0, "z": 0}, "4": {"x": -1, "y": 0, "z": 1}}
        lines = [("1", "north", "up", 6.0, "a"), ("1", "east", "down", 5.0, "b"), ("1", "west", "up", 6.0, "c"), ("1", "south", "up", 6.0, "d")]
        self.assertEqual(side_hand.faces_across(lines, rooms, set(rooms)), [("1", "3", 5.0), ("2", "1", 6.0)],
                         "north up: 2 over 1; east down: 1 over 3; west (another storey) and south (no room) give none")
        self.assertEqual(side_hand.faces_across(lines, rooms, {"1", "3"}), [("1", "3", 5.0)], "a room not on the land gives none")
        rooms["2"]["exits"] = [("s", ["1"], set())]
        self.assertEqual(side_hand.faces_across(lines, rooms, set(rooms)), [("1", "3", 5.0)], "a way across, one-way too, wins over the face")


class Writer(unittest.TestCase):

    def test_a_face_line_states_its_way_through_the_one_writer(self):
        with tempfile.TemporaryDirectory() as folder:
            path = layer(folder, {})
            with self.assertRaises(ValueError):
                side_kinds.add_line(path, "a", "cliff", ["1 north"], "the user")
            with self.assertRaises(ValueError):
                side_kinds.add_line(path, "h", "hedge", ["1 north"], "the user", "up")
            side_kinds.add_line(path, "a", "cliff", ["1 north", "2 north"], "the user", "down", 7.5)
            side_kinds.drop_sides(path, {"2 north"}, "moved")
            with open(path, encoding="utf-8") as handle:
                line = json.load(handle)["lines"]["a"]
        self.assertEqual((line["sides"], line["way"], line["by_at_least"]), (["1 north"], "down", 7.5), "a line written again keeps its ask")

    def test_moving_a_side_preserves_what_closes_the_others(self):
        for field, value in (("held_by", "house"), ("model", "tharbad_low_wall")):
            with self.subTest(field=field), tempfile.TemporaryDirectory() as folder:
                path = layer(folder, {"end": {"kind": "wall", "sides": ["1 east", "2 east"], field: value}})
                side_kinds.drop_sides(path, {"1 east"}, "moved")
                with open(path, encoding="utf-8") as handle:
                    line = json.load(handle)["lines"]["end"]
                self.assertEqual(line["sides"], ["2 east"])
                self.assertEqual(line.get(field), value)

    def test_every_shipped_face_line_states_its_way(self):
        self.assertEqual(side_hand.face_lines(OVERLAYS)[1], [])


class Frame(unittest.TestCase):
    """A frame with a face line gets land (one storey too), and past the line's side the land stands its step (frame_land.lay_faces())."""

    ROWS = {"1": [10.5, 10.5, 1.0, 1.0, 0, 0.0, 1.0, "----", "open", "FIELD", "", ""],
            "2": [11.5, 10.5, 1.0, 1.0, 0, 0.0, 1.0, "----", "open", "FIELD", "", ""]}

    def land(self, faces):
        from bake.side_pieces import frame_land as fl
        return fl, fl.make(self.ROWS, faces=faces)

    def test_a_face_line_shapes_a_one_storey_frame(self):
        fl, land = self.land({})
        self.assertIsNotNone(land)
        self.assertTrue(np.allclose(land.height[land.kind == fl.ROOM], 0.0, atol=0.05))
        fl, land = self.land({"1": [("north", "up", 6.0), ("west", "up", 6.0)], "2": [("south", "down", 6.0)]})
        self.assertIsNotNone(land)
        h, k, per = land.height, land.kind, fl.PER
        col = lambda x: int((x - land.west) * per)                       # the point column of lattice x
        row = lambda y: int((land.north + 1 - y) * per)                  # the point row of lattice y (row 0 the north)
        rooms = k == fl.ROOM
        self.assertTrue(np.allclose(h[rooms], 0.0, atol=0.05), "a room's own points keep its floor")
        # (lattice rects, frame_land.lattice_rect(): room 1 [11, 12] x [11, 12], room 2 [12, 13] x [11, 12])
        north = h[row(12.4), col(11.25):col(11.75)]                      # past room 1's north side, inside FACE_HOLD: the step up
        self.assertTrue((north >= 6.0 - 0.01).all(), north)
        south = h[row(10.6), col(12.25):col(12.75)]                      # past room 2's south side: the step down
        self.assertTrue((south <= -6.0 + 0.01).all(), south)
        corner = h[row(12.4), col(10.6)]                                 # past the corner of two faces of room 1: no notch
        self.assertGreaterEqual(corner, 6.0 - 0.01)
        drops = fl.drop_points(land.height)
        self.assertTrue(drops[row(12.4) - 2:row(12.4) + 3, col(11.25):col(11.75)].any(), "the north step stands a drop")
        self.assertTrue(drops[row(10.6) - 3:row(10.6) + 3, col(12.25):col(12.75)].any(), "the south step stands a drop")


class Baked(unittest.TestCase):

    def test_a_face_line_with_a_room_across_stands_its_step(self):
        """After the bake: every bound faces_across() gives stands in heights.json (rooms on the land of storey 0)."""
        if not os.path.exists(HEIGHTS):
            self.skipTest("no baked heights.json in this checkout")
        from bake.shared import paths
        from bake.inputs import room_reading as rr
        if not os.path.exists(paths.map_path()):
            self.skipTest("no map")
        with open(HEIGHTS, encoding="utf-8") as handle:
            floors = {i: r["floor"] for i, r in json.load(handle)["rooms"].items() if "floor" in r}
        mm = rr.load(paths.map_path())
        rooms = {str(i): {"x": r["at"][0], "y": r["at"][1], "z": r["at"][2],
                          "exits": [(d, [str(t) for t in ts], r["xf"].get(d)) for d, ts in (r.get("exs") or {}).items()]} for i, r in mm.items()}
        short = ["%s over %s: %.2f, asks %.1f" % (u, l, floors[u] - floors[l], by)
                 for u, l, by in side_hand.faces_across(side_hand.face_lines(OVERLAYS)[0], rooms, set(floors))
                 if floors[u] - floors[l] < by - TOLERANCE]
        self.assertEqual(short, [], "hand face lines the floors do not stand")


if __name__ == "__main__":
    unittest.main()
