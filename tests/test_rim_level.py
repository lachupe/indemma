import json
import os
import tempfile
import types
import unittest
from unittest import mock

import numpy as np

from bake.inputs import room_reading
from bake.planes import rim_level
from bake.side_pieces import side_rim
from bake.side_plan import side_hand
from bake.verification import checks


def held(across, takes_all=True, neighbour=None):
    base = np.full((8, 20), float(across))
    blocks = {"1": (8, 16, 0, 8)}
    if neighbour is not None:
        blocks["2"] = (0, 8, 0, 8)
    floors = {"1": 10.0, "2": neighbour}
    free = np.ones(base.shape, bool)
    return rim_level.held({"1": "w"}, blocks, lambda i, rows, columns: np.full(rows.shape, floors[i]), base, lambda i: free, free)


class RimLevel(unittest.TestCase):
    def test_a_rim_side_over_a_drop_keeps_the_room_level_to_its_line_and_the_land_beyond_low(self):
        mask, value = held(4.0)
        self.assertTrue(mask[:, 8:12].all())
        self.assertTrue((value[:, 8:12] == 10.0).all())
        self.assertFalse(mask[:, 7].any())
        self.assertTrue(mask[:, 5:7].all())
        self.assertTrue((value[:, 5:7] == 4.0).all())
        self.assertFalse(mask[:, 12:].any())

    def test_a_room_across_keeps_its_own_land(self):
        mask, _value = held(4.0, neighbour=0.0)
        self.assertTrue(mask[:, 8:12].all())
        self.assertFalse(mask[:, :8].any())

    def test_a_side_without_a_drop_is_left_to_the_land(self):
        self.assertFalse(held(9.5)[0].any())
        self.assertFalse(held(4.0, neighbour=10.0)[0].any())


class Record(unittest.TestCase):
    def test_the_record_is_the_held_points_of_the_tiles_own_cells_at_their_values(self):
        points = {}
        base = np.full((8, 20), 4.0)
        free = np.ones(base.shape, bool)
        mask, value = rim_level.held({"1": "w"}, {"1": (8, 16, 0, 8)}, lambda i, rows, columns: np.full(rows.shape, 10.0), base, lambda i: free,
                                     free, points)
        got = rim_level.record(points, value, (0, 8, 0, 20), (100, 200))["1 w"]
        self.assertEqual(sorted((j - 100, i - 200) for j, i, _v in got), sorted(zip(*(a.tolist() for a in np.nonzero(mask)), strict=True)))
        self.assertTrue(all(v == value[j - 100, i - 200] for j, i, v in got))
        self.assertEqual(rim_level.record(points, value, (0, 8, 12, 20), (100, 200)), {})

    def test_one_tile_without_a_record_leaves_none(self):
        self.assertIsNone(rim_level.gather([{}, None]))
        self.assertEqual(rim_level.gather([{"1 w": [[0, 0, 1.0]]}, {"1 w": [[1, 0, 1.0]]}]), {"1 w": [[0, 0, 1.0], [1, 0, 1.0]]})


RECORD = {"1 w": [[3, i, 10.0] for i in range(8, 12)]}


class DrawnRim(unittest.TestCase):
    def judged(self, points, wet=None):
        fine = np.full((8, 20), 4.0)
        fine[:, 8:16] = 10.0
        for at, height in points.items():
            fine[at] = height
        return rim_level.judge(RECORD, fine, wet)

    def test_a_held_point_sunk_into_a_slot_is_a_pit(self):
        self.assertEqual(self.judged({(3, 10): 5.0}), ([("1 w", 1)], [("1 w", 1)]))

    def test_a_point_that_stands_or_a_drop_that_opens_to_the_side_is_no_pit(self):
        self.assertEqual(self.judged({(3, 10): 9.0}), ([], []))
        self.assertEqual(self.judged({(j, i): 5.0 for j in range(2, 6) for i in range(8, 12)}), ([("1 w", 4)], []))

    def test_a_slot_under_water_is_counted_only(self):
        wet = np.zeros((8, 20), bool)
        wet[3, 10] = True
        self.assertEqual(self.judged({(3, 10): 5.0}, wet), ([("1 w", 1)], []))


class Check(unittest.TestCase):
    def said(self, report, fine):
        world = types.SimpleNamespace(planes_faces=lambda: report, fine=lambda: fine, wet=lambda: None)
        calls = []

        def expect(ok, message, check, count):
            calls.append(("rule", check, ok))
        expect.note = lambda check, line: calls.append(("note", check))
        expect.count = lambda check, value, message: calls.append(("count", check, value))
        checks.verify_rim_level(world, expect)
        return calls

    def test_a_world_without_a_record_proves_nothing_and_does_not_fail(self):
        self.assertEqual(self.said({}, None), [("note", "rim_level")])

    def test_a_record_is_counted_and_judged(self):
        fine = np.full((8, 20), 10.0)
        fine[3, 10] = 5.0
        self.assertEqual(self.said({"rim_level": {"1 w": [[3, 10, 10.0]]}}, fine), [("count", "rim_moved", 1), ("rule", "rim_level", False)])


class RimSides(unittest.TestCase):
    def sides(self, lines, rooms, ids):
        with tempfile.TemporaryDirectory() as folder:
            for name, doc in (("sides_hand.json", {"lines": lines}), ("layout_hand.json", {"rooms": rooms})):
                with open(os.path.join(folder, name), "w", encoding="utf-8") as handle:
                    json.dump(doc, handle)
            with mock.patch.object(room_reading, "load", return_value=None), mock.patch.object(room_reading, "by_key", return_value=(None, ids)):
                return side_hand.rim_sides(folder, "a map")

    def test_only_a_hand_line_that_stands_something_on_the_edge_or_falls_beyond_is_a_rim(self):
        lines = {"rocks": {"kind": "rock", "sides": ["1 east"]}, "down": {"kind": "cliff", "way": "down", "sides": ["2 west"]},
                 "up": {"kind": "cliff", "way": "up", "sides": ["3 west"]}, "gentle": {"kind": "slope", "sides": ["4 west"]}}
        self.assertEqual(self.sides(lines, {}, {}), {"1": "e", "2": "w"})

    def test_a_closing_the_hands_layout_states_is_a_rim_too(self):
        rooms = {"mume:10": {"boundaries": {"north": "rock", "east": "hedge", "south": "none"}}, "mume:20": {"boundaries": {"west": "stone"}},
                 "mume:30": {"boundaries": {"west": "rock"}}}
        self.assertEqual(self.sides({}, rooms, {"mume:10": 1, "mume:20": 2}), {"1": "en", "2": "w"})

    def test_a_hand_line_speaks_before_the_layouts_closing(self):
        rooms = {"mume:10": {"boundaries": {"north": "rock", "east": "rock"}}}
        lines = {"gentle": {"kind": "slope", "sides": ["1 north"]}}
        self.assertEqual(self.sides(lines, rooms, {"mume:10": 1}), {"1": "e"})

    def test_the_rim_kinds_are_the_hand_kinds_the_course_stands(self):
        self.assertEqual(set(side_hand.RIM_KINDS), set(side_hand.HAND_KINDS.values()) & set(side_rim.STANDING))


if __name__ == "__main__":
    unittest.main()
