import unittest

from bake.shared import way_shape
from bake.tools.vertical_ways_census import Rects
from bake.ways import way_encode
from tools import way_pairs


class WayPairs(unittest.TestCase):
    def setUp(self):
        self.rooms = Rects.__new__(Rects)
        self.rooms.rect = {"lo": ("inside", -1, -0.25, 2, 0.5, 0), "hi": ("inside", -0.5, -0.5, 1, 1, 1)}
        self.rooms.scale = {"lo": 0.5, "hi": 0.5}
        self.edge = dict(key="hi:down|lo:up", a="hi", b="lo", dir_a="down", dir_b="up", kind="ladder",
                         kind_source="words", material="wood", door=0, hidden=0, one_way="", disagree=0, culture="")
        self.lo = self.end("up", "hi", [1.0, 2.0])
        self.hi = self.end("down", "lo", [2.0, 1.0], facing_way="arrow")
        self.records = {"hi": {"down": self.hi}, "lo": {"up": self.lo}}

    @staticmethod
    def end(direction, far, at, way="ladder", **extra):
        return way_encode.encode(direction, dict(at=at, way=way, facing=90.0, **extra)) | {"far": far}

    def pair(self):
        return way_pairs.pair_report(self.edge, self.rooms, self.records)

    def test_only_the_drawing_end_reports_the_owned_prop(self):
        self.lo["owns_prop"] = "ladder@northwest"
        ends = self.pair()["ends"]
        self.assertEqual(ends["up"]["owns_prop"], "ladder@northwest")
        self.assertNotIn("owns_prop", ends["down"])

    def test_equal_plan_anchors_different_room_coordinates(self):
        self.lo["arrow_off"] = [-1.0, 2.0]
        self.lo["arrive_off"] = [-2.0, -0.5]
        pair = self.pair()
        up, down = pair["ends"]["up"], pair["ends"]["down"]
        self.assertEqual(pair["comparison"]["anchor_distance"], 0.0)
        self.assertEqual(up["anchor"], (2.0, 1.0))
        self.assertEqual(up["mouth"], (1.5, 2.0))
        self.assertEqual(up["arrival"], (1.0, 0.75))
        self.assertEqual(up["nominal"]["plan_bounds"], up["piece"])
        self.assertIsNone(down["piece"])
        self.assertIsNotNone(down["nominal"])
        self.assertEqual(down["nominal"]["surface"], "floor")
        self.assertEqual(up["nominal"]["surface"], "ceiling")
        self.assertEqual(pair["comparison"]["screen"], "overlap")

    def test_rotated_door_cut_and_cover_are_distinct(self):
        self.edge.update(hidden=1, door=1, kind="stairs")
        self.records["hi"]["down"] = self.end("down", "lo", [0.0, 0.0], way="stairs", way_door=True)
        pair = self.pair()
        down = pair["ends"]["down"]
        nominal = down["nominal"]
        self.assertTrue(pair["hidden"])
        self.assertEqual(nominal["base_hatch_bounds"], down["reservation"])
        x0, y0, x1, y1 = nominal["plan_bounds"]
        width, depth = nominal["local_size"]
        self.assertAlmostEqual(x1-x0, depth * 0.5)
        self.assertAlmostEqual(y1-y0, width * 0.5)
        self.assertAlmostEqual(x0 - down["reservation"][0], way_shape.opening_margin() * 0.5)
        self.assertLess(x1-x0, down["piece"][2]-down["piece"][0])

    def test_a_winding_cut_keeps_its_shape_rule(self):
        self.records["hi"]["down"] = self.end("down", "lo", [0.0, 0.0], way="winding")
        self.assertTrue(self.pair()["ends"]["down"]["nominal"]["round_rule"])

    def test_separation_reports_a_gap_with_no_pass_or_fail(self):
        self.hi["at"] = [-5.0, 1.0]
        comparison = self.pair()["comparison"]
        self.assertEqual(comparison["screen"], "separate")
        self.assertLess(comparison["reservation_spans"][0], 0)
        self.assertLess(comparison["nominal_spans"][0], comparison["reservation_spans"][0])

    def test_a_matching_direction_to_another_room_is_not_a_match(self):
        self.hi["far"] = "elsewhere"
        pair = self.pair()
        self.assertEqual(pair["comparison"]["screen"], "unmatched record")
        self.assertNotIn("reservation", pair["ends"]["down"])

    def test_skip_the_plan_comparison_for_noncomparable_routes(self):
        self.rooms.rect["hi"] = ("outside", -0.5, -0.5, 1, 1, 1)
        self.assertEqual(self.pair()["comparison"], {"screen": "different frames"})
        self.rooms.rect["hi"] = self.rooms.rect["lo"]
        self.hi["ground"] = True
        self.assertEqual(self.pair()["comparison"], {"screen": "other geometry"})
        self.edge.update(one_way="drop", b="", dir_b="")
        pair = self.pair()
        self.assertEqual(pair["comparison"], {"screen": "not reciprocal"})
        self.assertEqual(set(pair["ends"]), {"down"})
