"""Every land, water and plant line of the hand layers has one receipt, read from the finished room facts (bake/ways/land_receipts.py, FIX.1299).

    python3 -m unittest tests.test_land_receipts
"""
import os
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.inputs import hand_receipts as hr
from bake.shared import keys
from bake.shared.store import Store
from bake.ways import land_receipts as lr

HAND = "layout_hand.json"


def told(field, value, look=None, watery=True, served=True):
    layers = {HAND: {"rooms": {"mume:a": {field: value}}}}
    rooms = {"mume:a": ("mume:a", {"id": "1", "look": look or {}, "watery": watery})} if served else {}
    rows = hr.receipts(lr.note_lines(hr.new_book(), layers, rooms))
    assert len(rows) == 1, rows
    assert (rows[0]["file"], rows[0]["row"], rows[0]["field"]) == (HAND, "mume:a", field)
    return rows[0]["verdict"], rows[0]["why"]


class Land(unittest.TestCase):

    def test_a_line_the_room_holds_is_taken_and_another_value_is_moved(self):
        for field in lr.FIELDS:
            self.assertEqual(told(field, 0.8, {field: 0.8})[0], "taken", field)
            for look in ({field: 0.9}, {}):
                self.assertEqual(told(field, 0.8, look)[0], "moved", (field, look))

    def test_a_room_the_map_has_not_waits(self):
        for field in lr.FIELDS:
            self.assertEqual(told(field, 0.8, served=False)[0], "waiting", field)

    def test_a_pace_is_taken_only_by_water_and_within_its_limits(self):
        for pace, watery, verdict in ((1.5, True, "taken"), (1.5, False, "moved"), (9.0, True, "moved"), (None, True, "moved")):
            value = {"pace": pace}
            self.assertEqual(told("water_pace", value, {"water_pace": value}, watery)[0], verdict, (pace, watery))

    def test_a_scale_its_reader_cannot_take_is_moved(self):
        for field, value in (("scale", 0.0), ("scale", 1.5), ("relief_scale", 0.1), ("relief_scale", 1.5)):
            self.assertEqual(told(field, value, {field: value})[0], "moved", (field, value))

    def test_the_lines_are_answered_from_the_stores_records_under_either_room_key(self):
        layers = {HAND: {"rooms": {keys.unserved_key("2"): {"snow": 0.5}}}}
        with tempfile.TemporaryDirectory() as folder:
            store = Store(os.path.join(folder, "pieces.sqlite"))
            self.addCleanup(store.close)
            with store.tx() as tx:
                tx.put(lr.ROOM_FACT, "mume:b", {"id": "2", "look": {"snow": 0.5}}, "test")
            with mock.patch.object(hr, "room_layers", return_value=layers):
                book = lr.carry(store.reader(), hr.new_book())
        self.assertEqual([(r["field"], r["verdict"]) for r in hr.receipts(book)], [("snow", "taken")])


if __name__ == "__main__":
    unittest.main()
