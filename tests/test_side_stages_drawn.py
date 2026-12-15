"""FIX.544: the side stages measure a room where the game draws it, never at its MMapper cell.

A room the hand layer moved (layout_hand.json) was measured at its old place by the four side stages, so its sides took the kinds of a
place it is not drawn in (Edge of the Valley 2736 got a bank from its old neighbour along its new cliff). bake/drawn_rooms.load_drawn()
stands each room at its drawn cell; these tests hold that rule and forbid the old way in the side stages.
"""
# reads: world
import os
import re
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.inputs import drawn_rooms, room_reading, spaces
from bake.shared import mapxml  # noqa: E402

# The stages that measure a room's sides, neighbours or the land round it.
SIDE_STAGES = ("bake/planes/side_kinds.py", "bake/inputs/readings_sides.py", "bake/side_plan/side_facts.py", "bake/planes/face_kinds.py")
OLD_WAY = re.compile(r"\b(?:rr|room_reading)\.load\(")


class SideStagesDrawn(unittest.TestCase):
    def test_load_drawn_stands_rooms_where_drawn(self):
        rooms = {7: {"at": [1, 2, 0], "name": "moved"}, 8: {"at": [5, 5, 0], "name": "kept"}}
        fresh = lambda path: {k: dict(v, at=list(v["at"])) for k, v in rooms.items()}  # noqa: E731
        drawn_at = ({}, {"7": (3, 4, 0), "8": (5, 5, 0)}, {})
        with mock.patch.object(room_reading, "load", fresh), mock.patch.object(mapxml, "read_map", lambda path: None), \
                mock.patch.object(spaces, "client_spaces", lambda *args, **kwargs: drawn_at):
            drawn = drawn_rooms.load_drawn("map.xml", found_path="found.json")
        self.assertEqual((drawn[7]["at"], drawn[7]["mmapper"]), ([3, 4, 0], [1, 2, 0]))
        self.assertEqual((drawn[8]["at"], drawn[8]["mmapper"]), ([5, 5, 0], [5, 5, 0]))

    def test_side_stages_never_read_mmapper_cells(self):
        found = []
        for rel in SIDE_STAGES:
            with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
                for number, line in enumerate(handle, 1):
                    if OLD_WAY.search(line.split("#", 1)[0]):
                        found.append(f"{rel}:{number}: {line.strip()}")
        self.assertEqual(found, [], "side stages read rooms with drawn_rooms.load_drawn(), not room_reading.load()")


if __name__ == "__main__":
    unittest.main()
