import copy
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.ways import way_records
from tests import test_way_sides_carried


class DoorLeafFitTest(unittest.TestCase):
    def test_mixed_yard_face_gets_field_gate_while_indoor_face_keeps_kit(self):
        decided = {
            "key": "11995:east|12032:west",
            "drawer": "way_object",
            "kind": "door",
            "leaf": {
                "kind": "kit",
                "material": "timber",
                "size": [2.75, 3.4],
                "per_face": {
                    "a": {"model": {"kit": "mannish", "file": "res://assets/wallkits/mannish/door-leaf.glb", "size": [2.62, 3.36, 0.25], "pair": False}},
                    "b": {"model": {"kit": "mannish", "file": "res://assets/wallkits/mannish/door-leaf.glb", "size": [2.62, 3.36, 0.25], "pair": False}},
                },
            },
            "opening": {"width": 2.75, "height": 3.4, "depth": 1.3, "shape": "arch"},
            "faces": {
                "a": {"room": "11995", "dir": "east", "frame": "world", "window": {"at": [8.0, 0.0], "width": 2.75, "height": 3.4}},
                "b": {"room": "12032", "dir": "west", "frame": "space:barn", "window": {"at": [-8.0, 0.0], "width": 2.75, "height": 3.4}},
            },
            "by": {"leaf": "EdgeWays.door()"},
        }
        doc = {"sides": {"schema": 1, "rows": {decided["key"]: copy.deepcopy(decided)}}}
        answers = {
            decided["key"]: {
                "faces": {
                    "a": {"wall": "course:drystone_wall", "depth": 0.6, "flanks": [1.71, 1.55]},
                    "b": {"wall": "kit", "depth": 0.6, "flanks": [4.15, 4.15]},
                },
                "hinge": "a",
                "framed": True,
            }
        }
        way_records.set_walls(doc, answers)
        got = doc["sides"]["rows"][decided["key"]]
        self.assertEqual(got["faces"]["a"]["window"]["height"], way_records.FIELD_GATE_H)
        self.assertEqual(got["faces"]["b"]["window"]["height"], 3.4)
        self.assertEqual(got["leaf"]["per_face"]["a"], {"kind": "field_gate", "material": "timber", "size": [2.75, way_records.FIELD_GATE_H]})
        self.assertIn("model", got["leaf"]["per_face"]["b"])
        self.assertTrue(test_way_sides_carried.yard_gated(
            test_way_sides_carried.unstaged(decided),
            test_way_sides_carried.unstaged(got),
        ))

    def test_a_yard_gate_is_as_tall_as_its_course_and_not_as_its_flanks(self):
        decided = {
            "key": "10:east|11:west",
            "drawer": "way_object",
            "kind": "door",
            "leaf": {"kind": "plank", "material": "timber", "size": [1.5, 2.4]},
            "faces": {
                "a": {"room": "10", "dir": "east", "frame": "world", "window": {"at": [8.0, 0.0], "width": 1.5, "height": 2.4}},
                "b": {"room": "11", "dir": "west", "frame": "world", "window": {"at": [-8.0, 0.0], "width": 1.5, "height": 2.4}},
            },
            "by": {"leaf": "EdgeWays.door()"},
        }
        doc = {"sides": {"schema": 1, "rows": {decided["key"]: copy.deepcopy(decided)}}}
        answers = {
            decided["key"]: {
                "faces": {
                    "a": {"wall": "course:drystone_wall", "depth": 0.6, "flanks": [1.3, 1.2], "course_top": 1.05},
                    "b": {"wall": "course:drystone_wall", "depth": 0.6, "flanks": [1.4, 1.3], "course_top": 1.05},
                },
                "hinge": "a",
                "framed": False,
            }
        }
        way_records.set_walls(doc, answers)
        got = doc["sides"]["rows"][decided["key"]]
        self.assertEqual(got["leaf"]["kind"], "field_gate")
        self.assertEqual(got["leaf"]["size"], [1.5, 1.05])
        self.assertEqual(got["faces"]["a"]["window"]["height"], 1.05)

    def test_mixed_plank_door_without_per_face_preserves_indoor_face(self):
        decided = {
            "key": "20:east|21:west",
            "drawer": "way_object",
            "kind": "door",
            "leaf": {"kind": "plank", "material": "timber", "size": [1.5, 2.6]},
            "faces": {
                "a": {"room": "20", "dir": "east", "frame": "world", "window": {"at": [8.0, 0.0], "width": 1.5, "height": 2.6}},
                "b": {"room": "21", "dir": "west", "frame": "space:house", "window": {"at": [-8.0, 0.0], "width": 1.5, "height": 2.6}},
            },
            "by": {"leaf": "EdgeWays.door()"},
        }
        doc = {"sides": {"schema": 1, "rows": {decided["key"]: copy.deepcopy(decided)}}}
        answers = {
            decided["key"]: {
                "faces": {
                    "a": {"wall": "course:drystone_wall", "depth": 0.6, "flanks": [1.65, 1.6]},
                    "b": {"wall": "kit", "depth": 0.6, "flanks": [3.8, 3.8]},
                },
                "hinge": "a",
                "framed": True,
            }
        }
        way_records.set_walls(doc, answers)
        got = doc["sides"]["rows"][decided["key"]]
        self.assertEqual(got["leaf"]["per_face"]["a"], {"kind": "field_gate", "material": "timber", "size": [1.5, way_records.FIELD_GATE_H]})
        self.assertIn("b", got["leaf"]["per_face"])
        self.assertEqual(got["leaf"]["per_face"]["b"], {})
        self.assertEqual(got["faces"]["a"]["window"]["height"], way_records.FIELD_GATE_H)
        self.assertEqual(got["faces"]["b"]["window"]["height"], 2.6)
        self.assertTrue(test_way_sides_carried.yard_gated(
            test_way_sides_carried.unstaged(decided),
            test_way_sides_carried.unstaged(got),
        ))

    def walled(self, drawer, outside, inside):
        size = [2.75, 3.4]
        row = {
            "key": "30:east|31:west",
            "drawer": drawer,
            "kind": "portal",
            "leaf": {"kind": "kit", "material": "timber", "size": size},
            "faces": {
                "a": {"room": "30", "dir": "east", "frame": "world", "window": {"at": [8.0, 0.0], "width": size[0], "height": size[1]}},
                "b": {"room": "31", "dir": "west", "frame": "space:house", "window": {"at": [-8.0, 0.0], "width": size[0], "height": size[1]}},
            },
            "by": {"leaf": "EdgeWays.door()"},
        }
        doc = {"sides": {"schema": 1, "rows": {row["key"]: row}}}
        way_records.set_walls(doc, {row["key"]: {"faces": {"a": {"wall": outside, "depth": 0.6}, "b": {"wall": inside, "depth": 0.6}}, "hinge": "a"}})
        return row["faces"]["a"]["window"]["height"], row["leaf"].get("per_face", {}).get("a", {}).get("kind", "kit")

    def test_a_house_front_keeps_its_door_where_a_gate_in_a_yard_and_a_paddock_stay_low(self):
        low = (way_records.FIELD_GATE_H, "field_gate")
        for course in way_records.YARD_COURSES:
            with self.subTest(course=course):
                self.assertEqual(self.walled("model:space:house", "course:" + course, "kit"), (3.4, "kit"))
                self.assertEqual(self.walled("way_object", "course:" + course, "kit"), low)
                self.assertEqual(self.walled("model:space:paddock", "course:" + course, "land"), low)
                self.assertEqual(self.walled("model:space:garden", "course:" + course, "none"), low)

    def farm_front(self, leaf, frame_piece, walls=("course:fence", "course:drystone_wall")):
        size = [2.4, 3.2]
        row = {
            "key": "40:west|41:east",
            "drawer": "model:space:yard",
            "kind": "portal",
            "leaf": {"kind": leaf, "material": "timber", "size": list(size), "opening": {"width": size[0], "height": size[1], "depth": 0.6, "shape": "square"}},
            "opening": {"width": size[0], "height": size[1], "depth": 0.6, "shape": "square"},
            "frame": {"kind": "portal", "file": "farm", "piece": frame_piece},
            "faces": {
                "a": {"room": "40", "dir": "west", "frame": "world", "window": {"at": [-8.0, 0.0], "width": size[0], "height": size[1]}},
                "b": {"room": "41", "dir": "east", "frame": "space:yard", "window": {"at": [8.0, 0.0], "width": size[0], "height": size[1]}},
            },
            "by": {"leaf": "EdgeWays.door()"},
        }
        doc = {"sides": {"schema": 1, "rows": {row["key"]: row}}}
        way_records.set_walls(doc, {row["key"]: {"faces": {f: {"wall": wall, "depth": 0.6} for f, wall in zip(("a", "b"), walls, strict=True)},
                                                 "opening": {"width": 2.4, "height": 1.6, "shape": "open"}, "hinge": "a"}})
        heights = {row["opening"]["height"], row["leaf"]["size"][1], row["faces"]["a"]["window"]["height"], row["faces"]["b"]["window"]["height"]}
        return row["leaf"]["kind"], heights

    def test_a_house_door_between_two_yard_walls_is_not_cut_down_to_a_field_gate(self):
        self.assertEqual(self.farm_front("plank", way_records.HOUSE_FRAME), ("plank", {3.2}))
        self.assertEqual(self.farm_front("field_gate", way_records.HOUSE_FRAME), ("field_gate", {way_records.FIELD_GATE_H}))
        self.assertEqual(self.farm_front("plank", "course"), ("field_gate", {way_records.FIELD_GATE_H}))

    def test_a_house_way_with_no_leaf_between_two_yard_walls_keeps_the_side_stages_cut(self):
        self.assertIn(1.6, self.farm_front("none", way_records.HOUSE_FRAME)[1])

    def test_a_house_way_outside_a_yard_keeps_the_cut_the_side_stage_made(self):
        for walls in (("kit", "kit"), ("land", "none"), ("course:fence", "kit")):
            self.assertIn(1.6, self.farm_front("plank", way_records.HOUSE_FRAME, walls)[1], walls)
            self.assertEqual(self.farm_front("plank", way_records.HOUSE_FRAME, walls), self.farm_front("plank", "course", walls), walls)


if __name__ == "__main__":
    unittest.main()
