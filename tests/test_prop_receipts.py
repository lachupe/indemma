"""Every prop and place line of the hand layers has one receipt, read from the finished records (bake/props/prop_receipts.py, FIX.1300).

    python3 -m unittest tests.test_prop_receipts
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.inputs import hand_receipts as hr
from bake.props import prop_receipts as pr

HAND, READ = "layout_hand.json", "readings.json"
BAKED = {"baked_props": [{"prop": "statue"}, {"prop": "throne"}]}


def told(field, value, piece=BAKED, ends=None, over=None):
    layers = {READ: {"rooms": {"mume:a": {field: value}}}}
    if over is not None:
        layers[HAND] = {"rooms": {"mume:a": over}}
    rooms = {"mume:a": ("mume:a", {"id": "1"})}
    book = pr.note_lines(hr.new_book(), layers, rooms, {"mume:a": piece}, {"1": ends or {}})
    rows = [row for row in hr.receipts(book) if row["file"] == READ]
    assert len(rows) == 1, rows
    assert (rows[0]["row"], rows[0]["field"]) == ("mume:a", field)
    return rows[0]["verdict"], rows[0]["why"]


class Props(unittest.TestCase):

    def test_an_added_prop_is_shown_or_moved(self):
        self.assertEqual(told("add", ["bridge@north"])[0], "taken")
        self.assertEqual(told("add", ["bridge"], over={"suppress": ["bridge"]})[0], "moved")
        self.assertEqual(told("add", ["bridge"], over={"add": ["well"]})[0], "moved")

    def test_a_listing_is_shown(self):
        self.assertEqual(told("props", ["well", "well"])[0], "taken")
        self.assertEqual(told("baked_props", [{"prop": "well"}])[0], "taken")
        self.assertEqual(told("props", ["well"], over={"remove": ["list:well#0"]})[0], "moved")

    def test_a_removal_reaches_a_prop_or_is_moved(self):
        self.assertEqual(told("remove", ["baked:statue#0"])[0], "taken")
        self.assertEqual(told("remove", ["baked:statue#1"])[0], "moved")
        self.assertEqual(told("remove", ["baked:statue#0"], over={"fingerprints": {"baked:statue#0": "old"}})[0], "moved")

    def test_a_place_of_a_prop_and_of_a_way(self):
        at = {"at": [0.25, 0.0]}
        self.assertEqual(told("place", {"baked:statue#0": at})[0], "taken")
        self.assertEqual(told("place", {"baked:well#0": at})[0], "moved")
        self.assertEqual(told("place", {"exit:down": {"at": [0.25, 0.0], "facing": 85}}, ends={"down": {"at": [0.25, 0.0], "facing": 90.0}})[0],
                         "taken")
        self.assertEqual(told("place", {"exit:up": at}, ends={"up": {"at": [0.0, 0.0], "facing": 0.0}})[0], "moved")
        self.assertEqual(told("place", {"exit:up": at})[0], "moved")

    def test_what_no_record_holds_waits_and_names_its_reader(self):
        self.assertEqual(told("place", {"exit:west": {"at": [0.0, 0.0]}}), ("waiting", pr.LEVEL_EXIT))
        self.assertEqual(told("place", {"spot:player": {"at": [0.0, 0.0]}}), ("waiting", pr.PLAYER_SPOT))
        self.assertEqual(told("accents", ["flowers"]), ("waiting", pr.UNBAKED["accents"]))
        self.assertEqual(told("landmark", {"family": "tower"}), ("waiting", pr.UNBAKED["landmark"]))

    def test_a_room_the_map_does_not_have_waits(self):
        layers = {HAND: {"rooms": {"mume:a": {"add": ["well"]}}}}
        rows = hr.receipts(pr.note_lines(hr.new_book(), layers, {}, {}, {}))
        self.assertEqual([row["verdict"] for row in rows], ["waiting"])


if __name__ == "__main__":
    unittest.main()
