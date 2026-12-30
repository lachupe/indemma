"""FIX.793 S3/T3: who is drawn together on one line (side_stretches.drawn_together()), the one rule of a twin's hold (twin_holds()) and the
census of positions with two keys' pieces (bake/tools/place_walls_census.py pair_class()): rules any correct map satisfies, no map state."""
from __future__ import annotations

import math
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.side_pieces import side_stretches as st  # noqa: E402
from bake.tools import place_walls_census as pw  # noqa: E402


def lone(room, side):
    return {"key": "%s:%s|" % (room, side), "a": room, "dir_a": side}


def shared(a, da, b, db):
    return {"key": "%s:%s|%s:%s" % (a, da, b, db), "a": a, "dir_a": da, "b": b, "dir_b": db}


class Together(unittest.TestCase):
    def test_two_rooms_side_by_side_in_one_cell_are_drawn_together(self):
        # 107784 / 107787: two half-cell rooms beside each other, their floors half a unit apart; both lay the forest on the cell's line
        rs = {"84": {"rect": (546.5, -75, 547, -74), "floor": 10.9}, "87": {"rect": (546, -75, 546.5, -74), "floor": 11.4}}
        self.assertTrue(st.drawn_together({"rooms": rs})(lone("84", "south"), lone("87", "south")))

    def test_twins_on_one_rectangle_at_one_floor_are_drawn_together(self):
        rs = {"1": {"rect": (0, 0, 1, 1), "floor": 0.0}, "2": {"rect": (0, 0, 1, 1), "floor": 0.1}}
        self.assertTrue(st.drawn_together({"rooms": rs})(lone("1", "north"), lone("2", "north")))

    def test_two_houses_a_face_step_apart_each_keep_their_own_wall(self):
        rs = {"1": {"rect": (0, 0, 1, 1), "floor": -4.6, "terrain": "INDOORS"}, "2": {"rect": (1, 0, 2, 1), "floor": 0.0, "terrain": "INDOORS"}}
        together = st.drawn_together({"rooms": rs})
        self.assertFalse(together(lone("1", "east"), lone("2", "west")))
        rs["1"]["sky"] = rs["2"]["sky"] = "underground"
        self.assertTrue(st.drawn_together({"rooms": rs})(lone("1", "east"), lone("2", "west")), "under the rock: foot_course's drop")
        del rs["1"]["sky"], rs["2"]["sky"]
        rs["1"]["floor"] = -1.5
        self.assertTrue(st.drawn_together({"rooms": rs})(lone("1", "east"), lone("2", "west")))


class Lines(unittest.TestCase):
    def test_a_frame_rows_third_and_a_whole_cell_meet_on_one_line(self):
        # Bree 117700 north (a whole cell's top at -105) and 120171 south (a third-cell row's foot at -104.999): one line, one owner
        rs = {"00": {"rect": (239.0, -106.0, 240.0, -105.0)}, "71": {"rect": (239.167, -104.999, 239.833, -104.666)}}
        a, b = st.line_of(rs, lone("00", "north")), st.line_of(rs, lone("71", "south"))
        self.assertEqual(a[0], b[0])
        by = {e["key"]: e for e in (lone("00", "north"), lone("71", "south"))}
        got = st.plan(rs, by, {k: {"blocker": "kit_wall"} for k in by}, lambda rec: True)
        self.assertEqual(len(got), 1)


class Twins(unittest.TestCase):
    sides = {"t:north|": {"same_as": "s:north|"}, "u:north|": {"same_as": "v:north|"}}
    by = {"t:north|": lone("t", "north"), "u:north|": lone("u", "north")}

    def test_a_twin_of_a_laid_side_shows_it(self):
        got = st.twin_holds({"aloft": set()}, self.sides, self.by, (), {"s:north|": [1]})
        self.assertEqual(got, {"t:north|": st.TWIN})

    def test_a_twin_of_a_line_another_key_lays_shows_that_key(self):
        got = st.twin_holds({"aloft": set()}, self.sides, self.by, (), {"v:north|": [1]}, held={"s:north|": st.HELD}, ceded={"v:north|": [(0.0, 1.0)]})
        self.assertEqual(got, {"t:north|": st.HELD, "u:north|": st.HELD})


