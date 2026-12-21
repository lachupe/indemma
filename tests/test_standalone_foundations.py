"""One level for an ordinary house, its entrance and the terrain supporting it."""
import unittest
from unittest.mock import patch

import numpy as np

from bake.inputs import miniature_levels
from bake.room_rules.side_records import door_models
from bake.planes import house_footprint, planes_faces, room_planes


def fixture():
    return {
        "houses": [{"rooms": ["1"], "model": "shed", "front": {"room": "1", "dir": "west", "to": "2"}}],
        "foundation_models": ["shed"],
        "house_sizes": {"shed": (4, 3, 4)},
        "map": {"1": {"terrain": "INDOORS", "exits": [("west", ["2"], ["DOOR"])]},
                "2": {"terrain": "FIELD", "exits": [("east", ["1"], ["DOOR"])]}},
        "specs": [{"id": "1", "rect": (-.125, -.125, .25, .25)},
                  {"id": "2", "rect": (-.375, -.125, .25, .25)}],
        "levels": {"rooms": {i: {"space": "v", "lift": 0} for i in ("1", "2", "3")},
                   "spaces": {"v": {"by": "cells"}}},
    }


class Foundations(unittest.TestCase):
    def setUp(self):
        self.inputs = fixture()
        self.plates = {i: {"kind": "built", "terrace": "1"} for i in ("1", "2")}
        self.plates["1"]["step"] = -1
        self.heights = {"1": {"floor": 10.0}}
        self.fine = np.full((8, 8), 9.0)
        self.keep = np.zeros_like(self.fine, dtype=bool)

    def solution(self, hold=()):
        rooms = {r["id"]: dict(self.inputs["map"][r["id"]], rect=r["rect"]) for r in self.inputs["specs"]}
        return house_footprint.door_levels(self.inputs, self.plates, hold, rooms, planes_faces.shared_side,
                                           room_planes.way_in_door)

    def doors(self, hold=()):
        return self.solution(hold)[1]

    def test_house_inside_a_sloping_yard_uses_relief_at_the_opening(self):
        spec = self.inputs["levels"]
        spec["rooms"] = {"1": spec["rooms"]["1"]}
        spec["spaces"]["v"] = {"front": "2", "by": "room", "relief_at": (2, 0)}
        self.inputs["specs"][1]["rect"] = (-.625, -.5, 1, 1)
        self.plates["2"] = {"kind": "blob"}
        levels, thresholds = self.solution()
        self.assertEqual(thresholds, {})
        self.assertEqual(spec["spaces"]["v"]["relief_at"], (2, 0))
        floors, _, stands = miniature_levels.miniature_levels(levels, {"1": (7, 0, 0), "2": (9, .25, 0)})
        self.assertEqual(floors["1"], 9)
        self.assertEqual(stands["1"], 9)

    def fit(self):
        box = dict(west=0, east=0, south=0, north=0)
        return house_footprint.hold_foundations(self.inputs, self.plates, self.heights, box, self.fine, (self.keep,), 3.1)

    def test_standing_scene_supplies_footprint_and_its_own_door(self):
        from bake.planes.building_size import model_size
        from bake.room_rules import model_doors
        scene = "res://src/runtime/houses/sentry_box.tscn"
        self.assertEqual(model_size(scene), (16, 4.65, 16))
        self.assertTrue(door_models.masonry_foundation(scene))
        self.assertTrue(model_doors.own_leaf(scene, "front"))
        self.assertEqual(model_doors.opening(scene, "front")["width"], 1.6)
        self.assertFalse(model_doors.own_leaf(scene, "back"))
        self.assertIsNone(model_size("res://src/runtime/houses/unknown.tscn"))

    def test_roof_and_surface_share_the_model_rule(self):
        plan = {"rooms": ["1"], "front": []}
        for look in ("cabin", "farm", "barn", "tent", "tree", "smial", "elven_house", "ruined_house", ""):
            with self.subTest(look=look), patch.object(door_models, "model_looks", return_value={look}), \
                    patch.object(door_models, "building_model", return_value="example"):
                record = door_models.house_record(None, plan)
                self.assertEqual(record.get("masonry_foundation", False), look in {"cabin", "farm", "barn"})
                self.assertEqual(door_models.masonry_foundation("example"), record.get("masonry_foundation", False))

    def test_special_models_keep_their_own_ground_and_door(self):
        self.inputs["foundation_models"] = []
        self.assertFalse(self.doors())
        self.assertEqual(self.fit()["plots"], 0)
        self.assertTrue(np.all(self.fine == 9))

    def test_only_house_moves_to_its_trail(self):
        planes = {"1": (9, 0, 0), "2": (10, 0, 0), "3": (11, 0, 0)}
        floors, levels, stands = miniature_levels.miniature_levels(
            self.inputs["levels"], planes, steps={"1": -1, "3": 1}, thresholds=self.doors())
        self.assertEqual(levels, {"v": 10})
        self.assertEqual(floors, {"1": 10, "2": 10, "3": 11})
        self.assertEqual(stands, floors)

    def test_no_regrading_a_hold_climb_second_exit_or_reverse_special(self):
        self.assertFalse(self.doors({"1"}))
        for rid, flag in (("1", "CLIMB"), ("2", "SPECIAL"), ("1", "NO_EXIT")):
            self.inputs = fixture()
            self.inputs["map"][rid]["exits"][0][2].append(flag)
            self.assertFalse(self.doors())
        self.inputs = fixture()
        self.inputs["map"]["1"]["exits"].append(("down", ["3"], []))
        self.assertFalse(self.doors())

    def test_border_samples_support_floor_while_protected_points_stay_put(self):
        self.keep[2, 3] = True
        self.fine[2, 3] = 15
        self.fine[4, 5] = 11
        report = self.fit()
        self.assertEqual(report["changed"], 15)
        self.assertEqual(self.fine[2, 3], 15)
        self.assertEqual(self.fine[4, 5], 10)
        self.assertEqual(self.fine[6, 4], 9)
        self.assertEqual(self.fit()["changed"], 0)

    def test_two_different_floors_cannot_claim_the_same_soil(self):
        self.inputs["map"]["2"]["terrain"] = "INDOORS"
        self.inputs["houses"].append({"rooms": ["2"], "model": "shed"})
        self.heights["2"] = {"floor": 8.0}
        self.assertGreater(self.fit()["conflicts"], 0)
        self.assertEqual(self.fine[3, 2], 9)
        self.assertEqual(self.fine[3, 4], 10)
        self.assertEqual(self.fine[3, 1], 8)

    def test_no_partial_plate_on_steep_ground_or_under_lifted_house(self):
        self.fine[2, 2] = 4
        self.assertEqual(self.fit()["steep"], ["1"])
        self.assertEqual(self.fine[4, 4], 9)
        self.inputs["lifted"] = ["1"]
        self.assertFalse(self.doors())
        self.assertEqual(self.fit()["plots"], 0)

    def test_multi_room_house_bed_covers_every_member(self):
        single = self.fit()
        self.assertEqual(single["plots"], 1)
        single_mask = self.fine == 10
        self.fine[:] = 9.0
        self.inputs["houses"][0]["rooms"] = ["1", "2"]
        self.inputs["map"]["2"]["terrain"] = "INDOORS"
        self.heights["2"] = {"floor": 10.0}
        multi = self.fit()
        self.assertEqual(multi["plots"], 1)
        multi_mask = self.fine == 10
        self.assertTrue(np.any(multi_mask[:, 1]), "the bed reaches the second room")
        self.assertFalse(np.any(single_mask[:, 1]), "the single-room bed stays in its own room")
        self.assertTrue(np.any(multi_mask[:, 4]), "the bed still reaches the first room")
