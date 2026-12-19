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

    def test_yard_gate_height_never_exceeds_low_flanks(self):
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
                    "a": {"wall": "course:drystone_wall", "depth": 0.6, "flanks": [1.1, 1.05]},
                    "b": {"wall": "course:drystone_wall", "depth": 0.6, "flanks": [1.2, 1.15]},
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


if __name__ == "__main__":
    unittest.main()
