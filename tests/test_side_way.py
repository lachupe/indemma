"""Which way the face of a closed side goes (FIX.1940, bake/side_plan/side_facts.py): the sides reading's sense for that side decides
where it has one, for a reading's row and for a hand line that states no way; the word rule only where it has none or two that
disagree. A sides reading of an older text says nothing. Rules over made rooms.

    python3 -m unittest tests.test_side_way
"""
import gzip
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.inputs import pandora_survey, reading_store, room_reading  # noqa: E402
from bake.shared import keys as room_keys  # noqa: E402
from bake.side_plan import side_facts as sf  # noqa: E402

FLUME = "The flume through which the water flows here is cut deep into the mountains, cutting off passage to the south."
CUT_OFF = "cutting off passage to the south"
NAMED = "A cliff stands to the south."


def row(sense, where="here"):
    return {"side": "south", "kind": "cliff", "sense": sense, "where": where}


def south(desc, quote, sides=(), hand=None, read_of="now", line=None):
    rooms = {1: {"name": "River", "desc": desc, "terrain": "FIELD", "exs": {}, "xf": {}}}
    readings = {1: {"features": [["blocked", "south", "cliff", "stated", quote]]}}
    with tempfile.TemporaryDirectory() as folder:
        statements = os.path.join(folder, "heights_hand.json")
        hand_path = os.path.join(folder, "readings.json")
        os.makedirs(os.path.join(folder, "readings", "sides"))
        with gzip.open(os.path.join(folder, "readings", "sides", "made.jsonl.gz"), "wt") as handle:
            handle.write(json.dumps({"key": "mume:1", "text_hash": read_of, "sides": list(sides)}) + "\n")
        with open(statements, "w") as handle:
            json.dump({"statements": []}, handle)
        if line:
            with open(os.path.join(folder, "sides_hand.json"), "w") as handle:
                json.dump({"lines": {"made": line}}, handle)
        if hand:
            with open(hand_path, "w") as handle:
                json.dump({"rooms": {"mume:1": {"side_kinds": {"south": {"kind": "cliff", "evidence": '"%s"' % hand}}}}}, handle)
        with mock.patch.object(pandora_survey, "load_mmapper", return_value=rooms), \
                mock.patch.object(room_keys, "overlay_keys", return_value={1: "mume:1"}), \
                mock.patch.object(reading_store, "load_readings", return_value=readings), \
                mock.patch.object(room_reading, "load", return_value=rooms), \
                mock.patch.object(room_reading, "text_hash", return_value="now"):
            facts, _ = sf.facts_for_map("map", os.path.join(folder, "readings"), hand_path, statements)
    return facts.get("1", {}).get("s")


class SideWay(unittest.TestCase):
    def test_the_sides_reading_decides_over_the_words(self):
        self.assertEqual(south(FLUME, CUT_OFF, [row("up")])["way"], "up")
        self.assertEqual(south(NAMED, "A cliff stands to the south", [row("down")])["way"], "down")

    def test_the_sides_reading_gives_a_way_the_words_leave_out(self):
        self.assertEqual(south(NAMED, "A cliff stands to the south", [row("up", "next")])["way"], "up")

    def test_without_a_sense_the_words_decide(self):
        self.assertEqual(south(FLUME, CUT_OFF)["way"], "down")
        self.assertEqual(south(FLUME, CUT_OFF, [row(None)])["way"], "down")
        self.assertEqual(south(FLUME, CUT_OFF, [row("level")])["way"], "down")

    def test_two_senses_that_disagree_leave_the_words(self):
        self.assertEqual(south(FLUME, CUT_OFF, [row("up"), row("down")])["way"], "down")

    def test_a_far_thing_says_nothing_about_this_side(self):
        self.assertEqual(south(FLUME, CUT_OFF, [row("up", "far")])["way"], "down")

    def test_a_hand_slope_takes_the_words_cliff_off_its_side_and_no_hand_cliff(self):
        slope = {"kind": "slope", "sides": ["1 south"], "origin": "hand", "evidence": "made"}
        self.assertIsNone(south(FLUME, CUT_OFF, line=slope))
        self.assertIsNotNone(south(FLUME, CUT_OFF, line=dict(slope, sides=["1 north"])))
        self.assertEqual(south(FLUME, CUT_OFF, hand=CUT_OFF, line=slope)["source"], "hand")

    def test_a_hand_line_keeps_its_side_and_takes_the_way_the_reader_says(self):
        fact = south(FLUME, CUT_OFF, [row("up")], hand=CUT_OFF)
        self.assertEqual((fact["source"], fact["way"]), ("hand", "up"))
        fact = south(FLUME, CUT_OFF, hand=CUT_OFF)
        self.assertEqual((fact["source"], fact["way"]), ("hand", "down"))

    def test_a_sentence_that_ends_on_every_side_but_this_one_says_nothing_of_it(self):
        words = "The land descends sharply in all directions but south."
        self.assertIsNone(sf.way_of(words, "", None, None, "south"))
        self.assertEqual(sf.way_of(words, "", None, None, "east"), "down")

    def test_a_sentence_that_goes_on_about_the_side_it_excepts_is_read(self):
        words = "There is easy access in all directions but the south, where the valley wall is too dangerous."
        self.assertEqual(sf.way_of(words, "", None, None, "south"), "up")

    def test_a_reading_of_an_older_text_says_nothing(self):
        self.assertEqual(south(FLUME, CUT_OFF, [row("up")], read_of="before")["way"], "down")


if __name__ == "__main__":
    unittest.main()
