#!/usr/bin/env python3
# tier: fast
# guards: data/props/way_grounds.json data/props/imported_pieces.json
"""The word rules of data/props/way_grounds.json without an engine, and that a climbed piece's row says how deep its foot is sunk."""
import glob
import json
import os
import re
import struct
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def table(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
        return json.load(handle)


def named(said):
    """WayGround.named(): "" when the way keeps its rope, else the first ground the words name."""
    rules = table("data/props/way_grounds.json")
    if re.search(rules["keeps"], said):
        return ""
    return next((row["ground"] for row in rules["grounds"] if re.search(row["words"], said)), "")


def room_names():
    found = []
    for path in glob.glob(os.path.join(ROOT, "data/map/rooms/*.txt")):
        with open(path, encoding="utf-8") as handle:
            found += [" ".join(line[5:].lower().split()) for line in handle if line.startswith("name ")]
    return found


class WayGroundWords(unittest.TestCase):
    def test_what_is_climbed_by_keeps_its_rope(self):
        for said in ("a rope leads up over the rubble", "a ladder stands against the rock face",
                     "iron rungs climb the cliff", "roots hang down among the fallen stones"):
            self.assertEqual(named(said), "", said)
        self.assertEqual(named("a hole leads up"), "")

    def test_loose_rock_is_a_rubble_slope(self):
        for said in ("a pile of rubble rises up", "one can clamber over the fallen rocks", "a heap of large boulders leads up"):
            self.assertEqual(named(said), "rubble", said)

    def test_climbing_on_rock_is_a_face_with_holds(self):
        for said in ("handholds lead up the rock face", "you could climb the rocks", "the jagged edges make great footholds"):
            self.assertEqual(named(said), "rock", said)

    def test_a_room_name_puts_a_room_on_a_rock_and_tree_tops_stay_out(self):
        pattern = table("data/props/way_grounds.json")["rock_top"]
        on_rock = {name for name in room_names() if re.search(pattern, name)}
        for name in ("on top of the huge rock", "peak of the rock", "top of a huge boulder"):
            self.assertIn(name, on_rock)
        for name in ("the top of a large tree", "top of a sprawling black yew", "high in a tree", "at a massive rock"):
            self.assertIn(name, room_names())
            self.assertNotIn(name, on_rock)
        self.assertFalse([name for name in on_rock if re.search(r"\b(?:tree|yew|oak)\b", name)])

    def test_a_climbed_piece_is_sunk_as_deep_as_its_row_says(self):
        pieces = table("data/props/imported_pieces.json")["pieces"]
        checked = 0
        for piece, row in pieces.items():
            way = row.get("way") or {}
            path = os.path.join(ROOT, row.get("path", "").replace("res://", ""))
            if not str(way.get("kind", "")).startswith("climb_") or way["kind"] == "climb_shaft" or not os.path.isfile(path):
                continue
            with open(path, "rb") as handle:
                head = handle.read(20)
                doc = json.loads(handle.read(struct.unpack_from("<I", head, 12)[0]))
            low = min(doc["accessors"][part["attributes"]["POSITION"]]["min"][1]
                      for mesh in doc["meshes"] for part in mesh["primitives"])
            self.assertAlmostEqual(-low, way.get("sunk", 0.0), delta=0.01, msg=piece)
            checked += 1
        if not checked:
            self.skipTest("no climbed model is installed")


if __name__ == "__main__":
    unittest.main()
