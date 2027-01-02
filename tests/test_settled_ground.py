"""FIX.2520: a camp's, village's or town's own ground cell is plain land no neighbouring room's side reaches into (bake/planes/settled_ground.py).

    python3 -m unittest tests.test_settled_ground
"""
import re
import unittest
from pathlib import Path

from bake.layout_py.settled_icons import SETTLED_ICONS
from bake.planes import settled_ground


def front(cells, icon="village", main=True, display="portal"):
    return {"room": "1", "side": "south", "space": "place", "main": main, "display": display, "icon": icon, "cells": cells}


class OwnCells(unittest.TestCase):
    def cells(self, *rows, rects=()):
        return settled_ground.cells(rows, [{"id": str(k), "rect": rect} for k, rect in enumerate(rects)])

    def test_the_cells_of_a_settlements_front_are_its_own(self):
        self.assertEqual(self.cells(front([(3, -4), (4, -4)]), front([[9, 9]], icon="town")), {(3, -4), (4, -4), (9, 9)})

    def test_a_cell_a_room_stands_on_is_the_rooms(self):
        self.assertEqual(self.cells(front([(3, 4), (4, 4), (6, 4)]), rects=((2.5, 3.5, 1.0, 1.0), (5.2, 3.5, 1.0, 1.0))), {(4, 4)})

    def test_a_place_that_opens_its_ground_or_is_no_building_is_left_out(self):
        self.assertEqual(self.cells(*(front([(3, 4)], icon=icon) for icon in ("cave", "hut", "gate", "path", "thicket", ""))), set())

    def test_only_the_front_that_shows_the_model_counts(self):
        self.assertEqual(self.cells(front([(3, 4)], main=False), front([(3, 4)], display="miniature")), set())

    def test_no_entrances(self):
        self.assertEqual(settled_ground.cells(None, []), set())

    def test_the_game_drapes_the_same_icons_over_the_land(self):
        source = (Path(__file__).resolve().parents[1] / "src/shared/map/settle_read.gd").read_text(encoding="utf-8")
        row, = re.findall(r"^const SETTLED_ICONS: Array\[String\] = \[(.*)\]", source, re.M)
        self.assertEqual(tuple(re.findall(r'"(\w+)"', row)), SETTLED_ICONS)


if __name__ == "__main__":
    unittest.main()
