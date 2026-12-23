"""A door hidden from one face only (FIX.434: the edge bake's discovery.secret_a and secret_b differ) laid by its pair's key has the
face states in its entrance row (side_pieces.bin entrances[key][4].secret_faces, bake/side_portals.shared()): the client stands the
hidden face's cover from them (FaceCover). A way laid face by face (side_portals.split(): one_face()) has each face's own door, and
the hidden face's own record holds its cover; a way whose faces only another row holds (a city's, the interface, `held`, a way-in model's
pieces) has no doorway of the side passes. A door with no row of any kind is a bake miss. The verify's check `secret_faces` (step 7sy) holds
the shipped files to it; here its rule on made-up rows."""
import os
import sys
import unittest
from typing import ClassVar

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.verification import world_rules  # noqa: E402


def edge(a, b, hidden_a=True, hidden_b=False):
    return {"key": "%s:east|%s:west" % (a, b), "a": a, "b": b, "dir_a": "east", "discovery": {"secret_a": hidden_a, "secret_b": hidden_b}}


class Rule(unittest.TestCase):
    PAIR: ClassVar = [0, 1, "doorway", "", {"secret_faces": {"1:east": {}}}]

    def faults(self, entrances, held=frozenset(), hidden=(True, False), doors=None):
        return world_rules.secret_face_faults([edge("1", "2", *hidden)], {"entrances": entrances}, held, doors)

    def test_a_pair_row_names_its_faces(self):
        self.assertEqual(self.faults({"1:east|2:west": self.PAIR}), [])
        self.assertEqual(self.faults({"1:east|2:west": self.PAIR[:4] + [{}]}), ["1:east|2:west: a pair row without its faces"])
        self.assertEqual(self.faults({"1:east|2:west": self.PAIR[:4]}), ["1:east|2:west: a pair row without its faces"])

    def test_a_door_laid_face_by_face_or_held_by_another_row(self):
        self.assertEqual(self.faults({"2:west|": self.PAIR[:4]}), [])
        self.assertEqual(self.faults({}, {"1:east|2:west"}), [])
        self.assertEqual(self.faults({}, {"1:east|"}), [])
        self.assertEqual(self.faults({}), ["1:east|2:west: no row"])

    def test_only_a_door_hidden_from_one_face(self):
        self.assertEqual(self.faults({}, hidden=(True, True)), [])
        self.assertEqual(self.faults({}, doors={"1:east": {"leaf": "kit"}}), [], "the seen face holds no door")
        self.assertEqual(self.faults({}, doors={"2:west": {"leaf": "kit"}}), ["1:east|2:west: no row"])

    def test_a_door_hidden_from_both_and_covered_on_one(self):
        for covered, faults in (((True, False), ["1:east|2:west: no row"]), ((False, True), ["1:east|2:west: no row"]), ((True, True), []), ((False, False), [])):
            made = edge("1", "2", True, True)
            made["discovery"].update(covered_a=covered[0], covered_b=covered[1])
            self.assertEqual(world_rules.secret_face_faults([made], {"entrances": {}}), faults, covered)
            for face, shows in (("1:east", not covered[0]), ("2:west", not covered[1])):
                self.assertEqual(world_rules.secret_face_faults([made], {"entrances": {}}, doors={face: {"leaf": "kit"}}), faults if shows else [], (covered, face))

    def test_the_rows_of_the_file(self):
        header = {"edges": ["a", "b", "c"], "land": ["d"], "held": {"e": 1}}
        self.assertEqual(world_rules.header_rows(header, {0, 2}), {"a", "c", "d", "e"})


if __name__ == "__main__":
    unittest.main()
