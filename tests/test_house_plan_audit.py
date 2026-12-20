import unittest

from tools.house_lab.plan_audit import inspect_plans


class HousePlanAudit(unittest.TestCase):
    def setUp(self):
        self.wall = {"part": "wall", "shape": "box", "key": "s1/bay/exterior",
                     "origin": [0, 7, 0], "size": [4, 4, 0.3]}
        self.rail = {"part": "sill_beam", "key": "s1/bay/exterior/rail",
                     "origin": [0, 4.8, 0], "size": [4, 0.4, 0.3]}
        self.plan = {"rooms": ["a"], "offsets": [[0, 0]], "finish": {"lining": "wood"}, "placements": [self.wall, self.rail], "wall_top": 4.6}
        self.doc = {"crowns": {"a": self.plan}}
        self.plots = {"a": [0, 0, 1, 1, 0, 2, 1, "", "roofed"], "b": [0, 1, 1, 1, 0, 1.5, 1, "", "open"]}
        self.rooms = {"a": {"exits": {"north": {"target": "b"}}}}
        self.way = {"drawer": "way_object", "states": ["open"], "faces": {
            "a": {"room": "a", "dir": "north", "exit": True, "far": "b", "window": {"at": [0, 8], "height": 3, "width": 2}},
            "b": {"room": "b", "dir": "south", "exit": True, "far": "a", "window": {"at": [0, -8], "height": 3, "width": 2}}}}
        self.sides = {"gate": self.way}

    def audit(self):
        return inspect_plans(self.doc, self.plots, self.sides, self.rooms)

    def test_paired_entrance_and_supported_rail(self):
        self.assertEqual(self.audit()[1:], ([], []))
        self.rail["origin"][1] += 0.2
        issues = self.audit()[1]
        self.assertTrue(any("rail joint" in text for text in issues))
        self.assertTrue(any("wall foot" in text for text in issues))

    def test_missing_and_duplicate_entrance(self):
        self.sides.clear()
        self.assertIn("0 opening records", self.audit()[1][0])
        self.sides.update(one=self.way, two=self.way)
        self.assertIn("2 opening records", self.audit()[1][0])

    def test_wrong_leaf_and_displaced_mouth(self):
        self.way["faces"]["b"]["window"]["at"][0] += 1
        self.way["leaf"] = {"kind": "kit"}
        issues = self.audit()[1]
        self.assertTrue(any("leaf" in text for text in issues))
        self.assertTrue(any("centres" in text for text in issues))

    def test_model_needs_scene_check(self):
        self.way["drawer"] = "model:house"
        self.assertTrue(self.audit()[2])

    def test_stale_and_duplicate_plot(self):
        self.plan["offsets"][0][0] = 1
        self.plan["rooms"].append("a")
        issues = self.audit()[1]
        self.assertTrue(any("moved off" in text for text in issues))
        self.assertTrue(any("also belongs" in text for text in issues))
