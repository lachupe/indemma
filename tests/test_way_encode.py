import math
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import way_shape as ws  # noqa: E402
from bake.ways import way_encode  # noqa: E402
from bake.ways.way_records import Packed, Strings, native  # noqa: E402


def box(off):
    return (off[0], off[1], off[2], off[3])


def inside(inner, outer, slack=0.011):
    return inner[0] >= outer[0] - slack and inner[1] >= outer[1] - slack and inner[2] <= outer[2] + slack and inner[3] <= outer[3] + slack


class Shape(unittest.TestCase):
    def test_a_winding_down_hole_is_round_and_straight_stairs_are_not(self):
        self.assertTrue(ws.round_hole({"way": "winding"}))
        self.assertFalse(ws.round_hole({"way": "stairs"}))
        self.assertFalse(ws.round_hole({"way": "ladder"}))

    def test_a_turned_way_turns_its_footprint(self):
        size = ws.size("stairs")
        for facing, across in ((0.0, False), (90.0, True), (180.0, False), (270.0, True)):
            row = way_encode.encode("up", {"at": [1.0, -2.0], "facing": facing, "way": "stairs", "placed_by": "default"})
            off = row["footprint_off"]
            wide, deep = off[2] - off[0], off[3] - off[1]
            want = (float(size[1]), float(size[0])) if across else (float(size[0]), float(size[1]))
            self.assertAlmostEqual(wide, want[0], places=2)
            self.assertAlmostEqual(deep, want[1], places=2)

    def test_a_way_down_opens_inside_its_footprint_and_margin(self):
        for kind in ("ladder", "trapdoor", "hole", "stairs", "climb", "tree"):
            row = way_encode.encode("down", {"at": [0.0, 0.0], "facing": 180.0, "way": kind, "placed_by": "default"})
            margin = ws.opening_margin()
            print_box = box(row["footprint_off"])
            grown = (print_box[0] - margin, print_box[1] - margin, print_box[2] + margin, print_box[3] + margin)
            self.assertTrue(inside(box(row["opening_off"]), grown), kind)

    def test_a_ladder_down_opens_only_its_hole(self):
        row = way_encode.encode("down", {"at": [0.0, 0.0], "facing": 180.0, "way": "ladder", "placed_by": "default"})
        opening = row["opening_off"]
        cut = ws.hole_row("ladder")
        margin = 2.0 * ws.opening_margin()
        self.assertAlmostEqual(opening[2] - opening[0], cut["width"] + margin, places=2)
        self.assertAlmostEqual(opening[3] - opening[1], cut["depth"] + margin, places=2)

    def test_the_arrow_stands_at_the_mouth_before_the_way(self):
        for direction, facing in (("up", 0.0), ("down", 180.0), ("up", 90.0)):
            place = {"at": [2.0, 1.0], "facing": facing, "way": "stairs", "placed_by": "default"}
            row = way_encode.encode(direction, place)
            reach = float(ws.size_of(place)[1]) / 2.0 + ws.number("mouth")
            self.assertAlmostEqual(math.hypot(*row["arrow_off"]), reach, places=2)

    def test_the_arrival_spot_keeps_off_every_kept_way(self):
        ends = {"up": {"at": [3.0, 2.0], "facing": 0.0, "way": "stairs", "placed_by": "default"},
                "down": {"at": [-3.0, 2.0], "facing": 180.0, "way": "ladder", "placed_by": "default"}}
        kept = way_encode.kept_of(ends)
        for direction, place in ends.items():
            row = way_encode.encode(direction, place, kept)
            here = place["at"]
            spot = (here[0] + row["arrive_off"][0], -(here[1] + row["arrive_off"][1]))
            for rect in kept:
                self.assertFalse(ws.rect_has_point(rect, (ws.F(spot[0]), ws.F(spot[1]))), direction)

    def test_the_arrival_spot_steps_aside_from_a_kept_box(self):
        place = {"at": [0.0, 0.0], "facing": 0.0, "way": "stairs", "placed_by": "default"}
        free = way_encode.encode("up", place, [(ws.F(50.0), ws.F(50.0), ws.F(1.0), ws.F(1.0))])["arrive_off"]
        spot = (ws.F(free[0]), ws.F(-free[1]))
        blocked = way_encode.encode("up", place, [(spot[0] - ws.F(0.6), spot[1] - ws.F(0.6), ws.F(1.2), ws.F(1.2))])["arrive_off"]
        self.assertNotEqual(free, blocked)
        self.assertGreaterEqual(math.hypot(blocked[0] - free[0], blocked[1] - free[1]), 0.6)

    def test_a_way_up_opens_its_footprint_grown_by_the_margin(self):
        row = way_encode.encode("up", {"at": [1.0, 1.0], "facing": 90.0, "way": "stairs", "placed_by": "default"})
        margin = ws.opening_margin()
        for got, base, sign in zip(row["opening_off"], row["footprint_off"], (-1, -1, 1, 1)):
            self.assertAlmostEqual(got, base + sign * margin, places=2)

    def test_ends_over_the_ground_or_arrows_carry_no_shape(self):
        for place in ({"at": [0.0, 0.0], "way": "ladder", "ground_way": {"lo": "1"}}, {"at": [0.0, 0.0], "way": "ladder", "facing_way": "arrow"}):
            row = way_encode.encode("down", place)
            self.assertNotIn("footprint_off", row)
            self.assertEqual(row["ground"], "ground_way" in place)
            self.assertEqual(row["arrow"], "facing_way" in place)

    def test_arrow_down_carries_opening_without_footprint(self):
        for kind in ("ladder", "stairs", "hole", "climb", "trapdoor", "winding"):
            place = {"at": [4.45, 0.0], "facing": 90.0, "way": kind, "facing_way": "arrow", "drawn_here": False}
            drawn = dict(place)
            drawn.pop("facing_way")
            drawn.pop("drawn_here")
            row = way_encode.encode("down", place)
            want = way_encode.encode("down", drawn)
            self.assertTrue(row["arrow"])
            self.assertFalse(row["ground"])
            self.assertNotIn("footprint_off", row)
            self.assertEqual(row["opening_off"], want["opening_off"], kind)
            self.assertEqual(row["arrow_off"], want["arrow_off"], kind)
        self.assertNotIn("opening_off", way_encode.encode("up", {"at": [0.0, 0.0], "way": "ladder", "facing_way": "arrow"}))
        self.assertNotIn("opening_off", way_encode.encode("down", {"at": [0.0, 0.0], "way": "ladder", "ground_way": {"lo": "1"}}))
        kept = way_encode.kept_of({"down": {"at": [0.0, 0.0], "facing": 180.0, "way": "ladder", "facing_way": "arrow"}})
        self.assertEqual(len(kept), 1)

    def test_facing_is_kept_in_one_turn(self):
        row = way_encode.encode("up", {"at": [0.0, 0.0], "facing": -90.0, "way": "stairs"})
        self.assertAlmostEqual(row["facing"], 270.0)

    def test_place_reads_back_as_it_was_written(self):
        place = {"at": [1.5, -2.25, 0.5], "facing": 90.0, "border": 2, "beneath": False, "way": "ladder",
                 "ground_way": {"a": (1.0, 2.0, 3.5), "profile": Packed([(1.0, 2.0, 3.0), (4.0, 5.0, 6.0)]), "stages": [[(1.0, 2.0, 3.0), (1.0, 4.0, 3.0)]],
                                "faces": [[18, 19]]}}
        written = way_encode.gd_native(place)
        self.assertEqual(native(written), place)
        self.assertIsInstance(native(written)["ground_way"]["profile"], Packed)
        self.assertEqual(way_encode.gd_native(native(written)), written)


class TypedArrays(unittest.TestCase):
    def test_a_list_of_room_names_is_godots_typed_string_array(self):
        named = {"clear_of": Strings(["12", "13"]), "into": ["12"]}
        encoded = way_encode.gd_native(named)
        self.assertEqual(encoded["args"][1], {"type": "Array", "elem_type": "String", "args": ["s:12", "s:13"]})
        self.assertEqual(encoded["args"][3], ["s:12"])
        back = native(encoded)
        self.assertIsInstance(back["clear_of"], Strings)
        self.assertEqual(way_encode.gd_native(back), encoded)


if __name__ == "__main__":
    unittest.main()
