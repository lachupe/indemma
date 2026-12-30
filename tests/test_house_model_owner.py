"""FIX.797 H1, FIX.850 (ADR 0232, ADR 0416): who owns a building's model line and its in-place flag. The hand layer holds the user's choices only (place_by_hand.who_chose(), the closed
list; write_layer() refuses the rest); a model a rule chose lives in the house census (tools/house_waves.py write_census(), the one writer), under
the hand layer, so a hand's model wins and pictures do not move when a rule's line moves down. FIX.736's wave_written() is gone with the class."""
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
import house_waves  # noqa: E402
import place_by_hand as hand  # noqa: E402

OLD = "res://assets/props/meshy-houses/Timbered_House.glb"
NEW = "res://assets/props/meshy-houses/Ruined_Stone_Cottage.glb"
MINE = "res://assets/town/meshy-mannish/Stonewatch_Tower.glb"
STEP2 = "FIX.797 step 2: the census's model (tools/house_waves.py type_of, FEAT.271 houses by rule), kept: the one chooser picks X here"
USER = "MAPEDIT.878 (the user, 2026-11-16: \"again, house 1n sealed with walls, though its a model\"): the Bakery is a hobbit house"


class WhoChose(unittest.TestCase):
    def test_the_closed_list(self):
        self.assertEqual(hand.who_chose({"house_model": MINE, "note": USER}), "MAPEDIT.878")
        self.assertEqual(hand.who_chose({"model": MINE, "evidence": "FIX.160 (the user, 2026-10-10): the catacomb"}), "FIX.160")
        self.assertEqual(hand.who_chose({"model": MINE, "evidence": "the Prancing Pony (the user, 2026-10-08: \"something nice\")"}), "the user")
        self.assertEqual(hand.who_chose({"model": MINE, "by": "hand"}), "hand")
        self.assertIsNone(hand.who_chose({"model": MINE, "evidence": "a model"}), "any text is no answer")
        self.assertIsNone(hand.who_chose({"model": MINE, "by": "a worker"}))

    def test_a_rules_words_are_no_choice_whatever_else_they_say(self):
        self.assertIsNone(hand.who_chose({"house_model": OLD, "note": STEP2}))
        self.assertIsNone(hand.who_chose({"model": OLD, "evidence": "FEAT.271 wave 2, by rule (tools/house_waves.py): 580 is a Barn"}))
        self.assertIsNone(hand.who_chose({"model": OLD, "evidence": "FEAT.271 pilot (the user, 2026-11-23, approving the plan): a hut"}))

    def test_a_space_drawn_as_a_building_names_no_model(self):
        self.assertFalse(hand.names_a_model({"house_model": True, "evidence": "FEAT.271 wave 1, by rule"}))
        self.assertTrue(hand.names_a_model({"portals": {"k north": {"model": MINE}}}))
        self.assertTrue(hand.names_a_model({"house_model": MINE}))

    def test_write_layer_refuses_a_rules_model(self):
        with tempfile.TemporaryDirectory() as folder:
            saved = hand.LAYER
            hand.LAYER = os.path.join(folder, "layout_hand.json")
            try:
                with open(hand.LAYER, "w") as handle:
                    handle.write("{}\n")
                with self.assertRaises(SystemExit):
                    hand.write_layer({"rooms": {"k1": {"house_model": OLD, "note": STEP2}}, "spaces": {}})
                hand.write_layer({"rooms": {"k1": {"house_model": MINE, "note": USER}}, "spaces": {}})
                with open(hand.LAYER) as handle:
                    self.assertEqual(json.load(handle)["rooms"]["k1"]["house_model"], MINE)
            finally:
                hand.LAYER = saved


