import json
import math
import os
import unittest

from bake.inputs import room_reading as rr
from bake.layout_py import overlay_check
from bake.shared import paths

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOMS = ("120888", "104747", "10232", "18593", "15924", "14099", "15953", "15970", "116735", "116722")
TRUNK = 0.7
SIDES = {"n": (-1.3, 1.3, 0.0, 8.0), "s": (-1.3, 1.3, -8.0, 0.0), "e": (0.0, 8.0, -1.3, 1.3), "w": (-8.0, 0.0, -1.3, 1.3)}
MIDDLE = (-1.5, 1.5, -1.5, 1.5)
NAMED = {
    "120888": (("burnt and dilapidated remains of a larger building", "burned_farmhouse", 1),
               ("broken stone wall still stands to the south", "field_wall", 1), ("covered in vines", "ivy_hanging", 3)),
    "104747": (("pile of rotten planks", "barn_collapsed", 1), ("southern wall still stands", "field_wall", 1),
               ("covered with ivy", "ivy", 1)),
    "10232": (("charred beams", "timber_debris", 1), ("ivy-like plants", "ivy", 1), ("seedlings of trees", "young_broadleaf", 2)),
    "18593": (("pile of stones and rotting planks", "rubble_heap", 1), ("charred remains of wood", "timber_debris", 1)),
    "15924": (("wooden skeleton", "burned_shell", 1),),
    "14099": (("stone palisade", "field_wall", 2), ("consumed by fire", "timber_debris", 1)),
    "15953": (("rotting logs", "log_fallen", 2),),
    "15970": (("rubble of rock and rotting wood", "rubble_heap", 1),),
    "116735": (("two mature oak trees", "broad_oak", 2), ("young oak tree", "young_broadleaf", 1), ("broken house", "cottage", 1)),
    "116722": (("abandoned house", "ruined_cabin", 1), ("dead oak tree is resting across", "fallen_trunk", 1),
               ("three leafy vines", "ivy_hanging", 3)),
}


def read(*parts):
    with open(os.path.join(ROOT, *parts), encoding="utf-8") as handle:
        return json.load(handle)


def overlap(a, b):
    return a[0] < b[1] and b[0] < a[1] and a[2] < b[3] and b[2] < a[3]


def footprint(line, native):
    if line["anchor"] == "wall":
        assert line["side"] == "north"
        east, north, facing = -8.0 + line["along"] * 16.0, 8.0 - line["off"], line["facing"] + 180
    else:
        (east, north), facing = line["at"], line["facing"]
    if native.get("tree"):
        return (east - TRUNK / 2, east + TRUNK / 2, north - TRUNK / 2, north + TRUNK / 2)
    scale = line["height"] / native["height"]
    turn = math.radians(180 - facing)
    wide, deep = native["width"] * scale, native["depth"] * scale
    x = (abs(math.cos(turn)) * wide + abs(math.sin(turn)) * deep) / 2
    z = (abs(math.sin(turn)) * wide + abs(math.cos(turn)) * deep) / 2
    return (east - x, east + x, north - z, north + z)


class SmallRuins(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if not os.path.exists(paths.map_path()):
            raise unittest.SkipTest("no map")
        cls.map = rr.load(paths.map_path())
        cls.keys = {str(i): key for i, key in rr.by_key(cls.map)[0].items()}
        cls.rooms = {str(i): room for i, room in cls.map.items()}
        cls.entries = read("data", "overlays", "layout_hand.json")["rooms"]
        cls.pieces = read("data", "props", "imported_pieces.json")["pieces"]

    def lines(self, room):
        return self.entries[self.keys[room]]["hand"]

    def test_what_the_words_name_stands_in_the_room(self):
        self.assertEqual(set(NAMED), set(ROOMS))
        for room, wanted in NAMED.items():
            words = " ".join(self.rooms[room]["desc"].lower().split())
            pieces = [line["pieces"][0] for line in self.lines(room)]
            for said, piece, least in wanted:
                with self.subTest(room=room, said=said):
                    self.assertIn(said, words)
                    self.assertGreaterEqual(sum(piece in name for name in pieces), least)

    def test_no_two_rooms_are_composed_alike(self):
        shapes = [tuple(sorted((line["pieces"][0], line["facing"]) for line in self.lines(room))) for room in ROOMS]
        self.assertEqual(len(set(shapes)), len(shapes))

    def test_every_line_is_one_known_piece_the_overlay_takes(self):
        for room in ROOMS:
            with self.subTest(room=room):
                self.assertEqual(overlay_check.patch_error(self.entries[self.keys[room]]), "")
                for line in self.lines(room):
                    self.assertEqual(len(line["pieces"]), 1)
                    self.assertNotEqual(line["pieces"][0], "desolation_models_charred_beams_heap")

    def test_pieces_stay_in_the_cell_and_off_the_ways(self):
        for room in ROOMS:
            exits = self.rooms[room]["exs"]
            for line in self.lines(room):
                with self.subTest(room=room, piece=line["pieces"][0], at=line.get("at", line.get("along"))):
                    box = footprint(line, self.pieces[line["pieces"][0]])
                    self.assertLessEqual(max(abs(edge) for edge in box), 7.9)
                    self.assertFalse(overlap(box, MIDDLE))
                    for side, way in SIDES.items():
                        if side in exits:
                            self.assertFalse(overlap(box, way), side)


if __name__ == "__main__":
    unittest.main()
