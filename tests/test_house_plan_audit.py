import unittest

from tools.house_lab.plan_audit import inspect_plans


class HousePlanAudit(unittest.TestCase):
    def setUp(self):
        self.wall = {"part": "wall", "shape": "box", "key": "s1/bay/exterior",
                     "origin": [0, 7, 0], "size": [4, 4, 0.3]}
        self.rail = {"part": "sill_beam", "key": "s1/bay/exterior/rail",
                     "origin": [0, 4.8, 0], "size": [4, 0.4, 0.3]}
        self.plan = {"rooms": ["a"], "offsets": [[0, 0]], "size": [1, 1], "finish": {"lining": "wood"}, "placements": [self.wall, self.rail], "wall_top": 4.6}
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

    def test_courtyard_door_needs_a_leaf_and_a_matching_street_opening(self):
        self.plots["c"] = [3, 2, 1, 1, 0, 1.5, 1, "", "open"]
        self.sides["street"] = {"drawer": "way_object", "states": ["open", "closed"], "faces": {
            "a": dict(self.way["faces"]["a"], room="b", far="c"),
            "b": dict(self.way["faces"]["b"], room="c", far="b")}}
        counts, issues, _ = self.audit()
        self.assertEqual(counts["approach_doors"], 1)
        self.assertTrue(any("leaf" in text for text in issues))
        self.assertTrue(any("centres" in text for text in issues))
        self.sides["street"]["leaf"] = {"kind": "kit"}
        self.plots["c"][0] = 0
        self.assertEqual(self.audit()[1:], ([], []))

    def test_fractional_plot_rounding_cannot_hide_a_shifted_entrance(self):
        self.plots["b"][:4] = [0.334, 1, 0.333, 1]
        self.assertEqual(self.audit()[1:], ([], []))
        self.plots["b"][0] += 0.001
        self.assertIn("centres", self.audit()[1][0])

    def test_local_opening_uses_the_plot_centre_and_size(self):
        self.plots["b"][:4] = [0.25, 1, 0.5, 0.5]
        self.assertEqual(self.audit()[1:], ([], []))
        self.plots["b"][0] += 0.25
        self.assertIn("centres", self.audit()[1][0])

    def test_instances_have_local_centres_and_still_need_a_working_door(self):
        for key, face in self.way["faces"].items():
            face["frame"] = key
        self.plots["b"][0] += 3
        self.way["states"].append("closed")
        counts, issues, skipped = self.audit()
        self.assertEqual(counts["instance_ways"], 1)
        self.assertTrue(skipped)
        self.assertEqual(len(issues), 1)
        self.assertIn("leaf", issues[0])

    def test_model_needs_scene_check(self):
        self.way["drawer"] = "model:house"
        self.assertTrue(self.audit()[2])

    def test_a_plan_of_another_size_is_named(self):
        self.plan["size"] = [1.5, 1]
        self.assertTrue(any("export the plans again" in text for text in self.audit()[1]))
        self.plots["a"][:4] = [-0.25, 0, 1.5, 1]
        self.assertEqual(self.audit()[1:], ([], []))

    def test_stale_and_duplicate_plot(self):
        self.plan["offsets"][0][0] = 1
        self.plan["rooms"].append("a")
        issues = self.audit()[1]
        self.assertTrue(any("moved off" in text for text in issues))
        self.assertTrue(any("also belongs" in text for text in issues))
