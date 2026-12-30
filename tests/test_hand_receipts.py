"""A hand row's receipt (FIX.832, bake/inputs/hand_receipts.py): one answer a row and field, never absent, each with its why.

Rules, not map state: note() refuses an unknown verdict and a why-less one, a later note replaces an earlier; story_clues() gives every
`elevation` line an outcome; elevation_receipts() takes a line its pairs hold and moves one they do not; set_in_receipts() answers every
`set_in` statement, the one with no room across included (before, such a statement left no row at all: HS.38, HS.118, HS.604).
"""
import json
import os
import tempfile
import unittest

from bake.side_plan import side_hand
from bake.inputs import hand_receipts as hr
from bake.land.story import story_clues


class Note(unittest.TestCase):

    def test_verdicts_and_whys(self):
        book = hr.new_book()
        hr.note(book, "f", "r", "elevation", "taken")
        with self.assertRaises(ValueError):
            hr.note(book, "f", "r", "elevation", "ignored")
        with self.assertRaises(ValueError):
            hr.note(book, "f", "r", "elevation", "moved")
        hr.note(book, "f", "r", "elevation", "moved", "by 0.3")
        self.assertEqual(hr.receipts(book), [{"file": "f", "row": "r", "field": "elevation", "verdict": "moved", "why": "by 0.3"}])
        self.assertEqual(hr.counts(book), {"elevation": {"moved": 1}})

    def test_written_file(self):
        book = hr.new_book()
        hr.note(book, "f", "r", "set_in", "waiting", "the side facts")
        with tempfile.TemporaryDirectory() as folder:
            with open(hr.write(folder, book), encoding="utf-8") as handle:
                data = json.load(handle)
        self.assertEqual(data["counts"], {"set_in": {"waiting": 1}})
        self.assertEqual(data["receipts"][0]["why"], "the side facts")


class Elevation(unittest.TestCase):

    LINKS = [{"upper": "1", "lower": "2"}]

    def outcomes(self, entries, land=("1", "2")):
        out = []
        story_clues(entries, {"k1": "1", "k2": "2", "k9": "9"}, set(land), self.LINKS, out)
        return {o["key"]: o for o in out}

    def test_every_line_has_an_outcome(self):
        got = self.outcomes([("f", "k1", 2.0), ("f", "k2", 1.0), ("f", "k9", 1.0), ("f", "kx", 1.0), ("f", "k2", 0.0)])
        self.assertEqual(len(got), 4)          # k2 twice: the later line is the room's
        self.assertEqual(got["k1"]["outcome"], "clue")
        self.assertEqual(got["k1"]["pairs"], [("1", "2", 2.0)])
        self.assertEqual(got["k9"]["outcome"], "waiting")
        self.assertEqual(got["kx"]["outcome"], "waiting")
        self.assertEqual(got["k2"]["outcome"], "taken")

    def test_unpaired_is_moved(self):
        got = self.outcomes([("f", "k2", 1.5)])             # 2 has no way down to a room on the land
        self.assertEqual(got["k2"]["outcome"], "moved")
        self.assertIn("no way down", got["k2"]["why"])

    def test_a_held_clue_is_taken_a_short_one_moved(self):
        entries = list(self.outcomes([("f", "k1", 2.0)]).values())
        book = hr.new_book()
        hr.elevation_receipts(book, entries, {"1": 12.0, "2": 10.0})
        self.assertEqual(hr.receipts(book)[0]["verdict"], "taken")
        hr.elevation_receipts(book, entries, {"1": 11.0, "2": 10.0})
        receipt = hr.receipts(book)[0]
        self.assertEqual(receipt["verdict"], "moved")
        self.assertIn("asks 2.00", receipt["why"])


class SetIn(unittest.TestCase):

    RAW = [{"id": "HS.1", "kind": "set_in"}, {"id": "HS.2", "kind": "set_in"}, {"id": "HS.3", "kind": "set_in"},
           {"id": "HS.4", "kind": "set_in"}, {"id": "HS.5", "kind": "above"}]

    def test_every_statement_is_answered(self):
        results = [{"id": "HS.1", "kind": "above", "set_in": "north", "rooms": ["5", "6"], "held": True},
                   {"id": "HS.2", "kind": "above", "set_in": "east", "rooms": ["7", "6"], "held": False, "got": 1.0, "by_at_least": 3.0, "why": "rounds"},
                   {"id": "HS.3", "kind": "set_in", "held": False, "why": "no reason"},
                   {"id": "HS.5", "kind": "above", "rooms": ["1", "2"], "held": True}]
        book = hr.new_book()
        hr.set_in_receipts(book, "heights_hand.json", self.RAW, results)
        got = {r["row"]: r for r in hr.receipts(book)}
        self.assertEqual(sorted(got), ["HS.1", "HS.2", "HS.3", "HS.4"])
        self.assertEqual(got["HS.1"]["verdict"], "taken")
        self.assertEqual(got["HS.2"]["verdict"], "moved")
        self.assertEqual((got["HS.3"]["verdict"], got["HS.3"]["why"]), ("waiting", "refused: no reason"))
        self.assertEqual(got["HS.4"]["verdict"], "waiting")
        self.assertIn("side facts", got["HS.4"]["why"])


