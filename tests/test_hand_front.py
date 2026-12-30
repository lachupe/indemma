"""A way whose window a hand's front moved along its side is walked there: the gap of its side and the road to it stand at that window
(bake/shared/hand_front.py, side_compose.front_shift, ground_model.to_hand_front). Made-up rooms, no map."""
import unittest
from unittest import mock

from bake.coarse_plan import plan_world as pw
from bake.layout_py import ground_model
from bake.layout_py.godot_values import Rect2
from bake.shared import grid, hand_front
from bake.side_pieces import side_compose as sc

FRONT = {"along": hand_front.ALONG_MOST}
WIDTH = 2.4


def made_world(entered="space:town", stood="world"):
    world = pw.make_world({"a": {"x": 0, "y": 0, "z": 0, "terrain": "FIELD", "region": "r", "floor": 10.0, "text": ""}})
    world["way_sides"] = {"way": {"faces": {"a": {"room": "a", "frame": stood, "window": {"at": [hand_front.ALONG_MOST, 8.0]}},
                                            "b": {"room": "b", "frame": entered, "window": {"at": [0.0, -8.0]}}}}}
    return world


def shift(world, door=False, **portal):
    edge = {"a": "a", "b": "b", "dir_a": "north", "key": "way", "door": door, "portal": {"face": "a", "hand_front": FRONT, **portal}}
    room = world["rooms"]["a"]
    p, q = pw.corners_of(room, "north")
    middle = ((p[0] + q[0]) / 2.0 * grid.CELL_UNITS, p[1] * grid.CELL_UNITS)
    return sc.front_shift(world, edge, middle, abs(q[0] - p[0]) * grid.CELL_UNITS, WIDTH)


class Window(unittest.TestCase):
    def test_a_hand_front_keeps_its_window_on_the_side(self):
        self.assertEqual(hand_front.along(100), hand_front.ALONG_MOST)
        self.assertEqual(hand_front.along(-100), -hand_front.ALONG_MOST)
        self.assertEqual(hand_front.along(16.0, 4.0), 4.0)

    def test_only_a_plain_way_with_a_moved_front_is_moved(self):
        self.assertTrue(hand_front.moves_way({"hand_front": FRONT}, False))
        self.assertFalse(hand_front.moves_way({"hand_front": FRONT}, True))
        self.assertFalse(hand_front.moves_way({"hand_front": FRONT, "gated": True}, False))
        self.assertFalse(hand_front.moves_way({"hand_front": {"along": 0}}, False))
        self.assertFalse(hand_front.moves_way({}, False))


class Gap(unittest.TestCase):
    def test_the_gap_stands_at_the_window_the_walk_crosses(self):
        self.assertAlmostEqual(shift(made_world()), hand_front.ALONG_MOST)

    def test_the_gap_keeps_the_middle_where_the_walk_does_not_cross_at_the_window(self):
        self.assertEqual(shift(made_world(entered="world")), 0.0)
        self.assertEqual(shift(made_world(stood="space:town")), 0.0)
        self.assertEqual(shift(made_world(), door=True), 0.0)
        self.assertEqual(shift(made_world(), gated=True), 0.0)


    def test_the_gap_moves_the_same_way_as_the_window_on_every_side(self):
        for side, k, across in (("north", 0, 8.0), ("south", 0, -8.0), ("east", 1, 8.0), ("west", 1, -8.0)):
            for step in (3.0, -3.0):
                world = made_world()
                at = [across, across]
                at[k] = step
                world["way_sides"]["way"]["faces"]["a"]["window"]["at"] = at
                p, q = pw.corners_of(world["rooms"]["a"], side)
                middle = tuple((p[i] + q[i]) / 2.0 * grid.CELL_UNITS for i in (0, 1))
                edge = {"a": "a", "b": "b", "dir_a": side, "key": "way", "door": False, "portal": {"face": "a", "hand_front": {"along": step}}}
                self.assertAlmostEqual(sc.front_shift(world, edge, middle, grid.CELL_UNITS, WIDTH), step, msg="%s %s" % (side, step))


class Road(unittest.TestCase):
    def laid(self, entered="space:town", door=False, **portal):
        layout = mock.Mock()
        layout.doors.portals_from = {"a": [{"dir": "north", "hand_front": FRONT, **portal}]}
        here = {"next": [], "targets": ["b"], "secret": False, "back": b"", "crossing": []}
        frames = {"a": ground_model.ml.WORLD, "b": entered}
        rect = Rect2(0.0, 0.0, grid.CELL_UNITS, grid.CELL_UNITS)
        with mock.patch.object(ground_model.ml, "frame_of", side_effect=lambda _layout, rid: frames[rid]), \
                mock.patch.object(ground_model.ml, "rect_of", return_value=rect):
            ground_model.to_hand_front(layout, "a", ground_model.road_offsets.SIDES.index("north"), here, door)
        return here

    def test_the_road_runs_to_the_window_the_walk_crosses(self):
        here = self.laid()
        self.assertEqual(here["next"], ["b"])
        self.assertAlmostEqual(here["crossing"][0].x, grid.CELL_UNITS / 2 + hand_front.ALONG_MOST / grid.CELL_UNITS)
        self.assertAlmostEqual(here["crossing"][0].y, grid.CELL_UNITS / 2)

    def test_the_road_keeps_the_middle_where_the_walk_does_not_cross_at_the_window(self):
        for case in ({"entered": ground_model.ml.WORLD}, {"door": True}, {"gated": True}):
            self.assertEqual(self.laid(**case)["next"], [], case)


if __name__ == "__main__":
    unittest.main()
