"""Every house line of the hand layers has one receipt, and a model the house stage cannot seat is moved (FIX.1295).

    python3 -m unittest tests.test_house_receipts
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.edges import house_receipts as hs
from bake.inputs import hand_receipts as hr
from bake.surface import house_pads

HAND = "layout_hand.json"
MODEL = "res://a.glb"


def told(field, value, room=None, surface=None, served=True):
    layers = {HAND: {"rooms": {"mume:a": {field: value}}}}
    rooms = {"mume:a": ("mume:a", dict({"id": "1"}, **(room or {})))} if served else {}
    rows = hr.receipts(hs.note_lines(hr.new_book(), layers, rooms, surface or {}))
    assert len(rows) == 1, rows
    assert (rows[0]["file"], rows[0]["row"], rows[0]["field"]) == (HAND, "mume:a", field)
    return rows[0]["verdict"], rows[0]["why"]


def seat(plates, size):
    rooms = {"1": {"rect": (3.5, 3.5, 1.0, 1.0), "cx": 4.0, "cy": 4.0, "exits": []}}
    return house_pads.lay(rooms, plates, [{"rooms": ["1"], "model": MODEL}], {"1"}, size_of=lambda _path: size)


class Seat(unittest.TestCase):

    def test_a_model_the_land_cannot_seat_is_moved_and_receipted(self):
        for plates, size in (({}, (4.0, 3.0, 4.0)), ({"1": {"kind": "blob", "f": 1.0, "reach": 8.0}}, None)):
            rows = seat(plates, size)
            self.assertFalse(rows[0]["laid"])
            self.assertIn(rows[0]["why"], rows[0]["moved"])
            verdict, why = told("house_model", MODEL, {"house_model": MODEL}, {"house_pads": {"list": rows}})
            self.assertEqual((verdict, why), ("moved", rows[0]["moved"]))

    def test_a_seated_model_and_a_terrace_are_not_moved(self):
        for kind in ("blob", "built"):
            rows = seat({"1": {"kind": kind, "f": 1.0, "reach": 8.0}}, (4.0, 3.0, 4.0))
            self.assertNotIn("moved", rows[0])


class Receipts(unittest.TestCase):

    def test_each_field_is_taken_where_the_records_hold_it_and_else_moved(self):
        for field, value, held, other in (
                ("house_model", MODEL, {"house_model": MODEL}, {"house_model": "res://b.glb"}),
                ("house_in_place", {"icon": "inn"}, {"house_model": MODEL}, {}),
                ("house_inside", True, {"house_inside": True, "house_model": MODEL}, {"house_inside": True}),
                ("building", True, {"encloses": True}, {"encloses": False}),
                ("elven_roof", "x", {"look": {"elven_roof": "x"}}, {"look": {}})):
            self.assertEqual(told(field, value, held)[0], "taken", field)
            self.assertEqual(told(field, value, other)[0], "moved", field)
        self.assertEqual(told("complex", True)[0], "moved")

    def test_a_built_floor_is_read_from_the_rooms_plate(self):
        for plate, verdict in (({"kind": "floor"}, "taken"), ({"built_floor": True}, "taken"), ({}, "moved")):
            self.assertEqual(told("built_floor", True, surface={"plates": {"1": plate}})[0], verdict, plate)
        self.assertEqual(told("built_floor", True)[0], "waiting")

    def test_a_room_the_map_has_not_waits(self):
        for field in hs.FIELDS:
            self.assertEqual(told(field, True, served=False)[0], "waiting", field)

    def test_the_book_answers_every_house_field(self):
        for field in hs.FIELDS:
            self.assertIn(field, hr.receipt_fields())


if __name__ == "__main__":
    unittest.main()
