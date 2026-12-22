import unittest

import numpy as np

from bake.side_pieces.side_pieces_file import RECORD
from bake.tools import taken_walls_census as census

TILE = 64.0
ROOM = {"built": True}


def table(hall_west):
    return {"frames": {"space:t": {"rooms": {"20": [-0.5, -0.5, 6.0, 1.0, 0, 0.0, 1.0, "kkkk"], "10": [hall_west - 0.5, 0.5, 1.0, 1.0, 0, 0.0, 1.0, "kkkk"]}}},
            "edges": [{"key": "10:south|", "a": "10", "dir_a": "south", "kind": "closed", "kit_a": ROOM}]}


def laid(roles, held=None):
    rec = np.zeros(96 // 4, RECORD)
    for i in range(len(rec)):
        x = -8.0 + 4.0 * i + 2.0
        tile = int(x // TILE)
        rec[i]["x"], rec[i]["y"] = int((x - tile * TILE) / TILE * 65535), int(8.0 / TILE * 65535)
        rec[i]["w"], rec[i]["h"], rec[i]["edge"] = 408, 415, 0
    cuts = [int(np.floor((-8.0 + 4.0 * i + 2.0) / TILE)) for i in range(len(rec))]
    tiles = [[t, 0, cuts.index(t), cuts.count(t), 0, 0] for t in sorted(set(cuts))]
    head = {"tile": TILE, "tiles": tiles, "frames": ["space:t"], "meshes": ["kit:x"], "roles": roles, "edges": ["20:north|"],
            "entrances": {"20:north|": [0.0, 4.0, "door"]}, "held": held or {}}
    return head, rec


class TakenWalls(unittest.TestCase):
    def test_a_hall_far_from_the_door_whose_wall_the_doors_line_laid_is_found(self):
        found = census.taken(table(0.0), *laid(["kit_wall"]))
        self.assertEqual(list(found), [("10:south|", "20:north|")])
        self.assertAlmostEqual(found[("10:south|", "20:north|")], 16.0, places=1)

    def test_a_hall_the_door_hangs_in_is_the_doors(self):
        self.assertEqual(census.taken(table(2.0), *laid(["kit_wall"])), {})

    def test_the_finish_and_posts_of_a_wall_take_no_stretch(self):
        self.assertEqual(census.taken(table(0.0), *laid(["kit_lining"])), {})
        self.assertEqual(census.taken(table(0.0), *laid(["kit_post"])), {})

    def test_a_closed_kit_side_with_no_piece_needs_a_stated_reason(self):
        self.assertEqual(census.unanswered(table(0.0), *laid(["kit_wall"])), ["10:south|"])
        self.assertEqual(census.unanswered(table(0.0), *laid(["kit_wall"], {"10:south|": "stretch"})), [])


if __name__ == "__main__":
    unittest.main()
