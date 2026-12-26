"""FIX.1682: a cut model that stands as a PART of a composed row hangs its own leaf on the exit its door meets (socket_bed.part_leaves()), so the
way is the gem's (way_records.gem_doors()) and the door fills its doorway in the part's scale. Rules on the real hut row, gem.swanfleet-cabin:
  - resolve() ties the hut's cut leaf to the exit 11473 west, as the part `houses_small_cabin`, by a node the model's file holds;
  - lay() keeps it in the surface row, and the way_records gate the way when the gem is laid and drawn;
  - a part with more than one door or one cut opening, and a side no door meets, tie nothing.

    python3 -m unittest tests.test_gem_part_leaves
"""
import json
import os
import struct
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.sockets import socket_bed  # noqa: E402
from bake.ways import way_records  # noqa: E402

ID_OF = {"mume:12454714": "11794", "mume:7179290": "11473"}
OPENING = {"kind": "from_wall", "nodes": [{"node": "leaf_x", "opening": "leaf_x", "hinge": [0, 0, 0], "turn": -80.0}]}

PIECES = {"hut": {"doors": [{"bearing": 90, "width": 1.0, "height": 2.0}], "leaves": {"openings": {"a east": OPENING}}},
          "two": {"doors": [{"bearing": 90}, {"bearing": 270}], "leaves": {"openings": {"a east": OPENING}}},
          "cut2": {"doors": [{"bearing": 90}], "leaves": {"openings": {"a east": OPENING, "b east": OPENING}}}}
TABLE = [{"room": "7", "direction": "west", "side": "E", "leaf": "door"}]


def hut_row():
    with open(os.path.join(ROOT, "data", "overlays", "gems_hand.json")) as handle:
        return [g for g in json.load(handle)["gems"] if g["id"] == "gem.swanfleet-cabin"]


def glb_nodes(path):
    with open(path, "rb") as handle:
        handle.read(12)
        length, _kind = struct.unpack("<II", handle.read(8))
        return {n.get("name") for n in json.loads(handle.read(length))["nodes"]}


def resolved():
    rows, refused = socket_bed.resolve(hut_row(), ID_OF, socket_bed.gem_pieces())
    assert not refused, refused
    return rows[0]


class Hut(unittest.TestCase):
    def test_the_leaf_of_the_hut_model_is_tied_to_11473_west_by_a_node_the_file_holds(self):
        leaves = resolved().get("leaves") or []
        self.assertEqual([(leaf["room"], leaf["direction"], leaf["piece"]) for leaf in leaves], [("11473", "west", "houses_small_cabin")])
        with open(os.path.join(ROOT, "data", "props", "imported_pieces.json")) as handle:
            path = json.load(handle)["pieces"]["houses_small_cabin"]["path"].replace("res://", "")
        names = glb_nodes(os.path.join(ROOT, path))
        self.assertTrue(leaves[0]["nodes"])
        for node in leaves[0]["nodes"]:
            self.assertIn(node["node"], names)

    def test_a_laid_row_keeps_the_leaf_and_the_way_is_the_gems(self):
        s = dict(resolved(), rooms={"1": "atop"}, cells=None, span=(1, 1), size=(12.0, 12.0), share="auto", floor=2.36, sink=1.9, base="sunk")
        rooms = {"1": {"f": 17.0, "cx": 0.0, "cy": 0.0, "rect": (-0.5, -0.5, 1.0, 1.0), "cls": "hills", "realised": False, "terrain": "HILLS", "exits": []}}
        plates = {"1": {"kind": "blob", "f": 17.0, "tilt": (0.1, 0.0), "rects": [], "clip": (7.0,) * 4, "reach": 9.0}}
        row = socket_bed.lay(rooms, plates, [s])[0]
        self.assertEqual([(leaf["room"], leaf["direction"]) for leaf in row["leaves"]], [("11473", "west")])
        row.update(laid=True, drawn=True, space="space:x")
        self.assertIn(("11473", "west"), list(way_records.gem_doors(row)))


class Rule(unittest.TestCase):
    def tied(self, piece, turn):
        return socket_bed.part_leaves(TABLE, [{"piece": piece, "turn": turn}], PIECES, 0.0)

    def test_a_door_that_meets_the_side_ties_its_leaf(self):
        self.assertEqual([leaf["piece"] for leaf in self.tied("hut", 270)], ["hut"])

    def test_a_door_on_another_side_ties_nothing(self):
        self.assertEqual(self.tied("hut", 0), [])

    def test_a_model_with_two_doors_or_two_cuts_ties_nothing(self):
        self.assertEqual(self.tied("two", 270), [])
        self.assertEqual(self.tied("cut2", 270), [])


if __name__ == "__main__":
    unittest.main()