class Writers(unittest.TestCase):
    def test_a_wave_rooms_flag_goes_in_the_census_and_a_hand_model_stays(self):
        hand_rooms = {"k3": {"house_model": MINE, "note": USER}, "k4": {"position": {}}}
        census = {"rooms": {"k4": {"house_model": OLD, "note": STEP2}}, "spaces": {}}
        rows = [{"rooms": ["4", "1", "3"], "kind": "tower", "model": NEW}]
        key_of = {"1": "k1", "3": "k3", "4": "k4"}
        self.assertEqual(house_spaces.place_in_place(census, rows, key_of, hand_rooms), 2)
        flag = {"icon": "tower", "with": "k1"}
        self.assertEqual(census["rooms"]["k1"], {"house_in_place": flag})
        self.assertEqual(census["rooms"]["k4"], {"house_model": OLD, "note": STEP2, "house_in_place": flag})
        self.assertNotIn("k3", census["rooms"], "a person's model wins: no flag under it")
        self.assertEqual(hand_rooms, {"k3": {"house_model": MINE, "note": USER}, "k4": {"position": {}}}, "the hand layer is not written")
        again = copy.deepcopy(census)
        self.assertEqual(house_spaces.place_in_place(again, rows, key_of, hand_rooms), 0)
        self.assertEqual(again, census)

    def test_a_flag_names_what_the_building_is_and_which(self):
        self.assertEqual(house_spaces.in_place_flag({"rooms": ["12", "3"], "kind": "crypt"}, {"3": "k3", "12": "k12"}), {"icon": "chapel", "with": "k3"})
        self.assertEqual(house_spaces.in_place_flag({"rooms": ["3"], "kind": "farm"}, {"3": "k3"}), {"icon": "house", "with": "k3"})
        self.assertIsNone(house_spaces.in_place_flag({"rooms": ["3"], "kind": "farm"}, {}))

    def test_a_legend_homes_model_goes_in_the_census_never_the_hand_line(self):
        row = {"front": "7 north", "space": "space:home", "name": "A Home", "at": [1.0, 2.0], "size": [0.4, 0.5], "model": OLD, "rooms": ["7"]}
        layer = {"rooms": {}, "spaces": {"space:home": {"origin": "hand", "evidence": "MAPEDIT.281 (the user: \"legendhome\")"}}}
        census = {"rooms": {}, "spaces": {}}
        self.assertEqual(house_spaces.write_apart(row, layer, {"7": "k7"}, census), 1)
        self.assertNotIn("model", layer["spaces"]["space:home"])
        self.assertEqual(census["spaces"]["space:home"]["model"], OLD)
        self.assertEqual(house_spaces.write_apart(row, layer, {"7": "k7"}, census), 0, "a second run changes nothing")
        layer["spaces"]["space:home"]["model"] = MINE
        census = {"rooms": {}, "spaces": {}}
        house_spaces.write_apart(row, layer, {"7": "k7"}, census)
        self.assertEqual(layer["spaces"]["space:home"]["model"], MINE, "a hand's own model stays")
        self.assertEqual(census["spaces"], {}, "and takes no census line")


