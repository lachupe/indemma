"""Block B2: the cave owner census (bake/tools/cave_owner_census.py) on made-up rooms modelled on the proof rooms: who draws a cave room and
where a ruined kit's gaps look into the void. Rules of the classifier, not the map's numbers.

    python3 -m unittest tests.test_cave_owner_census
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.tools import cave_owner_census as C  # noqa: E402
from bake.cave_shell import rooms as R  # noqa: E402

RUINED = frozenset(("dwarven_ruined", "mannish_ruined"))


def room(k, west, south, owner="built", kit="dwarven_ruined", storey=0):
    return R.Room(k, "room " + k, "TUNNEL", west, south, 1.0, 1.0, storey, 0.0, kit, owner, False)


class Words(unittest.TestCase):
    def test_a_cave_name_with_no_builder_is_cave_worded(self):
        self.assertEqual(C.word_class("Smugglers' Burrow", "Barrels and crates under a low ceiling of wooden beams."), "cave")
        self.assertEqual(C.word_class("A Damp Crevasse", ""), "cave")

    def test_a_builder_word_in_the_name_or_words_keeps_the_kit(self):
        self.assertEqual(C.word_class("A Marble Tunnel", "Cracked slabs line this corridor."), "masonry")
        self.assertEqual(C.word_class("A Dark Passage", "The dwarves built this way long ago."), "masonry")

    def test_hand_cut_rock_alone_is_its_own_tier(self):
        self.assertEqual(C.word_class("Low Roofed Tunnel", "An old mine was operating here."), "dug")

    def test_no_cave_word_in_the_name_is_no_cave_class(self):
        self.assertEqual(C.word_class("Shattered Forge", "a large square chamber in a cave"), "")


class Classes(unittest.TestCase):
    def test_only_built_kitted_rooms_are_classed(self):
        self.assertEqual(C.room_classes("natural", "", "underground", "CAVERN", "A Cave", "", ("west",), RUINED), [])
        self.assertEqual(C.room_classes("built", "", "underground", "CAVERN", "A Cave", "", (), RUINED), [])

    def test_a_ruined_kit_with_a_void_side_is_ruined_gaps_void(self):
        got = C.room_classes("built", "dwarven_ruined", "underground", "TUNNEL", "Low Roofed Tunnel", "", ("west",), RUINED)
        self.assertIn("ruined_gaps_void", got)
        self.assertIn("cave_worded_built", got)
        whole = C.room_classes("built", "dwarven", "underground", "TUNNEL", "Low Roofed Tunnel", "", ("west",), RUINED)
        self.assertNotIn("ruined_gaps_void", whole)

    def test_a_builder_worded_room_is_never_a_defect(self):
        got = C.room_classes("built", "dwarven_ruined", "underground", "TUNNEL", "A Marble Tunnel", "", (), RUINED)
        self.assertEqual(got, ["builder_worded_built"])

    def test_a_house_kit_with_windows_under_the_rock(self):
        got = C.room_classes("built", "elven_house_ruined", "underground", "INDOORS", "Hall of Celebration", "", (), RUINED, True)
        self.assertEqual(got, ["windowed_underground"])
        self.assertEqual(C.room_classes("built", "elven_house", "open", "INDOORS", "Hall", "", (), RUINED, True), [])

    def test_the_side_bakes_rule_lays_no_window_under_the_rock(self):
        row = {"files": {"wall": "../house_parts/bree/wall", "wall_detail": "../house_parts/bree/wall-window"}, "variants": {}}
        self.assertFalse(C.windowed_under_rock(row))
        self.assertTrue(C.windowed_under_rock({"files": {"wall": "../house_parts/bree/wall-window"}}))       # a kit with no solid panel is listed

    def test_a_void_side_by_its_gap_kind(self):
        got = C.room_classes("built", "dwarven_ruined", "underground", "TUNNEL", "Forge", "", {"west": "way"}, RUINED)
        self.assertEqual(got, ["ruined_way_gaps"])
        got = C.room_classes("built", "dwarven_ruined", "underground", "TUNNEL", "Forge", "", {"west": "shaft"}, RUINED)
        self.assertEqual(got, ["ruined_gaps_void"])

    def test_an_indoors_cave_name_is_listed(self):
        got = C.room_classes("built", "dwarven", "underground", "INDOORS", "A Freezing Cave", "", (), RUINED)
        self.assertIn("indoors_cave_named", got)

    def test_open_sky_rooms_are_not_cave_worded(self):
        self.assertEqual(C.room_classes("built", "mannish", "open", "CITY", "Stone Passage", "", (), RUINED), [])


class Void(unittest.TestCase):
    def test_a_built_room_across_closes_the_gap(self):
        self.assertFalse(C.line_void("built", True, None))

    def test_the_surround_closes_where_it_keeps_its_rock(self):
        self.assertFalse(C.line_void(None, False, None))

    def test_only_the_shells_front_closes_beside_a_shell_room(self):
        self.assertTrue(C.line_void("shell", False, None))
        self.assertTrue(C.line_void("shell", False, False))     # the shell's back face is not drawn
        self.assertFalse(C.line_void("shell", False, True))
        self.assertTrue(C.line_void(None, True, None))

    def test_a_side_with_a_way_or_no_kit_letter_is_not_checked(self):
        rooms = {"1": room("1", 0.0, 0.0), "2": room("2", -1.0, 0.0, owner="natural", kit="")}
        self.assertEqual(C.sides_into_void(rooms, rooms["1"], "kkkk", {"north", "east", "south"}, None, lambda at: False), {"west": "broken_wall"})
        self.assertEqual(C.sides_into_void(rooms, rooms["1"], "-kkk", {"north", "east", "south"}, None, lambda at: False), {})
        self.assertEqual(C.sides_into_void(rooms, rooms["1"], "kkkk", {"west", "north", "east", "south"}, None, lambda at: True), {})

    def test_a_sloped_hidden_or_far_way_is_a_way_gap(self):
        rooms = {"1": room("1", 0.0, 0.0), "2": room("2", -1.0, 0.0, owner="natural", kit="")}
        got = C.sides_into_void(rooms, rooms["1"], "kkkk", {"west": {"hidden"}, "north": {"level"}, "east": {"level"}, "south": {"level"}}, None,
                                lambda at: False)
        self.assertEqual(got, {"west": "way"})

    def test_the_shells_plan_closes_a_ruins_gaps(self):
        rooms = {"1": room("1", 0.0, 0.0), "2": room("2", -1.0, 0.0, owner="natural", kit="")}
        rows = {k: [r.west, r.south, 1.0, 1.0, 0, 0.0, 1.0, "kkkk", "underground", "TUNNEL", "", ""] for k, r in rooms.items()}
        closed = C.planned(R.closing_sides(rooms, rows, []))
        self.assertEqual(C.sides_into_void(rooms, rooms["1"], "kkkk", {"north", "east", "south"}, None, lambda at: False, closed), {})

    def test_a_kept_room_of_another_storey_never_keeps_the_rock(self):
        rooms = {"1": room("1", 0.0, 0.0), "2": room("2", -1.0, -1.0, owner="natural", kit=""), "3": room("3", -1.0, 0.0, kit="dwarven", storey=1)}
        rows = {k: [r.west, r.south, 1.0, 1.0, r.storey, 0.0, 1.0, "kkkk", "underground", "TUNNEL", "", ""] for k, r in rooms.items()}
        beside = (-1.1, -0.5)       # within the rock the shell draws round room 2
        self.assertTrue(R.surround_gives_way(rows, {"2"}, 0)(beside))
        self.assertFalse(R.surround_gives_way(rows, {"2"}, 1)(beside))
        self.assertFalse(R.surround_gives_way(rows, {"2"}, 0)((-5, 5)))     # past it the surround keeps its rock (FIX.641)
        self.assertIn(("1", "west"), [(k, side) for k, side, _, _ in R.closing_sides(rooms, rows, [])])

    def test_a_kept_surround_closes_a_side_with_no_room_across(self):
        rooms = {"1": room("1", 0.0, 0.0)}
        self.assertEqual(C.sides_into_void(rooms, rooms["1"], "kkkk", set(), None, lambda at: False), {})
        self.assertEqual(len(C.sides_into_void(rooms, rooms["1"], "kkkk", set(), None, lambda at: True)), 4)

    def test_a_shell_face_behind_a_whole_kit_is_a_double_wall(self):
        rooms = {"1": room("1", 0.0, 0.0, kit="dwarven"), "2": room("2", -1.0, 0.0, owner="natural", kit="")}
        self.assertEqual(C.double_sides(rooms, rooms["1"], "kkkk", {}, None, RUINED, lambda at: False, lambda k, s, at: s == "west"), ["west"])
        ruin = {"1": room("1", 0.0, 0.0), "2": rooms["2"]}
        self.assertEqual(C.double_sides(ruin, ruin["1"], "kkkk", {}, None, RUINED, lambda at: False, lambda k, s, at: s == "west"), [])


if __name__ == "__main__":
    unittest.main()
