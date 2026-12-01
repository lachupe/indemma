"""FIX.736: who owns a room's hand `house_model`. The waves' own model follows its building's row and gives way to a hand's
choice; a model a person chose (a place_by_hand spec's, listed in its applied file) is never written over by the waves."""
from __future__ import annotations

import copy
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import house_spaces  # noqa: E402
import place_by_hand as hand  # noqa: E402

OLD = "res://assets/props/meshy-houses/Timbered_House.glb"
NEW = "res://assets/props/meshy-houses/Ruined_Stone_Cottage.glb"
MINE = "res://assets/town/meshy-mannish/Stonewatch_Tower.glb"
OURS = {OLD, NEW}


class Owner(unittest.TestCase):
    def setUp(self):
        self.applied = tempfile.TemporaryDirectory()
        self.saved = hand.APPLIED
        hand.APPLIED = self.applied.name
        with open(os.path.join(self.applied.name, "a-spec.json"), "w") as handle:
            json.dump(["name", "rooms", "rooms map:2 house_model", "rooms map:3 materials"], handle)

    def tearDown(self):
        hand.APPLIED = self.saved
        self.applied.cleanup()

    def test_a_spec_listing_marks_a_hand_model(self):
        self.assertEqual(house_spaces.hand_models(), {"2"})

    def test_the_rule(self):
        self.assertTrue(house_spaces.wave_written("1", OLD, {"2"}, OURS))
        self.assertFalse(house_spaces.wave_written("2", OLD, {"2"}, OURS), "a spec chose it")
        self.assertFalse(house_spaces.wave_written("1", MINE, set(), OURS), "no wave writes this model")
        self.assertFalse(house_spaces.wave_written("1", None, set(), OURS))

    def test_a_wave_model_follows_its_row_and_a_hand_model_stays(self):
        layer = {"rooms": {"k1": {"house_model": OLD}, "k2": {"house_model": OLD}, "k3": {"house_model": MINE}, "k4": {"position": {}}}}
        rows = [{"rooms": ["1", "2", "3", "4"], "model": NEW}]
        key_of = {"1": "k1", "2": "k2", "3": "k3", "4": "k4"}
        self.assertEqual(house_spaces.place_in_place(layer, rows, key_of, {"2"}, OURS), 2)
        self.assertEqual(layer["rooms"]["k1"]["house_model"], NEW)
        self.assertEqual(layer["rooms"]["k2"]["house_model"], OLD)
        self.assertEqual(layer["rooms"]["k3"]["house_model"], MINE)
        self.assertEqual(layer["rooms"]["k4"]["house_model"], NEW)
        again = copy.deepcopy(layer)
        self.assertEqual(house_spaces.place_in_place(again, rows, key_of, {"2"}, OURS), 0)
        self.assertEqual(again, layer)

    def test_a_spec_takes_the_place_of_a_wave_model_only(self):
        old = os.path.join(ROOT, house_spaces.wave_models().pop().replace("res://", ""))
        held = "res://" + os.path.relpath(old, ROOT)
        self.assertTrue(hand.waves_model("house_model", "1", held))
        self.assertFalse(hand.waves_model("house_model", "2", held), "a person's model")
        self.assertFalse(hand.waves_model("house_model", "1", MINE))
        self.assertFalse(hand.waves_model("materials", "1", held))
        self.assertFalse(hand.waves_model("house_model", "1", None))


if __name__ == "__main__":
    unittest.main()