class Census(unittest.TestCase):
    def test_classes_by_rule(self):
        world = {"rooms": {"1": {"rect": (0, 0, 1, 1), "floor": 0.0}, "2": {"rect": (1, 0, 2, 1), "floor": 0.0},
                           "3": {"rect": (0, 0, 1, 1), "floor": 0.0}, "4": {"rect": (0, 0, 1, 1), "floor": 4.0}}}
        together = st.drawn_together(world)

        def cls(k1, k2, base=None):
            return pw.pair_class(k1, k2, {}, None, world, together, base)
        self.assertEqual(cls("ring:bree:3", "1:north|"), "pseudo")
        self.assertEqual(cls("1:north|", "1:east|"), "own_corner")
        self.assertEqual(cls("1:north|", "2:west|"), "corner")
        self.assertEqual(cls("1:north|", "2:north|"), "end_meet")       # two stretches meeting at a point of one line
        self.assertEqual(cls("1:north|", "3:north|"), "double")         # twins at one floor, both laying the line
        self.assertEqual(cls("1:north|", "4:north|"), "apart")          # a storey over it on one rectangle
        self.assertEqual(cls("1:north|", "4:north|", lambda k: 0.0), "one_floor")     # ... whose course stands on the floor under it
        world["rooms"]["5"] = {"rect": (0, -1, 1, 0), "floor": 0.0, "deck": 1}
        world["rooms"]["6"] = {"rect": (0, -1, 1, 0), "floor": 0.0}
        self.assertEqual(cls("5:north|", "6:north|"), "apart")          # two decks of one cell: two passes, each on its floor

    def test_walls_on_two_lines_are_double_only_where_their_stone_meets(self):
        world = {"rooms": {"1": {"rect": (0, 0, 1, 1), "floor": 0.0}, "2": {"rect": (0, 1.125, 1, 2), "floor": 0.0}, "3": {"rect": (0, 0, 1, 1), "floor": 0.0}}}
        together = st.drawn_together(world)

        def cls(k1, k2, met):
            return pw.pair_class(k1, k2, {}, lambda key, axis: (0.0, 16.0), world, together, None, met)
        self.assertEqual(cls("1:north|", "2:south|", False), "two_lines")
        self.assertEqual(cls("1:north|", "2:south|", True), "double")
        self.assertEqual(cls("1:north|", "3:north|", False), "double")

    def test_the_report_names_every_class_and_every_pair_of_walls_on_two_lines(self):
        pairs = {("%d:north|" % i, "%d:south|" % (i + 50), "land", 0): 1 for i in range(20)}
        got = {"positions": 20, "counts": dict.fromkeys(pw.TWO_KEY_CLASSES, 0) | {"two_lines": 20}, "pairs": {"two_lines": pairs}}
        text = "\n".join(pw.stretches_report(got, 3))
        for name in pw.TWO_KEY_CLASSES:
            self.assertIn(name, text)
        for key, other, _, _ in pairs:
            self.assertIn("%s + %s" % (key, other), text)

    def test_stone_stands_behind_the_line_its_wall_faces_from(self):
        deep, north, south = (-1.0, 0.0), math.pi, 0.0
        self.assertFalse(pw.stones_meet((0.0, 0.0, north, deep), (0.0, 2.0, south, deep)))
        self.assertTrue(pw.stones_meet((0.0, 0.0, south, deep), (0.0, 0.5, south, deep)))
        self.assertTrue(pw.stones_meet((0.0, 0.0, south, deep), (0.0, 1.5, north, deep)))
        self.assertTrue(pw.stones_meet((0.0, 0.0, north, None), (0.0, 2.0, south, deep)))
        self.assertTrue(pw.stones_meet((0.0, 0.0, north, deep), (0.0, 2.0, math.pi / 2.0, deep)))

    def test_a_buildings_inside_not_shown_to_the_other_room_is_apart(self):
        self.assertEqual(pw.pair_class("1:north|", "2:south|", {"2:south|": ["2"]}), "inside_apart")


if __name__ == "__main__":
    unittest.main()
