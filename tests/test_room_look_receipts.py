"""Every sky, light, look and ceiling line of the hand layers has one receipt, read from the room facts (bake/edges/look_receipts.py, FIX.1298).

    python3 -m unittest tests.test_room_look_receipts
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.edges import look_receipts as lr
from bake.inputs import hand_receipts as hr

READINGS = "readings.json"


def told(field, value, **record):
    layers = {READINGS: {"rooms": {"mume:a": {field: value}}}}
    book = lr.note_lines(hr.new_book(), layers, {"mume:a": ("mume:a", record)}, {}, {})
    rows = hr.receipts(book)
    assert len(rows) == 1, rows
    assert (rows[0]["file"], rows[0]["row"], rows[0]["field"]) == (READINGS, "mume:a", field)
    return rows[0]["verdict"], rows[0]["why"]


class RoomLooks(unittest.TestCase):

    def test_the_sky_is_what_the_room_stands_under_not_what_the_look_restates(self):
        for field in ("sky", "look_sky"):
            self.assertEqual(told(field, "roofed", **{field: "roofed"})[0], "taken", field)
            verdict, why = told(field, "roofed", look={field: "roofed"}, **{field: "open"})
            self.assertEqual(verdict, "moved", field)
            self.assertIn("open", why)

    def test_the_environment_is_whether_the_room_stands_indoors(self):
        for said, indoor, verdict in (("interior", True, "taken"), ("outdoor", False, "taken"),
                                      ("interior", False, "moved"), ("outdoor", True, "moved")):
            self.assertEqual(told("environment", said, indoor=indoor)[0], verdict, (said, indoor))

    def test_a_carried_field_is_taken_where_the_look_holds_it_as_written(self):
        for field in lr.CARRIED:
            self.assertEqual(told(field, "as written", look={field: "as written"})[0], "taken", field)
            for look in ({}, {field: "another"}):
                verdict, why = told(field, "as written", look=look)
                self.assertEqual(verdict, "moved", field)
                self.assertIn("as written", why)

    def test_a_moved_block_names_the_keys_that_differ(self):
        verdict, why = told("lamp", {"dark": True, "from": "below"}, look={"lamp": {"dark": False, "from": "below"}})
        self.assertEqual(verdict, "moved")
        self.assertIn("dark", why)
        self.assertNotIn("below", why)


if __name__ == "__main__":
    unittest.main()
