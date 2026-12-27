# tier: fast
"""Which way a wall of the feature catalogue goes (FIX.2039, tools/feature_catalogue.py): the sides reading's sense for that side
decides whatever offers the wall (a hand line, a climbed exit, a reading's row), and where it has none the words are read by the one
word rule of bake/side_plan/side_facts.py. Rules over made rooms.

    python3 -m unittest tests.test_feature_way
"""
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
import feature_catalogue as fc  # noqa: E402

from bake.facts import terrain_facts as tf  # noqa: E402
from bake.inputs import pandora_survey  # noqa: E402
from bake.shared import keys as room_keys  # noqa: E402
from bake.side_plan import side_facts as sf  # noqa: E402

FLUME = "The flume through which the water flows here is cut deep into the mountains, cutting off passage to the south."
CUT_OFF = "cutting off passage to the south"
HUGGING = "Hugging a steep cliff-face to the south, the brook makes its way along the bottom of a long valley."
WALLED = "A rock wall to the south bars the way."
EDGED = "The plain stops at jagged edges to the south."
DROP_OFF = "A steep drop off from the high ground allows movement only to the south."
TWO_SIDES = "To the south the hills become sharp and impassable, and to the west they drop off in ragged cliffs."
MOORS = "Land lies between the river and the cliff that marks the western edge of the high moors to the south."


ROUND = "In all directions save to the %s the ground slopes downwards."


def row(sense, where="here"):
    return {"side": "south", "kind": "sheer_cliff", "sense": sense, "where": where, "basis": "stated", "quote": "to the south"}


def walls(desc, sense=None, hand=None, climb=False, quote=None, kind="cliff", kind_of="sheer_cliff", passage=None, here=False):
    exs, flags = ({"s": [2]}, {"s": {"CLIMB"}}) if climb else ({}, {})
    room = {"name": "River", "desc": desc, "terrain": "FIELD", "area": "Here", "x": 0, "y": 0, "z": 0, "exs": exs, "xf": flags}
    rooms = {1: room, 2: dict(room, desc="", exs={}, xf={}, y=-1)}
    readings = {1: {"features": [["blocked", "south", kind, "stated", quote]]}} if quote else {}
    said = dict(row(sense, "here" if here else "next"), kind=kind_of, way=passage)
    sides = {1: {"sides": [said]}} if sense else {}
    with tempfile.TemporaryDirectory() as folder:
        hand_path = os.path.join(folder, "readings.json")
        if hand:
            with open(hand_path, "w") as handle:
                json.dump({"rooms": {"mume:1": {"side_kinds": {"south": {"kind": "cliff", "evidence": '"%s"' % hand}}}}}, handle)
        with mock.patch.object(pandora_survey, "load_mmapper", return_value=rooms), \
                mock.patch.object(room_keys, "overlay_keys", return_value={1: "mume:1", 2: "mume:2"}), \
                mock.patch.object(tf, "load_readings", return_value=readings), \
                mock.patch.object(fc, "load_door_flags", return_value={}), \
                mock.patch.object(fc, "load_sides", return_value=sides):
            out = fc.build("map", folder, hand_path, os.path.join(folder, "features_hand.json"), props={})[0]
    return {(e["kind"], e["source"]): e.get("way") for e in (out.get("mume:1") or {}).get("features", []) if e["side"] == "south"}


class FeatureWay(unittest.TestCase):
    def test_the_sides_reading_decides_a_readings_wall(self):
        self.assertEqual(walls(FLUME, "up", quote=CUT_OFF)[("cliff", "reading")], "up")

    def test_the_sides_reading_decides_a_hand_wall(self):
        self.assertEqual(walls(FLUME, "up", hand=CUT_OFF)[("cliff", "hand")], "up")

    def test_the_sides_reading_decides_a_climbed_wall_between_level_rooms(self):
        self.assertEqual(walls(HUGGING, "up", climb=True)[("cliff", "exit")], "up")

    def test_the_sides_reading_decides_over_the_room_at_the_bottom(self):
        self.assertEqual(walls(HUGGING, "down", quote="a steep cliff-face to the south")[("cliff", "reading")], "down")

    def test_without_a_sense_the_side_facts_word_rule_reads_the_words(self):
        for desc, quote in ((FLUME, CUT_OFF), (WALLED, "A rock wall to the south bars the way"), (EDGED, "jagged edges to the south")):
            self.assertEqual(walls(desc, quote=quote)[("cliff", "reading")], sf.way_of(sf.sentence_of(desc, quote), quote, None, None))

    def test_a_named_drop_outranks_a_height_word_beside_it(self):
        self.assertEqual(walls(DROP_OFF, quote="drop off from the high ground")[("cliff", "reading")], "down")

    def test_a_drop_said_of_another_side_says_nothing_about_this_one(self):
        self.assertEqual(walls(TWO_SIDES, quote="the hills become sharp and impassable")[("cliff", "reading")], "up")
        self.assertEqual(walls(MOORS, quote="the cliff that marks")[("cliff", "reading")], "up")

    def test_a_steep_slope_that_blocks_is_a_wall_and_a_walked_one_is_not(self):
        self.assertEqual(walls(WALLED, "up", kind_of="steep_slope", passage="blocked", here=True)[("cliff", "sides")], "up")
        self.assertNotIn(("cliff", "sides"), walls(WALLED, "up", kind_of="steep_slope", passage="climbs", here=True))

    def test_all_directions_save_one_speaks_of_the_sides_it_leaves_unnamed(self):
        self.assertEqual(walls(ROUND % "north", climb=True)[("cliff", "exit")], "down")
        self.assertIsNone(walls("To the north the ground slopes downwards.", climb=True)[("cliff", "exit")])


if __name__ == "__main__":
    unittest.main()