class Dry(unittest.TestCase):

    def setUp(self):
        self.ids = {"k1": "1", "k2": "2", "k3": "3", "k4": "4"}
        self.rooms = {"1": {"terrain": "FIELD", "dry_ground": "land"}, "2": {"terrain": "SHALLOW"}, "3": {"terrain": "WATER"},
                      "4": {"terrain": "FIELD", "dry_ground": "land"}}

    def answered(self, layers):
        book = hr.new_book()
        hr.dry_receipts(book, hr.dry_lines(layers, self.ids), self.rooms)
        return {(r["file"], r["row"]): r for r in hr.receipts(book)}

    def test_every_dry_line_is_answered(self):
        got = self.answered({"readings_water.json": {"rooms": {
            "k1": {"water_dry": {"ground": "land"}}, "k2": {"water_dry": {"ground": "land"}}, "k3": {"water_pace": {"pace": 1.0}},
            "k4": {"water_dry": {"ground": "bed"}}, "k9": {"water_dry": {"ground": "land"}}}}})
        self.assertEqual({row: r["verdict"] for (_file, row), r in got.items()}, {"k1": "taken", "k2": "moved", "k4": "moved", "k9": "waiting"})
        self.assertIn("SHALLOW", got["readings_water.json", "k2"]["why"])
        self.assertIn("laid as land", got["readings_water.json", "k4"]["why"])

    def test_a_hand_line_that_takes_a_reading_back(self):
        got = self.answered({"layout_hand.json": {"rooms": {"k2": {"water_dry": {"ground": "water"}}, "k1": {"water_dry": {"ground": "water"}}}}})
        self.assertEqual(got["layout_hand.json", "k2"]["verdict"], "taken")
        self.assertEqual(got["layout_hand.json", "k1"]["verdict"], "moved")

    def test_a_hand_line_that_floods_a_room_of_land(self):
        self.rooms.update({"5": {"terrain": "WATER", "dry_ground": "water"}, "6": {"terrain": "FIELD"}})
        self.ids.update({"k5": "5", "k6": "6"})
        got = self.answered({"layout_hand.json": {"rooms": {"k5": {"water_dry": {"ground": "water"}}, "k6": {"water_dry": {"ground": "water"}}}}})
        self.assertEqual((got["layout_hand.json", "k5"]["verdict"], got["layout_hand.json", "k6"]["verdict"]), ("taken", "moved"))
        self.assertIn("its own land", got["layout_hand.json", "k6"]["why"])

    def test_the_water_readings_are_asked(self):
        with tempfile.TemporaryDirectory() as folder:
            with open(os.path.join(folder, "readings_water.json"), "w", encoding="utf-8") as handle:
                json.dump({"rooms": {"k1": {"water_dry": {"ground": "land"}}}}, handle)
            self.assertEqual(hr.dry_lines(hr.room_layers(folder), self.ids), [("readings_water.json", "k1", "land", "1")])


class FaceLine(unittest.TestCase):
    """FIX.798 call C's face lines answered through note(): taken or moved where a room stands across, waiting where the land beyond
    carries the step or the line is refused."""

    ROOMS = {"1": {"x": 0, "y": 0, "z": 0, "exits": []}, "2": {"x": 0, "y": 1, "z": 0, "exits": []}}

    def test_every_side_is_answered(self):
        lines = [("1", "north", "up", 6.0, "wall"), ("1", "south", "up", 6.0, "wall")]
        book = hr.new_book()
        side_hand.face_line_receipts(book, "sides_hand.json", lines, [("bad", "no way (up or down)")], self.ROOMS, {"1": 0.0, "2": 6.0})
        got = {r["row"]: r for r in hr.receipts(book)}
        self.assertEqual(got["wall 1 north"]["verdict"], "taken")
        self.assertEqual(got["wall 1 south"]["verdict"], "waiting", "no room across: the land beyond")
        self.assertEqual((got["bad"]["verdict"], got["bad"]["why"]), ("waiting", "refused: no way (up or down)"))
        book = hr.new_book()
        side_hand.face_line_receipts(book, "sides_hand.json", lines[:1], [], self.ROOMS, {"1": 0.0, "2": 4.0})
        receipt = hr.receipts(book)[0]
        self.assertEqual(receipt["verdict"], "moved")
        self.assertIn("asks 6.00", receipt["why"])


if __name__ == "__main__":
    unittest.main()
