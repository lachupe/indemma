import unittest
from typing import ClassVar

from bake.inputs import hand_receipts
from bake.ways import frame_receipts

FILE = "hand.json"


def noted(row, rooms, stands, waiting=()):
    book = hand_receipts.new_book()
    for key in waiting:
        hand_receipts.note(book, FILE, key, "elevation", "waiting", "its frame lifts it")
    frame_receipts.note_lines(book, {FILE: {"rooms": row}}, rooms, stands)
    return {(entry["row"], entry["field"]): entry["verdict"] for entry in book.values()}


class FrameReceipts(unittest.TestCase):
    ROOMS: ClassVar = {"mume:1": {"id": 1}}

    def test_a_climb_line_is_taken_where_the_pair_stands_it_and_moved_where_not(self):
        row = {"mume:1": {"climb": {"rise": 4.6}}}
        self.assertEqual(noted(row, self.ROOMS, {"1": {"climb": 4.6}}), {("mume:1", "climb"): "taken"})
        self.assertEqual(noted(row, self.ROOMS, {"1": {"climb": 1.0}}), {("mume:1", "climb"): "moved"})
        self.assertEqual(noted(row, self.ROOMS, {}), {("mume:1", "climb"): "moved"})

    def test_a_waiting_elevation_line_is_answered_from_what_the_frame_lifted(self):
        row = {"mume:1": {"elevation": -6.0}}
        for stands, verdict in (({"1": {"elevation": -6.0}}, "taken"), ({"1": {"elevation": -3.0}}, "moved"), ({}, "moved")):
            self.assertEqual(noted(row, self.ROOMS, stands, waiting=["mume:1"]), {("mume:1", "elevation"): verdict})

    def test_an_elevation_line_the_story_answered_is_left(self):
        self.assertEqual(noted({"mume:1": {"elevation": -6.0}}, self.ROOMS, {}), {})

    def test_a_line_of_a_room_the_map_lacks_waits(self):
        row = {"mume:2": {"climb": {"rise": 3.0}}}
        self.assertEqual(noted(row, {}, {}), {("mume:2", "climb"): "waiting"})


if __name__ == "__main__":
    unittest.main()