class CensusMove(unittest.TestCase):
    def layer(self):
        return {"rooms": {"k1": {"house_in_place": {"icon": "house", "with": "k1"}, "house_model": OLD, "note": STEP2},
                          "k2": {"house_model": MINE, "note": USER},
                          "k5": {"position": {"at": [1.0, 2.0], "evidence": "MAPEDIT.12 (the user: \"left\")"}, "house_in_place": {"icon": "hut", "with": "k5"}},
                          "mume:3790258": {"house_inside": True, "house_model": NEW, "note": "house_inside: FEAT.271 (the user: \"no stone enclosure\")"}},
                "spaces": {"space:wave": {"house_model": True, "model": OLD, "evidence": "FEAT.271 wave 1, by rule (tools/house_waves.py): a Barn"},
                           "space:same": {"house_model": True, "model": NEW, "evidence": "FEAT.271 wave 2, by rule (tools/house_waves.py): a shed"},
                           "space:home": {"house_apart": True, "model": OLD, "evidence": "MAPEDIT.281 (the user: \"legendhome\")"},
                           "space:mine": {"model": MINE, "evidence": "MAPEDIT.906 (the user: \"a better icon\")"}}}

    def test_a_moved_model_leaves_the_census_entry_its_in_place_flag(self):
        flag = {"icon": "hut", "with": "mume:99"}
        for name, note in (("a note of step 2", STEP2), ("no one's choice", "a rule")):
            with self.subTest(line=name):
                layer = {"rooms": {"mume:1": {"house_model": OLD, "note": note}}, "spaces": {}}
                census = {"rooms": {"mume:1": {"house_in_place": dict(flag)}}, "spaces": {}}
                house_waves.census_move(layer, census, {"spaces": {}})
                self.assertEqual(census["rooms"]["mume:1"]["house_model"], OLD)
                self.assertEqual(census["rooms"]["mume:1"].get("house_in_place"), flag)
        key = sorted(house_waves.CENSUS_TOO)[0]
        census = {"rooms": {key: {"house_in_place": dict(flag)}}, "spaces": {}}
        house_waves.census_move({"rooms": {key: {"house_model": MINE, "note": USER}}, "spaces": {}}, census, {"spaces": {}})
        self.assertEqual(census["rooms"][key].get("house_in_place"), flag)

    def test_the_rules_models_move_down_and_the_users_stay(self):
        layer, census = self.layer(), {"rooms": {}, "spaces": {}}
        spec = {"spaces": {"space:wave": {"model": OLD, "front": "x"}, "space:same": {"model": NEW}}}
        done = house_waves.census_move(layer, census, spec, drop={"space:same"}, apart={"space:home"})
        self.assertEqual(done["rooms"], ["k1", "k5", "mume:3790258"])
        self.assertEqual(sorted(done["spaces"]), ["space:home", "space:wave"])
        self.assertEqual(done["dropped"], ["space:same"])
        self.assertNotIn("k1", layer["rooms"], "the flag, the model and its note go: a rule's line, all of it")
        self.assertEqual(census["rooms"]["k1"]["house_model"], OLD)
        self.assertEqual(census["rooms"]["k1"]["house_in_place"], {"icon": "house", "with": "k1"})
        self.assertEqual(layer["rooms"]["k5"], {"position": {"at": [1.0, 2.0], "evidence": "MAPEDIT.12 (the user: \"left\")"}},
                         "field by field: a person's field stays on the hand line")
        self.assertEqual(census["rooms"]["k5"], {"house_in_place": {"icon": "hut", "with": "k5"}})
        self.assertEqual(hand.rule_fields(layer), [])
        self.assertEqual(layer["rooms"]["mume:3790258"], {"house_inside": True, "note": "house_inside: FEAT.271 (the user: \"no stone enclosure\")"},
                         "the user's house_inside words stay on a hand line with no model")
        self.assertEqual(census["rooms"]["mume:3790258"]["house_model"], NEW)
        self.assertEqual(layer["rooms"]["k2"]["house_model"], MINE)
        self.assertEqual(layer["spaces"]["space:mine"]["model"], MINE)
        self.assertEqual(census["spaces"]["space:wave"]["model"], OLD)
        self.assertEqual(census["spaces"]["space:home"]["model"], OLD)
        self.assertNotIn("space:same", census["spaces"], "a dropped line goes nowhere: the chooser picks the same")
        self.assertNotIn("model", layer["spaces"]["space:same"])
        self.assertEqual(spec, {"spaces": {"space:wave": {"front": "x"}, "space:same": {}}}, "the spec names no model an apply would put back")
        self.assertEqual(hand.unsaid_models(layer), [])
        again = copy.deepcopy((layer, census, spec))
        self.assertEqual(house_waves.census_move(layer, census, spec, drop={"space:same"}, apart={"space:home"}), {"rooms": [], "spaces": [], "dropped": []})
        self.assertEqual((layer, census, spec), again)

    def test_the_merged_lines_are_the_same_after_the_move(self):
        from bake.room_rules.room_facts import overlay
        groups = ("terrain", "regions", "areas", "rooms", "spaces")
        readings = {"rooms": {"k5": {"size": {"w": 0.5, "in": "local"}, "local": {"space": "space:a", "at": [0.0, 0.0, 0.0]}}, "k1": {"elevation": 2.0}}}

        def merged(*layers):
            data = {g: {} for g in groups}
            for one in layers:
                overlay.layer(data, copy.deepcopy(one), groups)
            return data
        flag = {"icon": "house", "with": "k1"}
        layer = {"rooms": {"k1": {"house_in_place": flag}, "k5": {"house_in_place": flag, "local": {"space": "space:a"}, "note": USER},
                           "k2": {"house_model": MINE, "note": USER}}, "spaces": {}}
        census = {"rooms": {"k1": {"house_model": NEW, "note": "census"}}, "spaces": {}}
        before = merged(readings, census, layer)
        house_waves.census_move(layer, census, {"spaces": {}})
        self.assertEqual(hand.rule_fields(layer), [])
        self.assertEqual(merged(readings, census, layer), before)

    def test_write_layer_refuses_a_rules_field(self):
        with tempfile.TemporaryDirectory() as folder:
            saved = hand.LAYER
            hand.LAYER = os.path.join(folder, "layout_hand.json")
            try:
                with open(hand.LAYER, "w") as handle:
                    handle.write("{}\n")
                with self.assertRaises(SystemExit):
                    hand.write_layer({"rooms": {"k1": {"position": {}, "house_in_place": {"icon": "house", "with": "k1"}}}, "spaces": {}})
            finally:
                hand.LAYER = saved

    def test_the_census_lies_under_the_hand(self):
        census = {"spaces": {"space:a": {"model": OLD, "evidence": "census"}}}
        merged = house_waves.merged_spaces({"space:a": {"model": MINE, "front": "k north"}, "space:b": {"front": "k south"}}, census)
        self.assertEqual(merged["space:a"]["model"], MINE)
        self.assertEqual(house_waves.merged_spaces({"space:a": {"front": "k north"}}, census)["space:a"]["model"], OLD)
        self.assertTrue(house_waves.names_a_model("space:a", house_waves.merged_spaces({"space:a": {"front": "k north"}}, census)))


if __name__ == "__main__":
    unittest.main()
