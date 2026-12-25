"""Every door and wall look line of the hand layers has one receipt, read from the finished records (bake/edges/look_receipts.py, FIX.1296).

    python3 -m unittest tests.test_look_receipts
"""
import os
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.edges import look_receipts as lr
from bake.inputs import hand_receipts as hr
from bake.shared import keys
from bake.shared.store import Store

HAND = "layout_hand.json"


def told(field, value, look=None, door=None, discovery=None, served=True):
    layers = {HAND: {"rooms": {"mume:a": {field: value}}}}
    rooms = {"mume:a": ("mume:a", {"id": "1", "look": look or {}})} if served else {}
    doors = {} if door is None else {"mume:a:west": door}
    edges = {} if discovery is None else {"mume:a:west|mume:b:east": {"discovery": discovery}}
    book = lr.note_lines(hr.new_book(), layers, rooms, doors, lr.faces_of(edges))
    rows = hr.receipts(book)
    assert len(rows) == 1, rows
    assert (rows[0]["file"], rows[0]["row"], rows[0]["field"]) == (HAND, "mume:a", field)
    return rows[0]["verdict"], rows[0]["why"]


class Looks(unittest.TestCase):

    def test_the_masonry_stands_as_stated_or_is_moved(self):
        self.assertEqual(told("masonry", "natural", {"masonry": "natural"})[0], "taken")
        self.assertEqual(told("masonry", "hewn", {"masonry": "natural", "hewn": True})[0], "taken")
        for look in ({"masonry": "natural", "hewn": True}, {"masonry": "worked"}, {}):
            self.assertEqual(told("masonry", "natural", look)[0], "moved")

    def test_materials_are_compared_part_by_part(self):
        said = {"walls": "rough_stone", "family": "worked", "evidence": "a", "how": {"walls": "desc"}}
        self.assertEqual(told("materials", said, {"materials": {"walls": "rough_stone", "family": "worked", "floor": "earth"}})[0], "taken")
        verdict, why = told("materials", said, {"materials": {"walls": "living_rock", "family": "natural"}, "dressing": {"why": "a rule"}})
        self.assertEqual(verdict, "moved")
        for part in ("walls", "living_rock", "family", "a rule"):
            self.assertIn(part, why)

    def test_a_door_line_is_read_from_the_faces_door(self):
        for field, value, door in (("door_looks", "stone", {"look": ""}), ("door_looks", "north", {"look": "north"}),
                                   ("door_sizes", 0.5, {"size": 0.5}), ("door_leaves", "kit", {"leaf_said": "kit", "leaf": "kit"})):
            self.assertEqual(told(field, {"west": value}, door=door)[0], "taken", field)
        for field, value, door in (("door_looks", "stone", {"look": "rock"}), ("door_sizes", 0.5, {"size": 1.0}),
                                   ("door_leaves", "kit", {"leaf": "plank"}), ("door_leaves", "kit", {"leaf_said": "kit", "leaf": "none"})):
            self.assertEqual(told(field, {"west": value}, door=door)[0], "moved", (field, door))

    def test_a_side_with_no_door_is_moved_and_a_room_the_map_has_not_waits(self):
        for field in lr.BY_SIDE:
            self.assertEqual(told(field, {"west": 1})[0], "moved", field)
        for field in lr.FIELDS:
            self.assertEqual(told(field, {"west": 1}, served=False)[0], "waiting", field)

    def test_a_one_sided_door_is_secret_on_its_own_face_alone(self):
        for near, far, verdict in ((True, False, "taken"), (False, False, "moved"), (True, True, "moved")):
            found = {"secret_a": near, "secret_b": far}
            self.assertEqual(told("one_sided_doors", {"west": True}, door={}, discovery=found)[0], verdict, found)

    def test_the_lines_are_answered_from_the_stores_records_under_either_room_key(self):
        layers = {HAND: {"rooms": {keys.unserved_key("2"): {"door_sizes": {"east": 0.5}}}}}
        with tempfile.TemporaryDirectory() as folder:
            store = Store(os.path.join(folder, "pieces.sqlite"))
            self.addCleanup(store.close)
            with store.tx() as tx:
                tx.put(lr.ROOM_FACT, "mume:b", {"id": "2", "look": {}}, "test")
                tx.put(lr.DOOR, "mume:b:east", {"size": 0.5}, "test")
            with mock.patch.object(hr, "room_layers", return_value=layers):
                book = lr.carry(store.reader(), hr.new_book())
        self.assertEqual([(r["field"], r["verdict"]) for r in hr.receipts(book)], [("door_sizes", "taken")])


if __name__ == "__main__":
    unittest.main()
