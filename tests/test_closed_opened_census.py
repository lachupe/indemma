"""bake/tools/closed_opened_census.py (B5 gaps): a side with no exit drawn with a door-wide opening is found, and put down to the way of a room not
drawn with the side's room (a house's door over its cellar's wall); the whole wall the side pass lays since side_small.way_unseen() is not."""
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.tools import closed_opened_census as census  # noqa: E402

TILE = 64.0
DTYPE = np.dtype([("mesh", "u1"), ("role", "u1"), ("x", "<u2"), ("y", "<u2"), ("z", "<i2"), ("yaw", "<u2"), ("w", "<u2"), ("h", "<u2"),
                  ("rgb", "u1", 3), ("edge", "<u4")])


def pieces(walls):
    """(head, rec) of side_pieces.bin with kit walls [(x middle, width)] of the cellar's north side (the line y 24, x 8..24)."""
    rec = np.zeros(len(walls), DTYPE)
    for i, (x, w) in enumerate(walls):
        rec[i] = (0, 0x80, int(x / TILE * 65535), int(24.0 / TILE * 65535), 0, 0, int(w * 100), 415, (0, 0, 0), 0)
    head = {"tile": TILE, "tiles": [[0, 0, 0, len(walls), 0, 0]], "meshes": ["kit:look/timber/wall"], "roles": ["kit_wall"],
            "edges": ["cel:north|"]}
    return head, rec


class Census(unittest.TestCase):
    # a cellar (storey -1) drawn on its house's rectangle (storey 0); the house's door north to the hall crosses the cellar's north line
    TABLE = {"world": {"cel": [0.5, 0.5, 1.0, 1.0], "house": [0.5, 0.5, 1.0, 1.0], "hall": [0.5, 1.5, 1.0, 1.0]},
             "edges": [{"key": "cel:north|", "a": "cel", "dir_a": "north", "kind": "closed"},
                       {"key": "house:north|hall:south", "a": "house", "b": "hall", "dir_a": "north", "kind": "opening"}]}
    STOREYS = {"cel": ("space:h", -1), "house": ("space:h", 0), "hall": ("space:h", 0)}

    def rows(self, walls, storeys=None):
        head, rec = pieces(walls)
        return census.census(self.TABLE, {}, head, rec, {}, self.STOREYS if storeys is None else storeys)

    def test_a_cellar_wall_cut_for_its_houses_door_is_found(self):
        rows = self.rows([(10.0, 4.0), (13.0, 2.0), (19.0, 2.0), (22.0, 4.0)])        # the door-wide gap 14..18
        self.assertEqual([(r["room"], r["dir"], r["class"], r["gap"]) for r in rows], [("cel", "north", "gap_unseen_way", 4.0)])

    def test_the_whole_wall_drops_the_count_to_zero(self):
        self.assertEqual(census.counts(self.rows([(10.0, 4.0), (13.0, 2.0), (16.0, 4.0), (19.0, 2.0), (22.0, 4.0)])),
                         {c: 0 for c in census.CLASSES})

    def test_the_same_gap_on_the_houses_own_storey_is_the_layouts(self):
        storeys = dict(self.STOREYS, cel=("space:h", 0))
        rows = self.rows([(10.0, 4.0), (13.0, 2.0), (19.0, 2.0), (22.0, 4.0)], storeys)
        self.assertEqual([r["class"] for r in rows], ["gap_way"])


if __name__ == "__main__":
    unittest.main()
